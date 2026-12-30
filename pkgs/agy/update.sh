set -euo pipefail

sourcesFile="pkgs/agy/sources.json"
baseUrl="https://storage.googleapis.com/antigravity-public/antigravity-cli"

currentVersion=$(jq -r .version "$sourcesFile")
latestVersion=$(curl -sSfL "$baseUrl/latest")

if [[ "$currentVersion" == "$latestVersion" ]]; then
  echo "agy is up-to-date: $currentVersion"
  exit 0
fi

manifest=$(curl -sSfL "$baseUrl/$latestVersion/manifest.json")

declare -A platforms=(
  [x86_64-linux]=linux-x64
  [aarch64-linux]=linux-arm
  [x86_64-darwin]=darwin-x64
  [aarch64-darwin]=darwin-arm
)

sources=$(jq -n --arg version "$latestVersion" '{version: $version, platforms: {}}')

for system in "${!platforms[@]}"; do
  entry=$(jq -e --arg p "${platforms[$system]}" '.platforms[$p]' <<<"$manifest")
  url=$(jq -r .url <<<"$entry")
  hash=$(nix --extra-experimental-features nix-command hash convert \
    --hash-algo sha512 --to sri "$(jq -r .sha512 <<<"$entry")")
  sources=$(jq --arg system "$system" --arg url "$url" --arg hash "$hash" \
    '.platforms[$system] = {url: $url, hash: $hash}' <<<"$sources")
done

tmpFile=$(mktemp "${sourcesFile}.XXXXXX")
trap 'rm -f "$tmpFile"' EXIT
jq -S . <<<"$sources" >"$tmpFile"
mv "$tmpFile" "$sourcesFile"

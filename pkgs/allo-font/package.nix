{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  nix-update-script,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "allo-font";
  version = "1.2.5";

  src = fetchurl {
    url = "https://github.com/joshpuckett/allo/releases/download/v${finalAttrs.version}/Allo-${finalAttrs.version}.zip";
    hash = "sha256-MBw7t1ixPVxPEDGo9BZC0s0xMuwQVA9t9ozICvpetaU=";
  };

  nativeBuildInputs = [ unzip ];

  unpackPhase = ''
    unzip -qq "$src"
  '';

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/fonts/{opentype,truetype}
    find . -type f -name '*.otf' -exec install -Dm644 -t $out/share/fonts/opentype {} +
    find . -type f -name '*.ttf' -exec install -Dm644 -t $out/share/fonts/truetype {} +

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Friendly open-source rounded sans-serif font family";
    homepage = "https://allo.joshpuckett.me";
    changelog = "https://github.com/joshpuckett/allo/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.ofl;
    platforms = lib.platforms.all;
  };
})

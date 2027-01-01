{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  copyDesktopItems,
  makeDesktopItem,
  makeShellWrapper,
  libglvnd,
  libxcb,
  libxkbcommon,
  vulkan-loader,
  wayland,
  herdr-core,
}:

let
  runtimeLibs = [
    libglvnd
    libxcb
    libxkbcommon
    vulkan-loader
    wayland
    stdenv.cc.cc.lib
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "herdr-app";
  version = "0.1.21";

  src = fetchurl {
    url = "https://releases.herdr.dev/app/${finalAttrs.version}/herdr-app-linux-x86_64.tar.gz";
    hash = "sha256-vNUFWyMJJozdnn+ktt36Pjq8XG/7Ez3L5hzqRKSlHTU=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    makeShellWrapper
  ];

  buildInputs = runtimeLibs;
  runtimeDependencies = map lib.getLib runtimeLibs;

  strictDeps = true;
  dontConfigure = true;
  dontBuild = true;

  desktopItems = [
    (makeDesktopItem {
      name = "herdr-app";
      desktopName = "Herdr";
      comment = "Terminals and coding agents that keep running";
      exec = "herdr-app";
      icon = "herdr-app";
      terminal = false;
      categories = [ "Development" ];
      startupWMClass = "herdr-app";
    })
  ];

  installPhase = ''
    runHook preInstall

    install -Dm755 herdr-app "$out/bin/herdr-app"
    install -Dm644 herdr-app.svg "$out/share/icons/hicolor/scalable/apps/herdr-app.svg"
    install -Dm644 LICENSE THIRD-PARTY-NOTICES -t "$out/share/licenses/herdr-app"

    runHook postInstall
  '';

  postFixup = ''
    wrapProgram "$out/bin/herdr-app" \
      --set HERDR_APP_NO_UPDATE 1 \
      --suffix PATH : "${lib.makeBinPath [ herdr-core ]}"
  '';

  meta = {
    description = "Terminals and coding agents that keep running";
    homepage = "https://github.com/herdrdev/herdr-app";
    changelog = "https://github.com/herdrdev/herdr-app/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "herdr-app";
    platforms = [ "x86_64-linux" ];
  };
})

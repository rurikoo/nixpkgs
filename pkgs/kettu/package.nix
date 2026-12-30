{
  lib,
  stdenv,
  fetchurl,
  appimageTools,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeShellWrapper,
  makeDesktopItem,
  copyDesktopItems,
  nix-update-script,
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  atk,
  cairo,
  cups,
  dbus,
  expat,
  gdk-pixbuf,
  glib,
  gtk3,
  libayatana-appindicator,
  libgbm,
  libglvnd,
  libnotify,
  libpulseaudio,
  libsecret,
  libx11,
  libxcb,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  libxscrnsaver,
  libxtst,
  mesa,
  nodejs,
  nspr,
  nss,
  pango,
  pciutils,
  pipewire,
  systemd,
  vulkan-loader,
  wayland,
  xdg-utils,
}:

stdenv.mkDerivation (
  finalAttrs:
  let
    extracted = appimageTools.extract {
      inherit (finalAttrs) pname version src;
    };

    runtimeLibs = [
      alsa-lib
      at-spi2-atk
      at-spi2-core
      atk
      cairo
      cups
      dbus
      expat
      gdk-pixbuf
      glib
      gtk3
      libayatana-appindicator
      libgbm
      libglvnd
      libnotify
      libpulseaudio
      libsecret
      libx11
      libxcb
      libxcomposite
      libxcursor
      libxdamage
      libxfixes
      libxi
      libxkbcommon
      libxrandr
      libxscrnsaver
      libxtst
      mesa
      nspr
      nss
      pango
      pciutils
      pipewire
      stdenv.cc.cc.lib
      systemd
      vulkan-loader
      wayland
    ];
  in
  {
    pname = "kettu";
    version = "0.2.1";

    src = fetchurl {
      name = "kettu-${finalAttrs.version}-x86_64.AppImage";
      url = "https://github.com/KettuAI/Kettu/releases/download/v${finalAttrs.version}/Kettu-x86_64.AppImage";
      hash = "sha256-eAE22H35N7T4NmrzVd4F6Dl1/bbWaR2XoVaC8EncIvc=";
    };

    nativeBuildInputs = [
      autoPatchelfHook
      copyDesktopItems
      makeShellWrapper
      wrapGAppsHook3
    ];

    buildInputs = runtimeLibs;
    runtimeDependencies = map lib.getLib runtimeLibs;

    autoPatchelfIgnoreMissingDeps = [ "libc.musl-x86_64.so.1" ];

    dontUnpack = true;
    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;
    dontWrapGApps = true;

    installPhase = ''
      runHook preInstall

      mkdir -p $out/bin $out/lib/kettu $out/share/icons

      for entry in ${extracted}/*; do
        case "$(basename "$entry")" in
          AppRun|kettu.desktop|kettu.png|usr) ;;
          *) cp -a "$entry" $out/lib/kettu/ ;;
        esac
      done
      chmod -R u+w $out/lib/kettu

      cp -a ${extracted}/usr/share/icons/. $out/share/icons/

      runHook postInstall
    '';

    preFixup = ''
      addAutoPatchelfSearchPath "$out/lib/kettu"
    '';

    postFixup = ''
      makeShellWrapper "$out/lib/kettu/kettu" "$out/bin/kettu" \
        "''${gappsWrapperArgs[@]}" \
        --suffix PATH : "${
          lib.makeBinPath [
            nodejs
            xdg-utils
          ]
        }" \
        --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true --wayland-text-input-version=3}}"
    '';

    desktopItems = [
      (makeDesktopItem {
        name = "kettu";
        desktopName = "Kettu";
        comment = "A beautifully crafted desktop workbench for terminal coding agents";
        exec = "kettu %U";
        icon = "kettu";
        startupWMClass = "kettu";
        categories = [ "Development" ];
        mimeTypes = [ "x-scheme-handler/kettu" ];
      })
    ];

    passthru.updateScript = nix-update-script { };

    meta = {
      description = "Multi-agent desktop workbench for terminal coding agents";
      homepage = "https://www.kettu.sh";
      changelog = "https://github.com/KettuAI/Kettu/releases/tag/v${finalAttrs.version}";
      license = lib.licenses.agpl3Only;
      sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
      mainProgram = "kettu";
      platforms = [ "x86_64-linux" ];
    };
  }
)

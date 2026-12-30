{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  nix-update-script,
  glib,
  nss,
  nspr,
  atk,
  at-spi2-atk,
  at-spi2-core,
  dbus,
  cups,
  expat,
  libxkbcommon,
  wayland,
  alsa-lib,
  mesa,
  libglvnd,
  libva,
  vulkan-loader,
  libX11,
  libxcb,
  libXext,
  libXcomposite,
  libXcursor,
  libXdamage,
  libXfixes,
  libXrandr,
  cairo,
  pango,
  gdk-pixbuf,
  systemd,
  pciutils,
  pipewire,
  libpulseaudio,
}:

let
  version = "0.23.4.1";

  runtimeLibs = [
    glib
    nss
    nspr
    atk
    at-spi2-atk
    at-spi2-core
    dbus
    cups
    expat
    libxkbcommon
    wayland
    alsa-lib
    mesa
    libglvnd
    libva
    vulkan-loader
    libX11
    libxcb
    libXext
    libXcomposite
    libXcursor
    libXdamage
    libXfixes
    libXrandr
    cairo
    pango
    gdk-pixbuf
    systemd
    pciutils
    pipewire
    libpulseaudio
  ];
in
stdenv.mkDerivation {
  pname = "helium";
  inherit version;

  src = fetchurl {
    url = "https://github.com/imputnet/helium-linux/releases/download/${version}/helium-${version}-x86_64_linux.tar.xz";
    hash = "sha256-Bez6BMWjKXBGFWr8y3LDli0hCPpG2VZjmeA6dj0/0/o=";
  };

  sourceRoot = "helium-${version}-x86_64_linux";

  nativeBuildInputs = [
    autoPatchelfHook
    makeWrapper
  ];

  buildInputs = runtimeLibs;

  runtimeDependencies = map lib.getLib runtimeLibs;
  appendRunpaths = [
    "${placeholder "out"}/share/helium"
    "/run/opengl-driver/lib"
  ];

  autoPatchelfIgnoreMissingDeps = [
    "libQt5Core.so.5"
    "libQt5Gui.so.5"
    "libQt5Widgets.so.5"
    "libQt6Core.so.6"
    "libQt6Gui.so.6"
    "libQt6Widgets.so.6"
  ];

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/share/helium
    cp -a . $out/share/helium/
    ln -sf "${lib.getLib vulkan-loader}/lib/libvulkan.so.1" $out/share/helium/libvulkan.so.1

    makeWrapper $out/share/helium/helium $out/bin/helium \
      --set CHROME_WRAPPER $out/bin/helium \
      --set CHROME_VERSION_EXTRA nixos \
      --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-wayland-ime=true --wayland-text-input-version=3}}" \
      --add-flags "--enable-features=VaapiOnNvidiaGPUs\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+,WaylandWindowDecorations}}"

    install -Dm644 helium.desktop $out/share/applications/helium.desktop
    install -Dm644 product_logo_256.png $out/share/icons/hicolor/256x256/apps/helium.png

    runHook postInstall
  '';

  preFixup = ''
    addAutoPatchelfSearchPath "$out/share/helium"
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Helium Browser for Linux (repackaged upstream release)";
    homepage = "https://github.com/imputnet/helium-linux";
    changelog = "https://github.com/imputnet/helium-linux/releases/tag/${version}";
    license = with lib.licenses; [
      gpl3Only
      bsd3
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "helium";
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
  };
}

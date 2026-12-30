{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  alsa-lib,
  cairo,
  dbus,
  fontconfig,
  freetype,
  gdk-pixbuf,
  glib,
  glib-networking,
  gtk3,
  hicolor-icon-theme,
  libayatana-appindicator,
  libglvnd,
  libpulseaudio,
  libsoup_3,
  libx11,
  libxcb,
  libxcursor,
  libxext,
  libxi,
  libxkbcommon,
  libxrandr,
  nodejs,
  openssl,
  pango,
  vulkan-loader,
  wayland,
  webkitgtk_4_1,
  xdotool,
  zlib,
  nix-update-script,
}:

let
  # Loaded via dlopen at runtime by winit/eframe, tray-icon, and audio backends
  runtimeLibs = [
    alsa-lib
    dbus
    fontconfig
    freetype
    libayatana-appindicator
    libglvnd
    libpulseaudio
    libx11
    libxcb
    libxcursor
    libxext
    libxi
    libxkbcommon
    libxrandr
    vulkan-loader
    wayland
    xdotool
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "aeri";
  version = "0.5.1";

  src = fetchurl {
    url = "https://github.com/grapedjuice/aeri/releases/download/v${finalAttrs.version}/aeri_${finalAttrs.version}_amd64.deb";
    hash = "sha256-L1gkAkadDm2E2A2crHdjF0dkXkVaLpqw6VA9glzw3Yo=";
  };

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
    wrapGAppsHook3
  ];

  buildInputs = [
    cairo
    gdk-pixbuf
    glib
    glib-networking
    gtk3
    hicolor-icon-theme
    libsoup_3
    openssl
    pango
    stdenv.cc.cc.lib
    webkitgtk_4_1
    zlib
  ]
  ++ runtimeLibs;

  runtimeDependencies = map lib.getLib runtimeLibs;

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out
    cp -r usr/* $out/

    for desktop in $out/share/applications/*.desktop; do
      [ -e "$desktop" ] || continue
      substituteInPlace "$desktop" \
        --replace-quiet "/usr/bin/" "$out/bin/"
    done

    runHook postInstall
  '';

  preFixup = ''
    gappsWrapperArgs+=(
      --prefix PATH : "${lib.makeBinPath [ nodejs ]}"
    )
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Fast, native YouTube Music desktop app built in Rust";
    homepage = "https://github.com/grapedjuice/aeri";
    changelog = "https://github.com/grapedjuice/aeri/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    mainProgram = "ytm-rs";
    platforms = [ "x86_64-linux" ];
  };
})

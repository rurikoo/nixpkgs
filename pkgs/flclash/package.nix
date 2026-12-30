{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  wrapGAppsHook3,
  makeWrapper,
  makeDesktopItem,
  copyDesktopItems,
  at-spi2-core,
  ayatana-ido,
  cairo,
  dbus,
  fontconfig,
  gdk-pixbuf,
  glib,
  gtk3,
  harfbuzz,
  keybinder3,
  libayatana-appindicator,
  libayatana-indicator,
  libdbusmenu-gtk3,
  libepoxy,
  libGL,
  libGLU,
  libsecret,
  libx11,
  pango,
  wayland,
  xdg-utils,
  xz,
  zlib,
  nix-update-script,
}:
let
  runtimeLibs = [
    at-spi2-core
    ayatana-ido
    cairo
    dbus
    fontconfig
    gdk-pixbuf
    glib
    gtk3
    harfbuzz
    keybinder3
    libayatana-appindicator
    libayatana-indicator
    libdbusmenu-gtk3
    libepoxy
    libGL
    libGLU
    libsecret
    libx11
    pango
    stdenv.cc.cc.lib
    wayland
    xz
    zlib
  ];
in
stdenv.mkDerivation (finalAttrs: {
  pname = "flclash";
  version = "0.9.7";

  src = fetchurl {
    url = "https://github.com/concord-net/FlClash/releases/download/v${finalAttrs.version}/FlClash-${finalAttrs.version}-linux-amd64.deb";
    hash = "sha256-5Kb0Dnf9TYZTyYZ1AS8ikGAuivc73g9uN1DGLedAqZk=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    dpkg
    makeWrapper
    wrapGAppsHook3
  ];

  buildInputs = runtimeLibs;

  runtimeDependencies = map lib.getLib runtimeLibs;
  appendRunpaths = [ "${placeholder "out"}/lib/flclash/lib" ];

  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" .
    runHook postUnpack
  '';

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontAutoPatchelf = true;
  autoPatchelfIgnoreMissingDeps = [ "libjvm.so" ];
  dontWrapGApps = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bin $out/lib/flclash $out/share/icons/hicolor/256x256/apps
    if [ -d opt/FlClash ]; then
      cp -a opt/FlClash/. $out/lib/flclash/
    elif [ -d usr/lib/flclash ]; then
      cp -a usr/lib/flclash/. $out/lib/flclash/
    else
      echo "Unexpected .deb layout" >&2
      exit 1
    fi

    chmod 0755 \
      $out/lib/flclash/FlClash \
      $out/lib/flclash/FlClashCore \
      $out/lib/flclash/FlClashHelperService

    if [ -d usr/share/icons ]; then
      cp -a usr/share/icons/. $out/share/icons/
    fi
    if [ ! -e $out/share/icons/hicolor/256x256/apps/flclash.png ] && [ -f $out/lib/flclash/data/flutter_assets/assets/images/icon.png ]; then
      install -Dm644 $out/lib/flclash/data/flutter_assets/assets/images/icon.png \
        $out/share/icons/hicolor/256x256/apps/flclash.png
    fi

    runHook postInstall
  '';

  postFixup = ''
    old_hash=$(sha256sum "$out/lib/flclash/FlClashCore" | cut -d' ' -f1)

    addAutoPatchelfSearchPath "$out/lib/flclash/lib"
    autoPatchelf \
      "$out/lib/flclash/FlClash" \
      "$out/lib/flclash/FlClashCore" \
      "$out/lib/flclash/FlClashHelperService" \
      "$out/lib/flclash/lib"
    if [ -f "$out/lib/flclash/libconcord_tsnet.so" ]; then
      autoPatchelf "$out/lib/flclash/libconcord_tsnet.so"
    fi

    new_hash=$(sha256sum "$out/lib/flclash/FlClashCore" | cut -d' ' -f1)
    if [ "$old_hash" != "$new_hash" ]; then
      sed -i "s/$old_hash/$new_hash/g" "$out/lib/flclash/manifest.json"
      found=0
      for offset in $(LC_ALL=C grep -abo "$old_hash" "$out/lib/flclash/FlClashHelperService" | cut -d: -f1); do
        printf '%s' "$new_hash" | dd of="$out/lib/flclash/FlClashHelperService" bs=1 seek="$offset" conv=notrunc status=none
        found=1
      done
      if [ "$found" -eq 0 ]; then
        echo "Expected FlClashCore SHA-256 $old_hash not found in FlClashHelperService" >&2
        exit 1
      fi
    fi

    makeWrapper "$out/lib/flclash/FlClash" "$out/bin/flclash" \
            "''${gappsWrapperArgs[@]}" \
            --set-default GDK_BACKEND x11 \
            --set FLUTTER_ENGINE_SWITCHES 1 \
            --set FLUTTER_ENGINE_SWITCH_1 enable-impeller=false \
            --prefix PATH : "${lib.makeBinPath [ xdg-utils ]}"
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "flclash";
      desktopName = "FlClash";
      comment = "Multi-platform proxy client based on ClashMeta";
      exec = "flclash %U";
      icon = "flclash";
      categories = [ "Network" ];
      startupWMClass = "com.follow.clash";
      mimeTypes = [
        "x-scheme-handler/clash"
        "x-scheme-handler/clashmeta"
        "x-scheme-handler/flclash"
      ];
    })
  ];

  passthru.updateScript = nix-update-script {
    extraArgs = [ "--use-github-releases" ];
  };

  meta = {
    description = "Multi-platform proxy client based on ClashMeta";
    homepage = "https://github.com/concord-net/FlClash";
    changelog = "https://github.com/concord-net/FlClash/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.gpl3Only;
    mainProgram = "flclash";
    platforms = [ "x86_64-linux" ];
  };
})

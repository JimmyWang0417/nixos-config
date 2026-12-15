{ pkgs, inputs }:
let
  inherit (pkgs) lib;
  # The upstream FHS wrapper imports a separate legacy package set.
  # Use its vendor payload and build the GTKmm 2 recipe with Orion's libraries.
  inherit (pkgs.nur.repos.freegoxing.baidunetdisk) version src;
  compatGtkmm = pkgs.callPackage "${inputs.nixpkgs}/pkgs/by-name/gt/gtkmm2/package.nix" {
    glibmm = pkgs.glibmm_2_4;
    cairomm = pkgs.cairomm_1_0;
    pangomm = pkgs.pangomm_1_4;
  };
  unwrapped = pkgs.stdenvNoCC.mkDerivation {
    pname = "baidunetdisk-unwrapped";
    inherit version src;
    nativeBuildInputs = [ pkgs.dpkg ];
    dontUnpack = true;
    dontFixup = true;
    installPhase = ''
      runHook preInstall
      dpkg-deb -x "$src" deb-root
      mkdir -p "$out/opt/baidunetdisk"
      cp -a deb-root/opt/baidunetdisk/. "$out/opt/baidunetdisk/"
      runHook postInstall
    '';
  };
  runtimeLibraries = with pkgs; [
    compatGtkmm
    atkmm
    glibmm_2_4
    cairomm_1_0
    pangomm_1_4
    libsigcxx_2_0
    alsa-lib
    at-spi2-core
    cairo
    cups
    dbus
    expat
    fcitx5-gtk
    fontconfig
    freetype
    gdk-pixbuf
    glib
    gtk2
    gtk3
    libappindicator-gtk3
    libdbusmenu
    libdrm
    libgbm
    libglvnd
    libpulseaudio
    libx11
    libxcb
    libxcomposite
    libxdamage
    libxext
    libxfixes
    libxkbcommon
    libxrandr
    libxtst
    libxi
    libxcursor
    libxt
    libxinerama
    libxrender
    nspr
    nss
    pango
    stdenv.cc.cc.lib
    udev
    vulkan-loader
    wayland
    xdg-utils
  ];
  desktopItem = pkgs.makeDesktopItem {
    name = "baidunetdisk";
    desktopName = "Baidu Netdisk";
    exec = "baidunetdisk %U";
    terminal = false;
    icon = "baidunetdisk";
    startupWMClass = "baidunetdisk";
    comment = "Official Baidu Netdisk desktop client";
    mimeTypes = [ "x-scheme-handler/baiduyunguanjia" ];
    categories = [ "Network" ];
    extraConfig = {
      "Name[zh_CN]" = "百度网盘";
      "Name[zh_TW]" = "百度網盤";
      "Comment[zh_CN]" = "百度网盘";
      "Comment[zh_TW]" = "百度網盤";
    };
  };
in
pkgs.buildFHSEnv {
  pname = "baidunetdisk";
  inherit version src;
  executableName = "baidunetdisk";
  targetPkgs = _: runtimeLibraries;
  multiPkgs = _: [ ];
  runScript = pkgs.writeShellScript "baidunetdisk-launcher" ''
    export LD_LIBRARY_PATH="${unwrapped}/opt/baidunetdisk''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    # This is also the vendor's official .desktop Exec flag. The outer FHS
    # environment does not imply that Chromium's own sandbox is enabled.
    exec ${unwrapped}/opt/baidunetdisk/baidunetdisk --no-sandbox "$@"
  '';
  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    cp ${desktopItem}/share/applications/*.desktop "$out/share/applications/"
    install -Dm644 ${unwrapped}/opt/baidunetdisk/baidunetdisk.svg "$out/share/icons/hicolor/scalable/apps/baidunetdisk.svg"
  '';
  passthru = {
    inherit unwrapped compatGtkmm runtimeLibraries;
    officialDownloadApi = "https://pan.baidu.com/disk/cmsdata?do=client&adCode=1";
    sourcePolicy = "GTKmm 2 recipe from the stable input, built with the caller's toolchain and runtime libraries.";
  };
  meta = {
    description = "Official Baidu Netdisk Linux desktop client";
    homepage = "https://pan.baidu.com/";
    platforms = [ "x86_64-linux" ];
    license = lib.licenses.unfree;
    sourceProvenance = with lib.sourceTypes; [ binaryNativeCode ];
    mainProgram = "baidunetdisk";
  };
}

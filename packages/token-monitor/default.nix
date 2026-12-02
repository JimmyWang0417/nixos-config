{
  appimageTools,
  fetchurl,
  lib,
}:
appimageTools.wrapType2 (finalAttrs: {
  pname = "token-monitor";
  version = "0.102.1";

  src = fetchurl {
    url = "https://github.com/Javis603/token-monitor/releases/download/v${finalAttrs.version}/Token-Monitor-${finalAttrs.version}.AppImage";
    hash = "sha256-Tjhm03cE33U9OvOJMJ1huT5B6ANCpKCf5uiNgg3Bc9s=";
  };

  # The upstream launcher uses unshare to check Electron sandbox support.
  extraPkgs = pkgs: [ pkgs.util-linux ];

  extraInstallCommands = ''
    mkdir -p "$out/share/applications"
    substitute "${finalAttrs.contents}/token-monitor.desktop" "$out/share/applications/token-monitor.desktop" \
      --replace-fail 'Exec=AppRun --no-sandbox %U' 'Exec=token-monitor %U'
    install -Dm644 "${finalAttrs.contents}/usr/share/icons/hicolor/1024x1024/apps/token-monitor.png" \
      "$out/share/icons/hicolor/1024x1024/apps/token-monitor.png"
  '';

  meta = {
    description = "Desktop monitor for AI token usage, costs, and limits";
    homepage = "https://github.com/Javis603/token-monitor";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
    mainProgram = "token-monitor";
  };
})

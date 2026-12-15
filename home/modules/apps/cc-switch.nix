{
  lib,
  pkgs,
  osConfig,
  ...
}:
let
  autostartDesktop = name: text: "${pkgs.writeTextDir name text}/${name}";
  cfg = osConfig.orion.programs.ccSwitch;
  merge = import ../../lib/merge-preferences.nix { inherit lib pkgs; };
in
lib.mkIf cfg.enable {
  home.activation.ccSwitchPreferences = merge {
    target = ".cc-switch/settings.json";
    defaults = ../../assets/apps/cc-switch.json;
    keys = [
      "lightweightMode"
      "showInTray"
      "minimizeToTrayOnClose"
      "nativeTrayMenu"
      "launchOnStartup"
      "silentStartup"
      "checkToolUpdatesOnStartup"
      "autoUpdateEnabled"
    ];
  };

  xdg.autostart.enable = true;
  xdg.autostart.entries = [
    (autostartDesktop "cc-switch.desktop" ''
      [Desktop Entry]
      Type=Application
      Version=1.0
      Name=CC Switch
      Comment=All-in-One Assistant for Claude Code, Codex & Gemini CLI
      Exec=${lib.getExe cfg.package}
      StartupNotify=false
      Terminal=false
      X-GNOME-Autostart-enabled=true
    '')
  ];
}

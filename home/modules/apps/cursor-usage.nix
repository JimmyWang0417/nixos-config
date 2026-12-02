{
  config,
  lib,
  pkgs,
  ...
}:
let
  seed = import ../../lib/seed-config.nix { inherit lib pkgs; };
in
{
  home.activation.cursorPreferences = seed {
    "${config.xdg.configHome}/Cursor/User/settings.json" = ../../assets/apps/cursor.json;
  };

  xdg.desktopEntries.cursor-usage = {
    name = "Cursor Usage";
    exec = "${pkgs.xdg-utils}/bin/xdg-open https://grok.com/dashboard/usage";
    icon = "utilities-system-monitor";
    terminal = false;
    categories = [ "Network" ];
  };
}

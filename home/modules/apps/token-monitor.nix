{
  config,
  lib,
  pkgs,
  ...
}:
let
  merge = import ../../lib/merge-preferences.nix { inherit lib pkgs; };
in
{
  home.activation.tokenMonitorPreferences = merge {
    target = "${config.xdg.configHome}/Token Monitor/settings.json";
    defaults = ../../assets/apps/token-monitor.json;
    keys = [
      "collectionMode"
      "collectionIntervalMs"
      "refreshMs"
      "tokenNumberAnimation"
    ];
  };
}

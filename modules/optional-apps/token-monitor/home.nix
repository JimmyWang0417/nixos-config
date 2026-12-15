{
  config,
  lib,
  pkgs,
  ...
}:
let
  merge = import ../../../home/lib/merge-preferences.nix { inherit lib pkgs; };
in
{
  home.activation.tokenMonitorPreferences = merge {
    target = "${config.xdg.configHome}/Token Monitor/settings.json";
    defaults = ./settings.json;
    keys = [
      "startAtLogin"
      "collectionMode"
      "collectionIntervalMs"
      "refreshMs"
      "tokenNumberAnimation"
    ];
  };
}

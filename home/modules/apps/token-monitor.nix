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
  home.activation.tokenMonitorPreferences = seed {
    "${config.xdg.configHome}/Token Monitor/settings.json" = ../../assets/apps/token-monitor.json;
  };
}

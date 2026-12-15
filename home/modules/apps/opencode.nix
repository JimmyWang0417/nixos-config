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
  home.activation.opencodePreferences = seed {
    "${config.xdg.configHome}/opencode/cli.json" = ../../assets/apps/opencode-cli.json;
    "${config.xdg.configHome}/opencode/opencode.json" = ../../assets/apps/opencode.json;
  };
}

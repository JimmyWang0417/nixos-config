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
  home.packages = [ (pkgs.callPackage ../../../packages/chatgpt { }) ];

  home.activation.chatgptPreferences = merge {
    target = "${config.xdg.configHome}/chatgpt-flags.conf";
    flags = [
      "--ozone-platform=wayland"
      "--force-prefers-reduced-motion"
    ];
  };
}

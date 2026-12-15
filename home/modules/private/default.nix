{
  config,
  lib,
  pkgs,
  ...
}:
let
  archives =
    map import [
      ./clash.nix
      ./rclone.nix
      ./jetbrains.nix
      ./cc-switch.nix
    ]
    ++ [
      {
        secret = "dsh-credentials";
        rootArg = ''"''${DSH_HOME:-$HOME/.dsh}"'';
        flat = true;
        files = [ ".credentials.yaml" ];
      }
    ]
    ++ config.orion.privateArchives;
  restore =
    archive:
    let
      root =
        if archive ? xdgDir then
          lib.escapeShellArg "${config.xdg.configHome}/${archive.xdgDir}"
        else
          archive.rootArg or ''"$HOME"/${lib.escapeShellArg archive.destination}'';
    in
    ''
      run ${pkgs.python3}/bin/python3 ${../../../lib/restore-private-archive.py} \
        --archive ${lib.escapeShellArg "/run/secrets/${archive.secret}"} \
        --root ${root} \
        --label ${lib.escapeShellArg archive.secret} \
        ${lib.optionalString (archive.flat or false) "--flat"} \
        ${
          lib.concatMapStringsSep " " (file: "--allow-file ${lib.escapeShellArg file}") (archive.files or [ ])
        } \
        ${lib.concatMapStringsSep " " (file: "--guard-file ${lib.escapeShellArg file}") (
          archive.guards or [ ]
        )}
    '';
in
{
  options.orion.privateArchives = lib.mkOption {
    type = lib.types.listOf lib.types.attrs;
    default = [ ];
    internal = true;
  };
  # Restore before user services start and before public UI defaults are seeded.
  # Missing or unreadable runtime secrets are reported and safely skipped.
  config.home.activation.privateAppConfigs =
    lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "writeBoundary" ]
      (lib.concatMapStringsSep "\n" restore archives);
}

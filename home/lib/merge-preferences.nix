# Only public defaults and the list of managed keys belong in the store.
{ lib, pkgs }:
{
  target,
  defaults ? null,
  keys ? [ ],
  flags ? [ ],
}:
let
  args =
    if defaults != null then
      [
        "--json"
        "${defaults}"
      ]
      ++ keys
    else
      [ "--flags" ] ++ flags;
in
lib.hm.dag.entryBetween [ "reloadSystemd" ] [ "writeBoundary" "privateAppConfigs" ] ''
  run ${pkgs.python3}/bin/python3 ${./merge-preferences.py} ${
    lib.escapeShellArgs ([ target ] ++ args)
  }
''

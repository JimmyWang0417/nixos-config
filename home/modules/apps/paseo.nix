{
  config,
  lib,
  pkgs,
  ...
}:
let
  seed = import ../../lib/seed-config.nix { inherit lib pkgs; };
  plugins = ../../assets/apps/paseo-plugins.json;
in
{
  # The desktop owns its daemon. Keep existing pairings and plugin paths local.
  home.activation.paseoPreferences = seed {
    ".paseo/config.json" = ../../assets/apps/paseo.json;
    "${config.xdg.configHome}/Paseo/desktop-settings.json" = ../../assets/apps/paseo-desktop.json;
  };

  # Registry plugins execute unsandboxed. Only the explicit install command
  # grants trust. Never change an existing source or re-enable a disabled plugin.
  home.packages = [
    (pkgs.writeShellApplication {
      name = "orion-paseo-plugins";
      runtimeInputs = [
        pkgs.paseo
        pkgs.jq
      ];
      text = ''
        case "''${1:-list}" in
          list) jq . ${plugins}; exit ;;
          install) ;;
          *) echo "Usage: orion-paseo-plugins [list|install]" >&2; exit 2 ;;
        esac
        root="$HOME/.paseo"
        if ! jq -e '.pluginsEnabled == true' "$root/config.json" >/dev/null; then
          echo "Enable plugins in the local Paseo app first." >&2
          exit 1
        fi
        installed=$(paseo plugin ls --home "$root" --json)
        jq -e 'type == "array" and all(.[]; .id | type == "string")' <<< "$installed" >/dev/null
        while IFS=$'\t' read -r id source; do
          if ! jq -e --arg id "$id" 'any(.[]; .id == $id)' <<< "$installed" >/dev/null; then
            paseo plugin add "$source" --id "$id" --home "$root" </dev/null
          fi
        done < <(jq -r 'to_entries[] | [.key, .value] | @tsv' ${plugins})
        paseo plugin ls --home "$root"
      '';
    })
  ];
}

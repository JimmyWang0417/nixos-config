{ lib, pkgs, ... }:
let
  plugins = lib.importJSON ./plugins.json;
  # Resolve each enabled extension at evaluation time. A future nixpkgs
  # addition automatically moves the ID out of the Marketplace fallback.
  extension = id: lib.attrByPath (lib.splitString "." id) null pkgs.vscode-extensions;
  vscode = lib.partition (id: lib.isDerivation (extension id)) plugins.vscode.enabled;
  inventory = pkgs.writeText "editor-plugins.json" (
    builtins.toJSON (
      plugins
      // {
        vscode = {
          nixpkgs = vscode.right;
          marketplace = vscode.wrong;
          inherit (plugins.vscode) disabled;
        };
      }
    )
  );
in
{
  programs.vscode.profiles.default.extensions = map extension vscode.right;

  # Contact the vendor catalogs only on explicit request, with the IDE closed.
  # Never write to an IDE's profile database or reinstall disabled extensions.
  home.packages = [
    (pkgs.writeShellApplication {
      name = "orion-editor-plugins";
      runtimeInputs = [ pkgs.gnugrep ];
      text = ''
        install_extensions() {
          local editor="$1" installed id
          shift
          installed=$("$editor" --list-extensions)
          for id in "$@"; do
            if ! grep -Fxiq -- "$id" <<< "$installed"; then
              "$editor" --install-extension "$id"
            fi
          done
        }

        case "''${1:-list}" in
          list) ${lib.getExe pkgs.jq} . ${inventory} ;;
          vscode) install_extensions ${lib.getExe pkgs.vscode} ${lib.escapeShellArgs vscode.wrong} ;;
          cursor) install_extensions ${lib.getExe pkgs.code-cursor} ${lib.escapeShellArgs plugins.cursor.enabled} ;;
          idea) ${lib.getExe pkgs.intellij-idea} installPlugins ${lib.escapeShellArgs plugins.idea.enabled} ;;
          pycharm) ${lib.getExe pkgs.pycharm} installPlugins ${lib.escapeShellArgs plugins.pycharm.enabled} ;;
          *) echo "Usage: orion-editor-plugins [list|vscode|cursor|idea|pycharm]" >&2; exit 2 ;;
        esac
      '';
    })
  ];
}

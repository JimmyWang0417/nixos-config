{ pkgs, home }:
let
  inherit (pkgs) lib;
  # Exercise the actual activation commands with all paths relative to test HOME.
  activate = pkgs.writeShellScript "activate-app-preferences" ''
    set -eu
    run() { "$@"; }
    ${builtins.replaceStrings [ "${home.homeDirectory}/" ] [ "" ] (
      lib.concatMapStringsSep "\n" (name: home.activation.${name}.data) [
        "ccSwitchPreferences"
        "paseoPreferences"
        "tokenMonitorPreferences"
        "chatgptPreferences"
      ]
    )}
  '';
  # Run the pinned nixpkgs launcher, replacing only the graphical payload.
  probe =
    pkgs.runCommand "chatgpt-probe"
      {
        inherit (pkgs.chatgpt) version;
        meta.mainProgram = "chatgpt";
      }
      ''
        mkdir -p "$out/bin" "$out/share/applications"
        ln -s ${lib.getExe pkgs.chatgpt.launcher} "$out/bin/chatgpt"
        echo 'Exec=chatgpt %U' > "$out/share/applications/chatgpt.desktop"
      '';
  wrapped = pkgs.callPackage ../packages/chatgpt { chatgpt = probe; };
in
pkgs.runCommand "app-preferences-tests"
  {
    CHATGPT_EXECUTABLE = pkgs.writeShellScript "print-args" ''printf '%s\n' "$@"'';
    CHATGPT_RESOURCES_CACHE_KEY = "test";
  }
  ''
    export CHATGPT_RESOURCES_SOURCE="$TMPDIR/resources"
    mkdir -p "$CHATGPT_RESOURCES_SOURCE/plugins"
    ${lib.getExe pkgs.python3} ${./app-preferences.py} ${activate} ${wrapped}
    touch "$out"
  ''

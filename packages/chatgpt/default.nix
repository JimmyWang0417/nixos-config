{
  lib,
  chatgpt,
  symlinkJoin,
  writeShellApplication,
}:
let
  # The nixpkgs launcher forwards argv but does not read chatgpt-flags.conf.
  launcher = writeShellApplication {
    name = "chatgpt";
    text = ''
      file="''${XDG_CONFIG_HOME:-$HOME/.config}/chatgpt-flags.conf"
      flags=()
      if [[ -f "$file" && -r "$file" ]]; then
        while IFS= read -r flag || [[ -n "$flag" ]]; do
          flag="''${flag#"''${flag%%[![:space:]]*}"}"
          flag="''${flag%"''${flag##*[![:space:]]}"}"
          case "$flag" in
            ""|"#"*) continue ;;
            --ozone-platform=wayland)
              # Let upstream add Wayland exactly once, with IME support.
              # Without WAYLAND_DISPLAY it leaves the Xfce X11 session alone.
              export NIXOS_OZONE_WL=1
              ;;
            *) flags+=("$flag") ;;
          esac
        done < "$file"
      fi
      exec ${lib.getExe chatgpt} "''${flags[@]}" "$@"
    '';
  };
in
symlinkJoin {
  name = "chatgpt-${chatgpt.version}";
  paths = [ chatgpt ];
  postBuild = ''
    ln -sfn ${lib.getExe launcher} "$out/bin/chatgpt"
    desktop=share/applications/chatgpt.desktop
    rm "$out/$desktop"
    substitute "${chatgpt}/$desktop" "$out/$desktop" \
      --replace-fail 'Exec=chatgpt ' "Exec=$out/bin/chatgpt "
  '';
  meta = chatgpt.meta;
}

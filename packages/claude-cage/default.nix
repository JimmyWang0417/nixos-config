{ pkgs, cage }:
let
  inherit (pkgs) lib;
  runtime = import ./runtime.nix { inherit pkgs; };
in
# Keep NUR's release, unpacking, dependencies and install checks. Orion needs
# the same firmware layout and input method for both entry points.
cage.overrideAttrs (
  finalAttrs: previous: {
    buildInputs = previous.buildInputs ++ [ pkgs.fcitx5-gtk ];
    postInstall = ''
      if [ -d usr/share/doc ]; then
        cp -a usr/share/doc "$out/share/"
      fi
    '';
    preFixup = ''
      gappsWrapperArgs+=(
        --prefix PATH : ${runtime.path}
        --prefix GTK_PATH : ${lib.getLib pkgs.fcitx5-gtk}/lib/gtk-3.0
        --set-default SSL_CERT_FILE ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt
        --set-default QEMU_SYSTEM_X86_64 ${runtime.qemu}/bin/qemu-system-x86_64
      )
    '';
    postFixup = ''
      mkdir -p "$out/bin"
      for program in cage cage-desktop; do
        wrapGApp "$out/lib/claude-cage/$program"
      done
      ln -s ../lib/claude-cage/cage "$out/bin/claude-cage"
      ln -s ../lib/claude-cage/cage-desktop "$out/bin/cage-desktop"
    '';
    passthru = (previous.passthru or { }) // {
      inherit runtime;
      tests.runtime = import ../../tests/claude-cage.nix {
        inherit pkgs;
        cage = finalAttrs.finalPackage;
      };
    };
  }
)

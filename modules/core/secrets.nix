{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.orion.secrets;
  secretsDir = ../../secrets;
  archives = builtins.removeAttrs discovered cfg.inactiveArchives;
  discovered = lib.mapAttrs' (file: _: lib.nameValuePair (lib.removeSuffix ".sops" file) file) (
    lib.filterAttrs (file: type: type == "regular" && lib.hasSuffix ".sops" file) (
      builtins.readDir secretsDir
    )
  );
  userKeyDir = config.users.users.jimmywang0417.home + "/.config/sops/age/orion";
  userKeyFiles = [
    "${userKeyDir}/personal.age"
  ]
  ++ map (name: "${userKeyDir}/files/${name}.age") (builtins.attrNames archives);
  userKeys = pkgs.writeShellScript "orion-sops-user-keys" ''
    exec ${lib.getExe' pkgs.coreutils "cat"} -- ${lib.escapeShellArgs userKeyFiles}
  '';
in
{
  options.orion.secrets.inactiveArchives = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Encrypted archives to keep out of runtime decryption.";
  };
  options.orion.secrets.enable = lib.mkEnableOption "sops-nix age decryption";

  config = lib.mkIf cfg.enable {
    sops.age = {
      keyFile = "/var/lib/sops-nix/orion-host.age";
      generateKey = true;
      sshKeyPaths = [ ];
    };
    sops.gnupg.sshKeyPaths = [ ];
    sops.environment.SOPS_AGE_KEY_CMD = "${userKeys}";
    systemd.services.sops-install-secrets.unitConfig.RequiresMountsFor =
      lib.mkIf config.sops.useSystemdActivation
        [
          userKeyDir
        ];

    # Each file is one sops binary blob (a tar of that concern). Mode 0400.
    sops.secrets = lib.mapAttrs (_name: file: {
      sopsFile = secretsDir + "/${file}";
      format = "binary";
      mode = "0400";
      owner = "jimmywang0417";
      group = "jimmywang0417";
    }) archives;
  };
}

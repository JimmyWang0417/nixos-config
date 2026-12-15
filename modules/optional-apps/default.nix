{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  catalog = import ./catalog.nix {
    inherit inputs;
    system = pkgs.stdenv.hostPlatform.system;
  };
  selected = lib.unique config.orion.optionalApps;
  active = lib.getAttrs selected catalog;
  inactive = builtins.removeAttrs catalog selected;
  archives = apps: lib.concatMap (app: app.archives or [ ]) (builtins.attrValues apps);
in
{
  options.orion.optionalApps = lib.mkOption {
    type = lib.types.listOf (lib.types.enum (builtins.attrNames catalog));
    default = [ ];
    description = "Optional applications to install with their saved Home Manager configuration.";
  };

  config = {
    environment.systemPackages = map (app: app.package) (builtins.attrValues active);
    home-manager.users.jimmywang0417 = {
      imports = map (app: app.home) (builtins.attrValues active);
      orion.privateArchives = archives active;
    };
    orion.secrets.inactiveArchives = map (entry: entry.secret) (archives inactive);
  };
}

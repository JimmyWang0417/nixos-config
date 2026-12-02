{ config, lib, ... }:
let
  cfg = config.orion.nix;
in
{
  options.orion.nix = {
    enable = lib.mkEnableOption "flakes and the Nix daemon settings";
    allowUnfree = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Needed for the NVIDIA userspace driver and the unfree apps installed on Orion.";
    };
    chinaMirrors.enable = lib.mkEnableOption "the Chinese mirrors, official cache, and public NUR cache";
    chinaMirrors.substituters = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "https://mirrors.ustc.edu.cn/nix-channels/store"
        "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
        "https://cache.nixos.org/"
        "https://jimmywang0417-nur.cachix.org"
      ];
      description = ''
        USTC and TUNA mirror cache.nixos.org, followed by the official cache
        and the public jimmywang0417-nur Cachix cache.
        The same list is repeated in flake.nix nixConfig and bootstrap/install.sh.
      '';
    };
  };

  # Substituters, the proxy, and http-connections are applied in nix-download.nix.
  config = lib.mkIf cfg.enable {
    nixpkgs.config.allowUnfree = cfg.allowUnfree;
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
  };
}

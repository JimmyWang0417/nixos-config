{
  description = "Jimmy Wang's NixOS configuration. Current host: orion (Orion-Laptop).";

  # Binary caches only. Flake inputs stay on their pinned GitHub revisions.
  # Keep this list identical to orion.nix.chinaMirrors.substituters.
  nixConfig = {
    substituters = [
      "https://mirrors.ustc.edu.cn/nix-channels/store"
      "https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store"
      "https://cache.nixos.org/"
      "https://jimmywang0417.cachix.org"
    ];
    extra-trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "jimmywang0417.cachix.org-1:xLqnaqyVcB5wWWKJnBgEoTFa+FiCBnj1LXnIvXzhPLY="
    ];
  };

  inputs = {
    # Only reuse the GTKmm 2 expression removed from unstable. Orion provides
    # all build and runtime dependencies from its global unstable package set.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs-unstable";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs-unstable";

    treefmt-nix.url = "github:numtide/treefmt-nix";
    treefmt-nix.inputs.nixpkgs.follows = "nixpkgs-unstable";

    git-hooks.url = "github:cachix/git-hooks.nix";
    git-hooks.inputs.nixpkgs.follows = "nixpkgs-unstable";

    # nixos-hardware publishes master only.
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs-unstable";

    sops-nix.url = "github:Mic92/sops-nix";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs-unstable";

    # Single active source for the complete system and all applications.
    # nixos-unstable passes NixOS channel tests before advancing.
    # Upstream stable application releases are packaged on this rolling branch;
    # choosing unstable does not force applications onto upstream prereleases.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Track NUR's default branch and build its repos against system unstable.
    nur.url = "github:nix-community/NUR";
    nur.inputs.nixpkgs.follows = "nixpkgs-unstable";

    # Custom packages, patches and their release updates live in nur-packages.
    nur-packages.url = "github:JimmyWang0417/nur-packages";
    nur-packages.inputs.nixpkgs.follows = "nixpkgs-unstable";

  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nixos-hardware,
      sops-nix,
      nur,
      ...
    }@inputs:
    let
      lib = inputs.nixpkgs-unstable.lib;
      toolsPkgs = import inputs.nixpkgs-unstable { system = "x86_64-linux"; };
      quality = import ./nix/quality.nix {
        inherit inputs self;
        pkgs = toolsPkgs;
      };
      mkHost =
        name: spec:
        lib.nixosSystem {
          system = spec.system;
          specialArgs = {
            inherit inputs;
            # Explicit fallback interface; unused unless a module requests it.
            # Do not alias this to pkgs: that would silently restore old apps.
            pkgsStable = import nixpkgs {
              system = spec.system;
              config.allowUnfree = true;
            };
            hostName = spec.hostName;
            host = spec // {
              inherit name;
            };
          };
          modules = [
            ./modules
            home-manager.nixosModules.home-manager
            sops-nix.nixosModules.sops
            nur.modules.nixos.default
          ]
          ++ spec.modules;
        };
    in
    {
      nixosConfigurations = lib.mapAttrs mkHost {
        orion = {
          system = "x86_64-linux";
          hostName = "Orion-Laptop";
          modules = [ ./hosts/orion ];
        };
      };

      formatter.x86_64-linux = quality.formatter;
      checks.x86_64-linux = quality.checks // {
        claude-cage-runtime =
          self.nixosConfigurations.orion.config.orion.programs.claudeCage.package.tests.runtime;
        node-xdg = import ./tests/node-xdg-check.nix { pkgs = toolsPkgs; };
        app-preferences = import ./tests/app-preferences.nix {
          pkgs = self.nixosConfigurations.orion.pkgs;
          # Exercise archived preferences only in an isolated test profile.
          home =
            (self.nixosConfigurations.orion.extendModules {
              modules = [ { orion.optionalApps = [ "token-monitor" ]; } ];
            }).config.home-manager.users.jimmywang0417.home;
        };
        native-clients = import ./tests/native-clients.nix {
          pkgs = self.nixosConfigurations.orion.pkgs;
          baidu = import ./packages/baidunetdisk {
            inherit inputs;
            pkgs = self.nixosConfigurations.orion.pkgs;
          };
          dingtalk = self.nixosConfigurations.orion.pkgs.nur.repos.yakkhini.dingtalk;
        };
        neovim-commands = import ./tests/neovim.nix { pkgs = toolsPkgs; };
        ranger-previews = import ./tests/ranger.nix { pkgs = toolsPkgs; };
        ark-archives = import ./tests/ark.nix {
          pkgs = toolsPkgs;
          ark = self.nixosConfigurations.orion.config.orion.archives.ark.package;
        };
      };

      devShells.x86_64-linux.default = toolsPkgs.mkShell {
        packages = [
          toolsPkgs.git
          toolsPkgs.python3
        ]
        ++ quality.packages;
        shellHook = quality.shellHook;
      };
    };
}

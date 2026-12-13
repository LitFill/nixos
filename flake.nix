{
  description = "NixOS configs (multi-host)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    koki.url = "github:LitFill/koki";

    nix-on-droid = {
      # testing, not default branch: default still bundles proot-termux
      # 2024-05-04, whose PTY handling breaks tcgetattr under glibc >= 2.42
      # (nixpkgs >= 26.05) — "getting pseudoterminal attributes: Permission
      # denied" on every on-device build. PR #529 / testing has the fix.
      # TODO: switch back to the default branch once PR #529 lands there.
      url = "github:nix-community/nix-on-droid/testing";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    inputs:
    let
      # Shared home-manager module, parameterised only by the per-host
      # home directory. Reused by every NixOS host below and by the
      # standalone homeConfigurations.
      mkHome =
        { homeDirectory }:
        {
          imports = [ ./home/common.nix ];
          home.username = "litfill";
          home.homeDirectory = homeDirectory;
        };

      # Multi-host factory: a host is hosts/<hostName>/default.nix, which imports shared modules/ it needs. Add a host: create that dir + one mkNixosHost entry below.
      mkNixosHost =
        {
          system,
          hostName,
          homeDirectory,
        }:
        inputs.nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs;
            nixvim = inputs.nixvim;
            nixpkgs = inputs.nixpkgs;
          };
          modules = [
            inputs.home-manager.nixosModules.home-manager
            ./hosts/${hostName}/default.nix
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = {
                inherit (inputs) nixvim nixpkgs;
              };
              home-manager.users.litfill = mkHome { inherit homeDirectory; };
            }
          ];
        };
      mkDroid =
        {
          hostName,
          system ? "aarch64-linux",
        }:
        inputs.nix-on-droid.lib.nixOnDroidConfiguration {
          pkgs = import inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [ inputs.nix-on-droid.overlays.default ];
          };
          modules = [
            ./hosts/${hostName}/nix-on-droid.nix
            ./modules/shared/timezone.nix
          ];
          extraSpecialArgs = {
            inherit inputs;
            inherit (inputs) nixvim nixpkgs koki;
          };
        };
    in
    {
      nixosConfigurations = {
        perihelion = mkNixosHost {
          system = "x86_64-linux";
          hostName = "perihelion";
          homeDirectory = "/home/litfill";
        };
      };

      nixOnDroidConfigurations = {
        wismaitix = mkDroid {
          hostName = "wismaitix";
          system = "aarch64-linux";
        };
      };

      # aarch64 check: only built by an aarch64 builder (e.g. on wismaitix itself);
      # on x86_64 hosts flake check evaluates it but does not build it.
      checks.aarch64-linux.wismaitix =
        inputs.self.nixOnDroidConfigurations.wismaitix.config.build.activationPackage;

      # eval-only: forces wismaitix HM config evaluation on x86_64 builders.
      # (activationPackage.drvPath is NOT pure-evaluable: its buildCommand uses
      # builtins.storePath for the proot binary; an HM file drvPath is.)
      checks.x86_64-linux.wismaitix-eval =
        inputs.nixpkgs.legacyPackages.x86_64-linux.runCommand "wismaitix-eval" { } ''
          echo ${builtins.unsafeDiscardStringContext
            inputs.self.nixOnDroidConfigurations.wismaitix.config.home-manager.config.xdg.configFile."wismaitix/sshd_config".source.drvPath} > $out
        '';

      formatter.x86_64-linux = inputs.nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;

      homeConfigurations.litfill = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = inputs.nixpkgs.legacyPackages.x86_64-linux;
        extraSpecialArgs = {
          inherit (inputs) nixvim nixpkgs;
        };
        modules = [ (mkHome { homeDirectory = "/home/litfill"; }) ];
      };
    };
}

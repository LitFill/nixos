{
  description = "NixOS configs (multi-host)";

  # Applied when building from a desktop (e.g. wismegas's activationPackage
  # on perihelion); perihelion also carries these in nix.settings.
  # `nix build` needs `--accept-flake-config` from an untrusted user.
  nixConfig = {
    extra-substituters = [
      "https://nix-on-droid.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-on-droid.cachix.org-1:56snoMJTXmDRC1Ei24CmKoUqvHJ9XCp+nidK7qkMQrU="
    ];
  };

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
      url = "github:nix-community/nix-on-droid";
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
            overlays = [ inputs.nix-on-droid.overlays.default ];
          };
          modules = [ ./hosts/${hostName}/nix-on-droid.nix ];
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
        wismegas = mkDroid {
          hostName = "wismegas";
          system = "aarch64-linux";
        };
      };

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

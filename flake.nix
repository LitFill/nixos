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
    in
    {
      nixosConfigurations = {
        perihelion = mkNixosHost {
          system = "x86_64-linux";
          hostName = "perihelion";
          homeDirectory = "/home/litfill";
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

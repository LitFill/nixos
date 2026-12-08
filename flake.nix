{
  description = "NixOS config for perihelion + nix-on-droid tablet";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    koki = {
      url = "github:LitFill/koki";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-on-droid = {
      url = "github:nix-community/nix-on-droid";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nixvim,
      koki,
      nix-on-droid,
      ...
    }:
    let
      system = "x86_64-linux";
      tabletSystem = "aarch64-linux";

      # Home-manager config module - imports shared home config
      homeModule = {
        imports = [
          nixvim.homeModules.nixvim
          ./home/common.nix
          # nixvim nixpkgs source follows flake's nixpkgs
          { programs.nixvim.nixpkgs.source = nixpkgs; }
        ];
      };

      # NixOS host config
      mkNixosHost =
        {
          system,
          hostName,
          hostModules ? [ ],
          ...
        }:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = { inherit koki nixvim; };
          modules = nixpkgs.lib.flatten [
            ./hosts/${hostName}/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.users.litfill = homeModule;
            }
            hostModules
          ];
        };

      # Perihelion (desktop)
      perihelionConfig = mkNixosHost {
        inherit system;
        hostName = "perihelion";
        hostModules = [ ];
      };

      # Tablet (nix-on-droid) - uses different configuration interface
      tabletPkgs = import nixpkgs {
        inherit tabletSystem;
        overlays = [ nix-on-droid.overlays.default ];
      };

    in
    {
      # NixOS configurations
      nixosConfigurations.perihelion = perihelionConfig;

      # nix-on-droid configurations
      nixOnDroidConfigurations.default = nix-on-droid.lib.nixOnDroidConfiguration {
        pkgs = tabletPkgs;
        modules = [ ./hosts/tablet/nix-on-droid.nix ];
        extraSpecialArgs = { inherit koki nixvim; };
      };
      # Standalone home-manager (for both arches)
      homeConfigurations.litfill = home-manager.lib.homeManagerConfiguration {
        inherit (nixpkgs.legacyPackages.${system}) pkgs;
        modules = [
          homeModule
          { home.username = "litfill"; home.homeDirectory = "/home/litfill"; }
        ];
      };

      homeConfigurations.litfill-aarch64 = home-manager.lib.homeManagerConfiguration {
        inherit (tabletPkgs) pkgs;
        modules = [
          homeModule
          { home.username = "litfill"; home.homeDirectory = "/data/data/com.termux.nix/files/home"; }
        ];
      };

    };
}

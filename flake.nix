{
  description = "NixOS config for perihelion";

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

    koki.url = "github:LitFill/koki";
  };

  outputs = inputs:
    let
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.perihelion = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          inputs.home-manager.nixosModules.home-manager
          ./modules/features/home-manager/default.nix
          { home-manager.users.litfill.imports = [ inputs.nixvim.homeModules.nixvim { programs.nixvim.nixpkgs = { source = inputs.nixpkgs; config.allowUnfree = true; }; } ]; }
          ./modules/hosts/perihelion/hostConfiguration.nix
          ./modules/systems/core/default.nix
          ./modules/systems/graphics/default.nix
          ./modules/systems/networking/default.nix
          ./modules/systems/audio/default.nix
          ./modules/systems/printing/default.nix
        ];
      };

      homeConfigurations.litfill = inputs.home-manager.lib.homeManagerConfiguration {
        inherit (inputs.nixpkgs.legacyPackages.${system}) pkgs;
        modules = [ inputs.nixvim.homeModules.nixvim { programs.nixvim.nixpkgs = { source = inputs.nixpkgs; config.allowUnfree = true; }; } ./modules/features/home-manager/default.nix ];
      };
    };
}

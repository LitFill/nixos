{
  description = "NixOS config for perihelion";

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
      system = "x86_64-linux";
    in
    {
      nixosConfigurations.perihelion = inputs.nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs; };
        modules = [
          inputs.home-manager.nixosModules.home-manager
          ./modules/features/home-manager/default.nix
          ./modules/hosts/perihelion/default.nix
          ./modules/hosts/perihelion/hardware.nix
          ./modules/hosts/perihelion/keyd.nix
          ./modules/hosts/perihelion/nix-ld.nix
          ./modules/users/litfill.nix
          ./modules/systems/core/default.nix
          ./modules/systems/graphics/default.nix
          ./modules/systems/networking/default.nix
          ./modules/systems/audio/default.nix
          ./modules/systems/printing/default.nix
        ];
      };

      formatter.${system} = inputs.nixpkgs.legacyPackages.${system}.nixfmt-tree;

      homeConfigurations.litfill = inputs.home-manager.lib.homeManagerConfiguration {
        inherit (inputs.nixpkgs.legacyPackages.${system}) pkgs;
        modules = [ (import ./modules/features/home-manager/user.nix { inherit inputs; }) ];
      };
    };
}

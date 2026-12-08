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

      formatter.${system} =
        let
          pkgs = inputs.nixpkgs.legacyPackages.${system};
        in
        pkgs.writeShellScriptBin "nix-fmt" ''
          if [ "$#" -eq 0 ]; then
            find . -name '*.nix' -not -path './.git/*' -print0 | xargs -0 ${pkgs.nixfmt}/bin/nixfmt
          else
            exec ${pkgs.nixfmt}/bin/nixfmt "$@"
          fi
        '';

      homeConfigurations.litfill = inputs.home-manager.lib.homeManagerConfiguration {
        inherit (inputs.nixpkgs.legacyPackages.${system}) pkgs;
        modules = [ (import ./modules/features/home-manager/user.nix { inherit inputs; }) ];
      };
    };
}

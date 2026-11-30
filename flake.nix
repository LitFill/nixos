{
  description = "NixOS config for perihelion";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim.url = "github:nix-community/nixvim";

    koki.url = "github:LitFill/koki";
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      nixvim,
      koki,
      ...
    }:
    let
      system = "x86_64-linux";

      # The single home-manager user entry, shared by the NixOS host and the
      # standalone `homeConfigurations.litfill` (same HM generation either way).
      homeConfig =
        { nixvim, hmConfigPath, hmFilesPath }:
        {
          imports = [
            nixvim.homeModules.nixvim
            (hmConfigPath + "/git.nix")
            (hmConfigPath + "/shell.nix")
            (hmConfigPath + "/nixvim.nix")
            (hmConfigPath + "/packages.nix")
            (hmConfigPath + "/security.nix")
          ];

          home.username = "litfill";
          home.homeDirectory = "/home/litfill";
          home.stateVersion = "26.05";

          accounts.email.accounts.litfill = {
            primary = true;
            realName = "LitFill";
            address = "marrazzy54@gmail.com";
          };

          programs.home-manager.enable = true;
          fonts.fontconfig.enable = true;

          home.shell.enableNushellIntegration = true;
          home.sessionPath = [
            "/home/litfill/.local/bin"
            "/home/litfill/.local/share/pnpm"
          ];

          home.file = {
            "stylua.toml".source = hmFilesPath + "/stylua.toml";
            "fourmolu.yaml".source = hmFilesPath + "/fourmolu.yaml";
            ".bash_functions".source = hmFilesPath + "/functions.bash";
            ".ocamlinit".text = ''
              #require "core.top";;
              #require "ppx_jane";;
              open Base;;
            '';
          };

          xdg.configFile = {
            "nushell/functions.nu".source = hmFilesPath + "/functions.nu";
            "nvim/lua/get_short_path.lua".source = hmFilesPath + "/nvim/get_short_path.lua";
            "nvim/lua/setup_haskell.lua".source = hmFilesPath + "/nvim/setup_haskell.lua";
            "nvim/syntax/io.vim".source = hmFilesPath + "/nvim/syntax/io.vim";
            "fontconfig/conf.d/10-monaspace.conf".text = ''
              <?xml version="1.0"?>
              <!DOCTYPE fontconfig SYSTEM "fonts.dtd">
              <fontconfig>
                <!-- Monaspace wins for every monospace request (terminals, editors). -->
                <alias binding="same">
                  <family>monospace</family>
                  <prefer>
                    <family>MonaspiceNe Nerd Font Mono</family>
                  </prefer>
                </alias>
              </fontconfig>
            '';
          };
        };

      mkHomeConfig = homeConfig {
        inherit nixvim;
        hmConfigPath = ./home-manager-config;
        hmFilesPath = ./home-manager-files;
      };
    in
    {
      nixosConfigurations.perihelion = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit koki; };
        modules = [
          ./configuration.nix
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.litfill = mkHomeConfig;
          }
        ];
      };

      homeConfigurations.litfill = home-manager.lib.homeManagerConfiguration {
        inherit (nixpkgs.legacyPackages.${system}) pkgs;
        modules = [ mkHomeConfig ];
      };
    };
}
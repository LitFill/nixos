{
  config,
  nixvim,
  nixpkgs,
  ...
}:

{
  imports = [
    nixvim.homeModules.nixvim
    ./git.nix
    ./shell.nix
    ./nixvim.nix
    ./packages.nix
    ./security.nix
  ];

  programs.nixvim.nixpkgs = {
    source = nixpkgs;
    config.allowUnfree = true;
  };

  # home.username / home.homeDirectory are set per-host in flake.nix
  # (mkHome), so this module can be reused by other hosts/arches.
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
    "${config.home.homeDirectory}/.local/bin"
    "${config.home.homeDirectory}/.local/share/pnpm"
  ];

  home.file = {
    "stylua.toml".source = ../home-manager-files/stylua.toml;
    "fourmolu.yaml".source = ../home-manager-files/fourmolu.yaml;
    ".bash_functions".source = ../home-manager-files/functions.bash;
    ".ocamlinit".text = ''
      #require "core.top";;
      #require "ppx_jane";;
      open Base;;
    '';
  };

  xdg.configFile = {
    "nushell/functions.nu".source = ../home-manager-files/functions.nu;
    "nvim/lua/get_short_path.lua".source = ../home-manager-files/nvim/get_short_path.lua;
    "nvim/lua/setup_haskell.lua".source = ../home-manager-files/nvim/setup_haskell.lua;
    "nvim/syntax/io.vim".source = ../home-manager-files/nvim/syntax/io.vim;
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
}

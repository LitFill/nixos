{ config, pkgs, lib, nixvim, koki, ... }:
{
  # nix-on-droid state version (matches nix-on-droid release, not nixpkgs)
  system.stateVersion = "24.05";

  # Hostname
  networking.hostName = "tablet";

  # Timezone (duplicate from perihelion - two lines, no shared module)
  time.timeZone = "Asia/Jakarta";
  i18n.defaultLocale = "en_US.UTF-8";

  # Packages for the nix-on-droid environment
  # Note: uses environment.packages not environment.systemPackages
  environment.packages = with pkgs; [
    # Core CLI
    git curl wget htop btop neovim

    # Terminal tools
    eza bat fd ripgrep ncdu btop
    difftastic
    yazi
    zoxide
    fzf
    carapace

    # Development
    nixfmt
    nixpkgs-fmt
    stylua
    fourmolu
    shfmt
    taplo
    clang-format
    rustfmt

    # Misc
    fastfetch
    termux-api
  ];

  # Use nix-on-droid default user (nix-on-droid)
  # Do NOT override user.uid/user.gid - let nix-on-droid detect from Android
  user = {
    userName = "nix-on-droid";
    shell = pkgs.nushell;
  };

  # Home-manager configuration (shared)
  # nix-on-droid uses home-manager.config (submodule), not home-manager.users.<name>
  home-manager = {
    backupFileExtension = "hm-bak";
    useGlobalPkgs = true;
    useUserPackages = true;

    config =
      { config, lib, pkgs, ... }:
      {
        # Home Manager state version matches nix-on-droid
        home.stateVersion = "24.05";

        imports = [
          # nixvim home module
          nixvim.homeModules.nixvim
          # shared home config
          ../../home/common.nix
        ];
      };
  };

  # SSH (run manually or via script, no systemd service)
  # programs.openssh.enable = true;  # not available in nix-on-droid

  # Shell
  programs.nushell.enable = true;
  programs.bash.enable = true;
  programs.fish.enable = true;
  programs.carapace.enable = true;
  programs.fzf.enable = true;
  programs.zoxide.enable = true;

  # Git
  programs.git.enable = true;
  programs.gh.enable = true;

  # Password store
  programs.password-store.enable = true;
  programs.gpg.enable = true;
}
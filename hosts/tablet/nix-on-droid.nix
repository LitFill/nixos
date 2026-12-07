{ config, pkgs, lib, nixvim, koki, ... }:
{
  # nix-on-droid state version
  system.stateVersion = "26.05";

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

  # User configuration - minimal, let home-manager handle the rest
  users.users.litfill = {
    isNormalUser = true;
    uid = 1000;
    group = "litfill";
    home = "/data/data/com.termux/files/home/litfill";  # nix-on-droid home
    shell = pkgs.nushell;
    extraGroups = [ "wheel" "network" ];
  };

  users.groups.litfill = {};

  # Home-manager configuration (shared)
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    users.litfill = {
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
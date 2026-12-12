{
  config,
  pkgs,
  lib,
  nixvim,
  nixpkgs,
  koki,
  ...
}:
{
  # nix-on-droid state version (matches nix-on-droid release, not nixpkgs)
  system.stateVersion = "24.05";

  # Hostname

  # Timezone (duplicate from perihelion - two lines, no shared module)
  time.timeZone = "Asia/Jakarta";

  # Packages for the nix-on-droid environment
  # Note: uses environment.packages not environment.systemPackages
  environment.packages = with pkgs; [
    # Core CLI
    git
    curl
    wget
    htop
    btop
    neovim

    # Terminal tools
    eza
    bat
    fd
    ripgrep
    ncdu
    btop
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
    clang-tools
    rustfmt

    # Misc
    fastfetch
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
    extraSpecialArgs = { inherit nixvim nixpkgs; };
    useGlobalPkgs = true;
    useUserPackages = true;

    config =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        # Home Manager state version matches nix-on-droid
        home.stateVersion = lib.mkForce "24.05";
        programs.password-store.settings.PASSWORD_STORE_DIR = "${config.xdg.dataHome}/password-store";

        imports = [
          # shared home config
          ../../home/common.nix
        ];
      };
  };

  # SSH (run manually or via script, no systemd service)
  # programs.openssh.enable = true;  # not available in nix-on-droid

  # Shell
}

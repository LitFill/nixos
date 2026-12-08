{ inputs, pkgs, ... }:

{
  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Nix packman setting
  nix.settings = {
    extra-experimental-features = [
      "nix-command"
      "flakes"
      "pipe-operators"
    ];
    trusted-users = [
      "root"
      "litfill"
    ];
  };

  # Automatic garbage collection
  nix.gc = {
    automatic = true;
    dates = "03:00";
  };

  boot.kernelPackages = pkgs.linuxPackages_6_12;

  # ZRAM swap for memory pressure relief
  zramSwap.enable = true;

  # This host has no ld.so.conf/ld.so.cache, so dlopen by soname fails. Programs
  # that dlopen (the omp computer tool needs libwayland-client + libpipewire)
  # get the system library dir through the environment instead.
  environment.sessionVariables.LD_LIBRARY_PATH = [ "/run/current-system/sw/lib" ];

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    aria2
    bat
    btop
    curl
    difftastic
    eza
    fastfetch
    fd
    file
    fzf
    git
    glow
    gnupg
    imv
    iotop
    lm_sensors
    mpv
    ncdu
    nerd-fonts.monaspace
    nethogs
    nh
    niri
    nix-output-monitor
    nixfmt
    pass
    passExtensions.pass-otp
    ripgrep
    rsync
    sd
    shellcheck
    tailscale
    tealdeer
    tmux
    wget
    wayland
    wezterm
    yazi

    # koka package manager (github:LitFill/koki)
    inputs.koki.packages.x86_64-linux.default

    kdePackages.kdialog
    krita
  ];

  # This value determines the NixOS release from which the default settings for
  # stateful data, like file locations and database versions on your system
  # were taken. It's perfectly fine and recommended to leave this value at the
  # release version of the first install of this system.  Before changing this
  # value read the documentation for this option (e.g. man configuration.nix or
  # on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."litfill" = {
    isNormalUser = true;
    description = "LitFill";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };
}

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
  };

  # Automatic garbage collection
  nix.gc = {
    automatic = true;
    dates = "03:00";
    options = "--delete-older-than 30d";
  };

  boot.kernelPackages = pkgs.linuxPackages_7_3;

  # ZRAM swap for memory pressure relief
  zramSwap.enable = true;

  # This host has no ld.so.conf/ld.so.cache, so dlopen by soname fails. Programs
  # that dlopen (the omp computer tool needs libwayland-client + libpipewire)
  # get the system library dir through the environment instead.
  environment.sessionVariables.LD_LIBRARY_PATH = [ "/run/current-system/sw/lib" ];

  fonts.packages = [ pkgs.oxygenfonts ];

  # Host-bound system packages only; portable CLI tools live in
  # home/packages.nix (shared with nix-on-droid).
  environment.systemPackages = with pkgs; [
    imv
    iotop
    lm_sensors
    mpv
    nerd-fonts.monaspace
    nethogs
    nh
    niri
    nix-output-monitor
    passExtensions.pass-otp
    tailscale
    wayland
    wezterm

    # koka package manager (github:LitFill/koki)
    inputs.koki.packages.${pkgs.stdenv.hostPlatform.system}.default

    kdePackages.kdialog
    kdePackages.oxygen
    kdePackages.oxygen-icons
    kdePackages.oxygen-sounds
    krita
  ];
}

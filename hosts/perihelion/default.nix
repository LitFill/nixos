{ ... }:

{
  imports = [
    ./hardware.nix
    ./keyd.nix
    ./nix-ld.nix
    ./graphics.nix
    ../../modules/users/litfill.nix
    ../../modules/systems/core/default.nix
    ../../modules/systems/desktop.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Time zone.
  time.timeZone = "Asia/Jakarta";

  # Internationalisation.
  i18n.defaultLocale = "id_ID.UTF-8";

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      PermitRootLogin = "no";
      ChallengeResponseAuthentication = false;
      UsePAM = false;
      KbdInteractiveAuthentication = false;
    };
  };

  networking.hostName = "perihelion";

  nix.settings = {
    trusted-users = [
      "litfill"
    ];
    # Building wismaitix (nix-on-droid, aarch64) from this x86_64 host:
    # emulation for native aarch64 builds plus the nix-on-droid cache,
    # which holds the prebuilt proot-termux-static binary the wismaitix
    # generation hardcodes (no substituter can build it locally).
    extra-substituters = [
      "https://nix-on-droid.cachix.org"
    ];
    trusted-public-keys = [
      "nix-on-droid.cachix.org-1:56snoMJTXmDRC1Ei24CmKoUqvHJ9XCp+nidK7qkMQrU="
    ];
  };

  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # This value determines the NixOS release from which the default settings for
  # stateful data, like file locations and database versions on your system
  # were taken. It's perfectly fine and recommended to leave this value at the
  # release version of the first install of this system.  Before changing this
  # value read the documentation for this option (e.g. man configuration.nix or
  # on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?

  programs.firefox.enable = true;
}

{ ... }:

{
  imports = [
    ./hardware.nix
    ./keyd.nix
    ./nix-ld.nix
    ./graphics.nix
    ../../modules/users/litfill.nix
    ../../modules/systems/core/default.nix
    ../../modules/systems/networking/default.nix
    ../../modules/systems/audio/default.nix
    ../../modules/systems/printing/default.nix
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

  nix.settings.trusted-users = [
    "litfill"
  ];

  # This value determines the NixOS release from which the default settings for
  # stateful data, like file locations and database versions on your system
  # were taken. It's perfectly fine and recommended to leave this value at the
  # release version of the first install of this system.  Before changing this
  # value read the documentation for this option (e.g. man configuration.nix or
  # on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?

  programs.firefox.enable = true;
}

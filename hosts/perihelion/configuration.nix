{
  pkgs,
  ...
}:
{
  imports = [
    # Hardware configuration
    ../../hardware-configuration.nix
  ];

  # System
  system.stateVersion = "26.05";
  networking.hostName = "perihelion";
  time.timeZone = "Asia/Jakarta";
  i18n.defaultLocale = "en_US.UTF-8";

  # Allow unfree packages (e.g., transparent.nvim)
  nixpkgs.config.allowUnfree = true;

  # Boot
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Kernel
  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.kernelParams = [ "amdgpu.dcdebugmask=0x10" ];

  # Hardware
  hardware.enableAllFirmware = true;

  # Graphics (AMD)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # Desktop: Plasma 6 (Wayland)
  services.desktopManager.plasma6.enable = true;
  services.xserver.enable = true; # for XWayland
  services.displayManager.sddm.enable = true;

  # Wayland / KDE specific
  xdg.portal = {
    enable = true;
    config.common.default = "*";
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
  };

  # Fonts
  fonts.packages = with pkgs; [
    nerd-fonts.monaspace
    noto-fonts
    noto-fonts-cjk-sans
  ];

  # System packages
  environment.systemPackages = with pkgs; [
    # Core
    git
    curl
    wget
    htop
    btop
    neovim

    # KDE apps
    kdePackages.kate
    kdePackages.kdeconnect-kde
    kdePackages.dolphin
    kdePackages.konsole
    krita

    # Utils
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
    llvmPackages.clang-tools
    rustfmt

    # Containers
    podman
    buildah

    # Misc
    nh
    nom
    fastfetch
  ];

  # Services
  services.openssh.enable = true;
  services.flatpak.enable = true;

  # Bluetooth
  hardware.bluetooth.enable = true;

  # Audio - PipeWire (disable pulseaudio)
  security.rtkit.enable = true;

  # Printing
  services.printing.enable = true;

  # Virtualization
  virtualisation.libvirtd.enable = true;

  # Keyd (inline config) - new format
  services.keyd = {
    enable = true;
    keyboards.default = {
      ids = [ "*" ];
      settings = {
        main = {
          # CapsLock acts as Escape when tapped, Control when held
          capslock = "overload(control, esc)";

          # Right Alt as Compose key
          rightalt = "compose";

          # Macros
          # <prog>enter in nvim
          # This sends Escape then : when CapsLock+Enter pressed in nvim
          # (handled by keyd's application-specific config)
        };
      };
    };
  };

  # User
  users.users.litfill = {
    isNormalUser = true;
    description = "LitFill";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
  };

  # Nix settings
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
  nix.settings.auto-optimise-store = true;
  nix.settings.max-jobs = 8;

  # Cleanup
  system.autoUpgrade.enable = false;
}

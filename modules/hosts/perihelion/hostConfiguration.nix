{
  pkgs,
  lib,
  options,
  config,
  ...
}:

{
  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/99316f0f-2e40-4da8-926f-8b491214aef9";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-uuid/776A-A9FA";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  hardware.enableRedistributableFirmware = true;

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

  # Keyd config
  services.keyd = {
    enable = true;
    keyboards = {
      default = {
        ids = [ "*" ];
        settings = {
          main = {
            # lettermod(<layer>, <key>, <idle timeout>, <hold timeout>)
            a = "lettermod(alt, a, 150, 200)";
            s = "lettermod(meta, s, 150, 200)";
            d = "lettermod(shift, d, 150, 200)";
            f = "lettermod(control, f, 150, 200)";

            j = "lettermod(control, j, 150, 200)";
            k = "lettermod(shift, k, 150, 200)";
            l = "lettermod(meta, l, 150, 200)";
            semicolon = "lettermod(alt, ;, 150, 200)";

            # Aktivasi Layer Prog
            # Menahan Caps Lock akan mengaktifkan layer [prog]
            capslock = "layer(prog)";
          };

          prog = {

            # Navigasi ala Vim
            h = "left";
            j = "down";
            k = "up";
            l = "right";

            # Simbol-simbol utama Prog
            n = "macro(->)";
            p = "macro(<-)";
            c = "macro(::)";
            g = "macro(=>)";
            ";" = "macro(:=)";
            t = "macro(|>)";
            f = "macro(<|)";

            # Simbol umum lainnya
            space = "_";
            d = "$";
            b = "\\";
            e = "=";
            v = "|";
            a = "&";
            q = "+";
            w = "*";

            # Pasangan kurung
            u = "(";
            i = ")";

            # Easy control
            "," = "backspace";
            "." = "delete";

            # Open current dir in neovim
            enter = "macro(n v i m space . enter)";
          };
        };
      };
    };
  };

  # Install firefox.
  programs.firefox.enable = true;
  programs.kdeconnect.enable = true;

  # nix-ld
  programs.nix-ld = {
    enable = true;
    libraries =
      options.programs.nix-ld.libraries.default
      ++ (with pkgs; [
        fontconfig
        freetype
        glib
        libGL
        libX11
        libXcursor
        libXi
        libXrandr
        libglvnd
        libsecret
        libtinfo
        libxcb
        libxkbcommon
        stdenv.cc.cc.lib
        vulkan-loader
        wayland

        webkitgtk_4_1

        # Helium (Chromium-based) needs these
        nss
        nspr
        atk
        at-spi2-atk
        at-spi2-core
        dbus
        cups
        expat
        cairo
        pango
        alsa-lib
        libgbm
        libXext
        libXcomposite
        libXdamage
        libXfixes
      ]);
  };
}

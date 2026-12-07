{ config, pkgs, lib, ... }:
{
  # Desktop-specific session path additions
  home.sessionPath = [
    "/home/litfill/.local/share/pnpm"
  ];

  # GUI-specific programs
  programs.kdeconnect.enable = true;

  # Plasma integration (if using Plasma)
  plasma6 = {
    # Enable plasma session for login manager
    # Used by display manager
  };

  # Desktop-specific packages
  home.packages = with pkgs; [
    # GUI applications
    # kdePackages.kate
    # kdePackages.kdeconnect-kde

    # Wayland clipboard
    wl-clipboard
  ];
}
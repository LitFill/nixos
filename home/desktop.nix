{ config, pkgs, lib, ... }:
{
  # Desktop-specific session path additions
  home.sessionPath = [
    "${config.home.homeDirectory}/.local/share/pnpm"
  ];

  # GUI-specific programs
  programs.kdeconnect.enable = true;

  # Plasma integration (if using Plasma)
  plasma6 = {
    # Enable plasma session for login manager
    # Used by display manager
  };

  # Enable transparent.nvim on desktop (unfree license)
  programs.nixvim.plugins.transparent.enable = true;

  # Desktop-specific packages
  home.packages = with pkgs; [
    # GUI applications
    # kdePackages.kate
    # kdePackages.kdeconnect-kde

    # Wayland clipboard
    wl-clipboard
  ];

  # Desktop-specific session variables
  home.sessionVariables = {
    PNPM_HOME = "${config.home.homeDirectory}/.local/share/pnpm";
  };
}
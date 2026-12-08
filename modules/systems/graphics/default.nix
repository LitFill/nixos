{ pkgs, ... }:

{
  # Graphics & Hardware Acceleration
  hardware.graphics = {
    enable = true;
  };

  # Enable the KDE Plasma Desktop Environment.
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # KDE portal implementation: ScreenCast/Screenshot for Wayland (screen capture,
  # and the display/window enumeration that depends on it).
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "id";
    variant = "";
  };
}

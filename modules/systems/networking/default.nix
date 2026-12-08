{ ... }:

{
  networking.hostName = "perihelion"; # Define your hostname.

  # Enable networking
  networking.networkmanager.enable = true;

  # Firewall: allow KDE Connect (1714-1764 TCP/UDP)
  networking.firewall = {
    enable = true;
    trustedInterfaces = [ "tailscale0" ];
    allowedTCPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
    allowedUDPPortRanges = [
      {
        from = 1714;
        to = 1764;
      }
    ];
  };

  # Tailscale VPN
  services.tailscale = {
    enable = true;
    extraUpFlags = [ "--ssh" ];
  };
}

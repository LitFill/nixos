{ ... }:

{
  # Enable networking
  networking.networkmanager.enable = true;

  networking.firewall = {
    enable = true;
    trustedInterfaces = [ "tailscale0" ];
  };

  # KDE Connect (opens 1714-1764 TCP/UDP itself)
  programs.kdeconnect.enable = true;

  # Tailscale VPN
  services.tailscale = {
    enable = true;
    extraUpFlags = [ "--ssh" ];
  };
}

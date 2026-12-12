{ ... }:

{
  # Audio: PipeWire (JACK apps: run via the `pw-jack` wrapper instead of
  # global jack.enable, deprecated in 26.11).
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # Networking + firewall (trusts the Tailscale interface).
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

  # Printing (CUPS)
  services.printing.enable = true;
}

{
  config,
  pkgs,
  lib,
  nixvim,
  nixpkgs,
  koki,
  ...
}:
{
  # nix-on-droid state version (matches nix-on-droid release, not nixpkgs)
  system.stateVersion = "24.05";

  # Hostname
  # nix-on-droid has no networking.hostName option (only hosts/extraHosts/hostFiles);
  # the kernel nodename is the Android device's. HOSTNAME covers prompts/$HOSTNAME.
  environment.sessionVariables.HOSTNAME = "wismaitix";

  # Timezone (duplicate from perihelion - two lines, no shared module)
  time.timeZone = "Asia/Jakarta";

  nix.extraOptions = ''
    extra-experimental-features = nix-command flakes pipe-operators
    extra-substituters = https://cache.nixos.org https://nix-on-droid.cachix.org
    trusted-public-keys = cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY= nix-on-droid.cachix.org-1:56snoMJTXmDRC1Ei24CmKoUqvHJ9XCp+nidK7qkMQrU=
    max-jobs = auto
    cores = 0
  '';
  # Use nix-on-droid default user (nix-on-droid)
  # Do NOT override user.uid/user.gid - let nix-on-droid detect from Android
  user = {
    userName = "nix-on-droid";
    # bare pkgs.nushell puts the store dir in /etc/passwd; sshd refuses
    # users whose shell isn't executable
    shell = "${pkgs.nushell}/bin/nu";
  };

  # Home-manager configuration (shared)
  # nix-on-droid uses home-manager.config (submodule), not home-manager.users.<name>
  home-manager = {
    backupFileExtension = "hm-bak";
    extraSpecialArgs = { inherit nixvim nixpkgs; };
    useGlobalPkgs = true;
    useUserPackages = true;

    config =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      {
        # Home Manager state version matches nix-on-droid
        home.stateVersion = lib.mkForce "24.05";
        programs.password-store.settings.PASSWORD_STORE_DIR = "${config.xdg.dataHome}/password-store";

        home.packages = [ pkgs.tailscale ];

        # ~/.nix-defexpr/channels is a symlink to this dir; nix warns if it's missing
        home.activation.makeDefexprChannels = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          mkdir -p "$HOME/.local/state/nix/profiles/channels"
        '';

        # sshd sessions only get /usr/bin:/bin; put HM profile bin on PATH
        # (fixes zoxide/fastfetch/git "not found" over ssh)
        home.sessionPath = [ "${config.home.homeDirectory}/.nix-profile/bin" ];

        # xterm-kitty terminfo (ssh client falls back to xterm-256color without it)
        home.file.".terminfo/x/xterm-kitty".source =
          "${pkgs.kitty}/share/terminfo/x/xterm-kitty";

        # nix-on-droid has no systemd/TUN: tailscale runs in userspace mode,
        # sshd runs manually. Both via ~/.local/bin/start-{tailscale,sshd}.
        xdg.configFile."wismaitix/sshd_config".text = ''
          Port 8022
          ListenAddress 127.0.0.1
          HostKey ${config.home.homeDirectory}/.config/wismaitix/ssh_host_ed25519_key
          HostKey ${config.home.homeDirectory}/.config/wismaitix/ssh_host_rsa_key
          AuthorizedKeysFile ${config.home.homeDirectory}/.config/wismaitix/authorized_keys
          PidFile ${config.home.homeDirectory}/.local/state/wismaitix/sshd.pid
          PasswordAuthentication no
          PubkeyAuthentication yes
          AuthenticationMethods publickey
          PermitRootLogin no
          UsePAM no
          StrictModes no
        '';

        home.file.".local/bin/start-sshd" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -eu
            dir="$HOME/.config/wismaitix"
            mkdir -p "$dir" "$HOME/.local/state/wismaitix"
            [ -f "$dir/ssh_host_ed25519_key" ] || ssh-keygen -t ed25519 -f "$dir/ssh_host_ed25519_key" -N "" -q
            [ -f "$dir/ssh_host_rsa_key" ] || ssh-keygen -t rsa -b 4096 -f "$dir/ssh_host_rsa_key" -N "" -q
            echo "sshd on 8022, keys in $dir (add your pubkey to authorized_keys)"
            exec ${pkgs.openssh}/bin/sshd -f "$dir/sshd_config" -D -e
          '';
        };

        home.file.".local/bin/start-tailscale" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -eu
            state="$HOME/.local/state/tailscale"
            mkdir -p "$state"
            sock="$state/tailscaled.sock"
            if ! tailscale --socket="$sock" status >/dev/null 2>&1; then
              nohup tailscaled --tun=userspace-networking \
                --state="$state/tailscaled.state" --socket="$sock" \
                --socks5-server=127.0.0.1:1055 \
                >"$state/tailscaled.log" 2>&1 &
              sleep 2
            fi
            exec tailscale --socket="$sock" up --hostname=wismaitix --accept-dns=false "$@"
          '';
        };

        # One-command recovery: wakelock + supervised tailscale/sshd restart loops.
        home.file.".local/bin/start-remote" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -u
            command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock || true
            (while true; do
               "$HOME/.local/bin/start-tailscale" || true
               sleep 30
             done) &
            while true; do
              "$HOME/.local/bin/start-sshd" || true
              echo "sshd exited, restarting in 5s" >&2
              sleep 5
            done
          '';
        };

        home.file.".local/bin/gc-phone" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -eu
            nix-collect-garbage -d
            df -h "$HOME" | tail -1
          '';
        };

        imports = [
          # shared home config
          ../../home/common.nix
        ];
      };
  };

  # SSH (run manually or via script, no systemd service)
  # SSH/tailscale: see HM config above (start-sshd / start-tailscale scripts)
  # Shell
}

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


  nix.extraOptions = ''
    extra-experimental-features = nix-command flakes pipe-operators
    extra-substituters = https://cache.nixos.org https://nix-on-droid.cachix.org
    extra-trusted-public-keys = cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY= nix-on-droid.cachix.org-1:56snoMJTXmDRC1Ei24CmKoUqvHJ9XCp+nidK7qkMQrU=
    max-jobs = 1
    cores = 4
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

        home.packages = [ pkgs.tailscale pkgs.util-linux ];

        # ~/.nix-defexpr/channels is a symlink to this dir; nix warns if it's missing
        home.activation.makeDefexprChannels = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          mkdir -p "$HOME/.local/state/nix/profiles/channels"
        '';

        # sshd sessions only get /usr/bin:/bin; put HM profile bin on PATH
        # (fixes zoxide/fastfetch/git "not found" over ssh)
        home.sessionPath = [ "${config.home.homeDirectory}/.nix-profile/bin" ];

        # xterm-kitty terminfo (ssh client falls back to xterm-256color without it)
        home.file.".terminfo/x/xterm-kitty".source =
          "${pkgs.kitty.terminfo}/share/terminfo/x/xterm-kitty";

        # nix-on-droid has no systemd/TUN: tailscale runs in userspace mode,
        # sshd runs manually. Both via ~/.local/bin/start-{tailscale,sshd}.
        xdg.configFile."wismaitix/sshd_config".text = ''
          Port 8022
          ListenAddress 127.0.0.1
          HostKey ${config.home.homeDirectory}/.config/wismaitix/ssh_host_ed25519_key
          AuthorizedKeysFile ${config.home.homeDirectory}/.config/wismaitix/authorized_keys
          PidFile ${config.home.homeDirectory}/.local/state/wismaitix/sshd.pid
          PasswordAuthentication no
          PubkeyAuthentication yes
          AuthenticationMethods publickey
          AllowUsers nix-on-droid
          MaxAuthTries 3
          PermitRootLogin no
          UsePAM no
          StrictModes yes
        '';

        home.file.".local/bin/start-sshd" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -eu
            dir="$HOME/.config/wismaitix"
            mkdir -p "$dir" "$HOME/.local/state/wismaitix"
            [ -f "$dir/ssh_host_ed25519_key" ] || ${pkgs.openssh}/bin/ssh-keygen -t ed25519 -f "$dir/ssh_host_ed25519_key" -N "" -q
            echo "sshd on 8022, keys in $dir (add your pubkey to authorized_keys)"
            exec ${pkgs.openssh}/bin/sshd -f "$dir/sshd_config" -D -e
          '';
        };

        # Thin client only: never starts a daemon (start-remote supervises tailscaled;
        # running both would fight over the same socket).
        home.file.".local/bin/start-tailscale" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -eu
            sock="$HOME/.local/state/tailscale/tailscaled.sock"
            exec ${pkgs.tailscale}/bin/tailscale --socket="$sock" up --hostname=wismaitix --accept-dns=false "$@"
          '';
        };

        # One-command recovery: wakelock + supervised tailscale/sshd restart loops.
        home.file.".local/bin/start-remote" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -u
            # always run as own process-group leader so trap 'kill 0' can't hit the caller
            [ "$(${pkgs.procps}/bin/ps -o pgid= -p $$ | ${pkgs.coreutils}/bin/tr -d ' ')" = "$$" ] || exec ${pkgs.util-linux}/bin/setsid "$0" "$@"
            # kill whole process group on exit: no orphan tailscaled/sshd.
            # trap cleared first: kill 0 would otherwise re-trigger TERM recursively.
            trap 'trap - EXIT INT TERM; kill 0; exit 143' EXIT INT TERM
            if command -v termux-wake-lock >/dev/null 2>&1; then
              termux-wake-lock || true
            else
              echo "termux-wake-lock not found; wakelock NOT held" >&2
            fi
            state="$HOME/.local/state/tailscale"
            mkdir -p "$state"
            sock="$state/tailscaled.sock"
            # supervise tailscaled itself (foreground loop, one instance)
            (while true; do
               ${pkgs.tailscale}/bin/tailscaled --tun=userspace-networking \
                 --state="$state/tailscaled.state" --socket="$sock" \
                 --socks5-server=127.0.0.1:1055 >>"$state/tailscaled.log" 2>&1
               sleep 5
             done) &
            # bring the backend up once it's responding, then only re-up if not Running.
            # NOTE: BackendState match is on exact JSON spacing; if tailscale's
            # status --json format changes, this silently stops matching.
            (sleep 2
             while true; do
               case "$(${pkgs.tailscale}/bin/tailscale --socket="$sock" status --json 2>/dev/null)" in
                 *'"BackendState": "Running"'*) ;;
                 *) ${pkgs.tailscale}/bin/tailscale --socket="$sock" up --timeout 30s \
                      --hostname=wismaitix --accept-dns=false || true ;;
               esac
               sleep 30
             done) &
            while true; do
              # poll instead of wait/foreground: dash defers TERM traps during both;
              # short sleeps bound trap latency to ~1s so teardown actually fires
              "$HOME/.local/bin/start-sshd" &
              child=$!
              while kill -0 $child 2>/dev/null; do sleep 1; done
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
            # keep 7d of generations for rollback; -d would delete all of them
            ${pkgs.nix}/bin/nix-collect-garbage --delete-older-than 7d
            : > "$HOME/.local/state/tailscale/tailscaled.log" 2>/dev/null || true
            ${pkgs.coreutils}/bin/df -h "$HOME" | ${pkgs.coreutils}/bin/tail -1
          '';
        };

        # POSIX switch script: nushell ';' doesn't stop on failure, this does (set -eu).
        home.file.".local/bin/switch-phone" = {
          executable = true;
          text = ''
            #!/bin/sh
            set -eu
            repo="$HOME/.config/nixos" # one-line change if the repo moves
            cd "$repo"
            ${pkgs.git}/bin/git pull --ff-only
            "$HOME/.nix-profile/bin/nix-on-droid" switch -F .#wismaitix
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

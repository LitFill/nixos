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

  # Timezone (duplicate from perihelion - two lines, no shared module)
  time.timeZone = "Asia/Jakarta";

  nix.extraOptions = ''
    extra-experimental-features = nix-command flakes pipe-operators
  '';
  # Use nix-on-droid default user (nix-on-droid)
  # Do NOT override user.uid/user.gid - let nix-on-droid detect from Android
  user = {
    userName = "nix-on-droid";
    shell = pkgs.nushell;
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

        imports = [
          # shared home config
          ../../home/common.nix
        ];
      };
  };

  # SSH (run manually or via script, no systemd service)
  # programs.openssh.enable = true;  # not available in nix-on-droid

  # Shell
}

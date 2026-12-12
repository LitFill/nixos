{ config, ... }:

{
  imports = [
    ./shell/bash.nix
    ./shell/fish.nix
    ./shell/nushell.nix
    ./shell/starship.nix
    ./shell/aliases.nix
  ];

  # Prompt + fuzzy finder + directory jumper wiring, per shell.
  home.shell.enableBashIntegration = true;
  home.shell.enableFishIntegration = true;
  home.shell.enableNushellIntegration = true;

  # Single source for shell environment; exported to bash, fish and nushell
  # (nushell via loadSessionVariables, the 26.11 default).
  home.sessionVariables = {
    EDITOR = "nvim";
    RUST_BACKTRACE = "1";
    LEDGER_FILE = "${config.home.homeDirectory}/finance/2026.journal";
    PNPM_HOME = "${config.home.homeDirectory}/.local/share/pnpm";
  };

  programs.carapace = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    enableNushellIntegration = true;
  };

  programs.fzf = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    # fzf 0.75's nushell completion uses `str lowercase` (nu >= 0.114);
    # nixpkgs nushell is 0.112.2, so sourcing it fails at startup.
    # Re-enable when nushell >= 0.114 lands in nixpkgs.
    enableNushellIntegration = false;
    defaultCommand = "fd --type f --hidden --follow --exclude .git";
    fileWidget.command = "fd --type f --hidden --follow --exclude .git";
    changeDirWidget.command = "fd --type d --hidden --follow --exclude .git";
  };

  programs.zoxide = {
    enable = true;
    enableBashIntegration = true;
    enableFishIntegration = true;
    enableNushellIntegration = true;
  };
}

{ config, ... }:
{
  programs.fish = {
    enable = true;

    interactiveShellInit = ''
      # Environment (mirrors programs.bash.sessionVariables)
      set -gx EDITOR nvim
      set -gx RUST_BACKTRACE 1
      set -gx LEDGER_FILE "${config.home.homeDirectory}/finance/2026.journal"
    '';
  };
}
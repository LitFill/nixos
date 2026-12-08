{ ... }:
{
  programs.fish = {
    enable = true;

    interactiveShellInit = ''
      # Environment (mirrors programs.bash.sessionVariables)
      set -gx EDITOR nvim
      set -gx RUST_BACKTRACE 1
      set -gx LEDGER_FILE /home/litfill/finance/2026.journal
      set -gx PNPM_HOME /home/litfill/.local/share/pnpm

      fastfetch #--iterm /home/litfill/Gambar/ojou-red-flowers-katana.jpg --logo-width 36
    '';
  };
}

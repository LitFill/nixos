{
  config,
  lib,
  ...
}:
{
  programs.nushell = {
    enable = true;
    # Keep pre-26.11 behavior explicitly (new default is true); revisit deliberately.
    loadSessionVariables = false;
    environmentVariables = {
      EDITOR = "nvim";
      RUST_BACKTRACE = "1";
      LEDGER_FILE = "/home/litfill/finance/2026.journal";
      PNPM_HOME = "/home/litfill/.local/share/pnpm";
    };
    extraConfig =
      let
        padding = "\n        ";
        intercalate = lib.concatStringsSep;

        pathStr = map (p: ''"${p}"'') config.home.sessionPath;
        customPaths = intercalate padding pathStr;
      in
      /* nu */ ''
        $env.PATH = ($env.PATH | split row (char esep) | prepend [
                ${customPaths}
            ] | uniq)

        use std/clip
        use std null_device

        source ~/.config/nushell/functions.nu

        fastfetch #--iterm /home/litfill/Gambar/ojou-red-flowers-katana.jpg --logo-width 36
      '';
    shellAliases = {
      # nushell calls external commands with `^`
      passgen = "^pass generate";
      passotp = "^pass otp";
      passls = "^pass ls";
      passshow = "^pass show";
      passedit = "^pass edit";
      passinsert = "^pass insert";
      passgrep = "^pass grep";
    };
    settings = {
      table = {
        mode = "light";
      };
      history = {
        file_format = "sqlite";
        isolation = false;
        max_size = 10000000;
        sync_on_enter = true;
      };
      show_banner = false;
      recursion_limit = 100;
      edit_mode = "vi";
      cursor_shape = {
        emacs = "line";
        vi_insert = "line";
        vi_normal = "block";
      };
      completions = {
        algorithm = "substring";
        sort = "smart";
        case_sensitive = false;
        quick = true;
        partial = true;
      };
    };
  };
}

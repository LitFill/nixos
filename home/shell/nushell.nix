{
  config,
  lib,
  ...
}:
{
  programs.nushell = {
    enable = true;
    # Load home.sessionVariables (shell.nix) — the 26.11 default, now explicit.
    loadSessionVariables = true;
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

        do -i { fastfetch } # no-op over ssh (fastfetch not on sshd PATH)

        # Native prompt (no starship): path, git, slow-cmd duration, λ status;
        # right prompt: nix-shell/ssh markers + clock. Exit code and duration
        # are captured before any ^git calls, which would overwrite them;
        # `| complete` keeps git stderr off the terminal.
        $env.PROMPT_COMMAND = {||
            let code = ($env.LAST_EXIT_CODE? | default 0)
            let dur_ms = ($env.CMD_DURATION_MS? | default "0" | into int)
            let home = ($env.HOME? | default "")
            let pwd = ($env.PWD? | default "")
            let in_home = ($home | is-not-empty) and ($pwd | str starts-with $home)
            let base = if $in_home { $pwd | str replace $home "~" } else { $pwd }
            let segs = ($base | split row "/" | where $it != "" and $it != "~")
            let shown = if ($segs | length) > 3 {
                [$segs.0, "…"] | append ($segs | skip (($segs | length) - 2))
            } else {
                $segs
            }
            let path_str = if $in_home {
                if ($shown | is-empty) { "~" } else { "~/" + ($shown | str join "/") }
            } else if ($shown | is-empty) {
                "/"
            } else {
                "/" + ($shown | str join "/")
            }
            let br = (^git rev-parse --abbrev-ref HEAD | complete)
            let branch_raw = if $br.exit_code == 0 { $br.stdout | str trim } else { "" }
            let branch = if $branch_raw == "HEAD" {
                let sh = (^git rev-parse --short HEAD | complete)
                if $sh.exit_code == 0 { $sh.stdout | str trim } else { $branch_raw }
            } else {
                $branch_raw
            }
            let git_str = if ($branch | is-empty) {
                ""
            } else {
                let st = (^git status --porcelain | complete)
                let dirty = $st.exit_code == 0 and ($st.stdout | str trim | is-not-empty)
                let ab_r = (^git rev-list --left-right --count "@{upstream}...HEAD" | complete)
                let ab = if $ab_r.exit_code == 0 { $ab_r.stdout | str trim } else { "" }
                let counts = if ($ab | is-empty) { [0 0] } else { $ab | split row (char tab) | each {|n| $n | str trim | into int} }
                mut s = $branch
                if $dirty { $s = $"($s)*" }
                if $counts.0 > 0 { $s = $"($s) ↓($counts.0)" }
                if $counts.1 > 0 { $s = $"($s) ↑($counts.1)" }
                let color = if $dirty { ansi yellow } else { ansi green }
                $"($color)($s)(ansi reset)"
            }
            let dur_str = if $dur_ms >= 2000 {
                let secs = ($dur_ms / 1000 | math round -p 1)
                $"(ansi dark_gray)(($secs))s (ansi reset)"
            } else {
                ""
            }
            let sym = if $code == 0 {
                $"(ansi {fg: green, attr: b})λ"
            } else {
                $"(ansi {fg: red, attr: b})✗($code) λ"
            }
            mut out = (char nl)
            $out = $out + $"(ansi {fg: blue, attr: b})($path_str)(ansi reset) "
            if ($git_str | is-not-empty) { $out = $out + $"($git_str) " }
            $out = $out + $dur_str + $"($sym)(ansi reset) "
            $out
        }

        $env.PROMPT_COMMAND_RIGHT = {||
            mut out = ""
            if ($env.IN_NIX_SHELL? | default "") != "" {
                $out = $out + $"(ansi cyan)❄ nix(ansi reset) "
            }
            if (($env.SSH_TTY? | default "") != "") or (($env.SSH_CONNECTION? | default "") != "") {
                let hn = (try { ^hostname | complete } catch { { exit_code: 1, stdout: "" } })
                let host = if $hn.exit_code == 0 { $hn.stdout | str trim } else { "" }
                $out = $out + $"(ansi yellow)ssh($host)(ansi reset) "
            }
            $out + $"(ansi dark_gray)(date now | format date '%H:%M')(ansi reset)"
        }

        $env.PROMPT_INDICATOR = ""
        $env.PROMPT_INDICATOR_VI_INSERT = ""
        $env.PROMPT_INDICATOR_VI_NORMAL = ""
        $env.PROMPT_MULTILINE_INDICATOR = "··· "
      '';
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

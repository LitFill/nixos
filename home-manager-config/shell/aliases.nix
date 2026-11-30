# Aliases shared by bash, fish and nushell. Keep nushell-only syntax out of
# the shared set: nushell needs `^pass` for external commands.
{ lib, ... }:
let
  shared = {
    hms = "home-manager switch";

    g = "git";
    v = "nvim";
    la = "ls -a";
    ls = "ls --color=auto";

    # File management
    cat = "bat --paging=never --style=header,grid";
    grep = "rg --pretty";
    find = "fd";
    ll = "eza -la --git --icons=auto";
    lt = "eza --tree --git --icons=auto";

    # System information
    top = "btop";
    df = "ncdu";
    du = "ncdu";

    # Quick access
    yz = "yazi";
    fm = "yazi";
    fz = "fzf";

    # On-demand banner; nushell prints it at startup instead.
    ff = "fastfetch";
  };

  passAliases = {
    passgen = "pass generate";
    passotp = "pass otp";
    passls = "pass ls";
    passshow = "pass show";
    passedit = "pass edit";
    passinsert = "pass insert";
    passgrep = "pass grep";
  };
in
{
  programs.bash.shellAliases = shared // passAliases;
  programs.fish.shellAliases = shared // passAliases;
  programs.nushell.shellAliases = shared // lib.mapAttrs (_: cmd: "^${cmd}") passAliases;
}
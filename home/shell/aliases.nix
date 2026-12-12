# Aliases shared by bash, fish and nushell. Keep nushell-only syntax out of
# the shared set: nushell needs `^pass` for external commands.
{ lib, ... }:
let
  shared = {
    hms = "home-manager switch";

    g = "git";
    v = "nvim";
    la = "ls -a";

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

  # `ls` in nushell is a builtin with no --color flag; it colors output itself.
  bashFishAliases = shared // {
    ls = "ls --color=auto";
  };
in
{

  programs.bash.shellAliases = bashFishAliases // passAliases;
  programs.fish.shellAliases = bashFishAliases // passAliases;
  programs.nushell.shellAliases = shared // lib.mapAttrs (_: cmd: "^${cmd}") passAliases;
}

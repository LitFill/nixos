{ pkgs, ... }:

{
  # Portable user packages, shared by every host (NixOS + nix-on-droid).
  # Host-bound packages (tailscale, fonts, windowing tools) stay in the
  # system layer. fzf/zoxide/carapace are provided by their HM programs
  # in shell.nix; neovim by nixvim.
  home.packages = with pkgs; [
    wl-clipboard

    # CLI
    aria2
    bat
    btop
    curl
    difftastic
    eza
    fastfetch
    fd
    file
    git
    glow
    gnupg
    htop
    ncdu
    ripgrep
    rsync
    sd
    shellcheck
    tealdeer
    tmux
    wget
    yazi

    # Formatters referenced by nixvim conform-nvim (plugins.nix)
    clang-tools
    fourmolu
    nixfmt
    nixpkgs-fmt
    rustfmt
    shfmt
    stylua
    taplo
  ];
}

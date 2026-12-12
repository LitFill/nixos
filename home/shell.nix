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

{ ... }:
{
  programs.fish = {
    enable = true;

    interactiveShellInit = ''
      type -q fastfetch; and fastfetch
    '';
  };
}

{ ... }:
{
  programs.fish = {
    enable = true;

    interactiveShellInit = ''
      fastfetch #--iterm /home/litfill/Gambar/ojou-red-flowers-katana.jpg --logo-width 36
    '';
  };
}

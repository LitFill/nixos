{ pkgs, lib, ... }:

{
  home.packages = lib.lists.singleton pkgs.wl-clipboard;
}

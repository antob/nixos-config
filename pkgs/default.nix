{
  pkgs ? import <nixpkgs> { },
  ...
}:
{
  gnome-shell-extension-expand-shutdown-menu =
    pkgs.callPackage ./gnome-shell-extension-expand-shutdown-menu
      { };
  pinentry-rofi = pkgs.callPackage ./pinentry-rofi { };
  sfns-display-font = pkgs.callPackage ./sfns-display-font { };
  zsh-window-title = pkgs.callPackage ./zsh-window-title { };
  wlr-dpms = pkgs.callPackage ./wlr-dpms { };
  herb-tools = pkgs.callPackage ./herb-tools { };
  m68k-lsp-server = pkgs.callPackage ./m68k-lsp-server { };
  iroh-lan = pkgs.callPackage ./iroh-lan { };
  etherwake = pkgs.callPackage ./etherwake { };
  dmenu-antob = pkgs.callPackage ./dmenu-antob { };
  pi-roam = pkgs.callPackage ./pi-roam { };
}

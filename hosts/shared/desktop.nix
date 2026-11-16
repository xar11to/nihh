# KDE Plasma 6 desktop, login screen, keyboard and desktop services
{ pkgs, ... }:
{
  # X11 stays enabled: SDDM's greeter and the NVIDIA driver selection
  # (services.xserver.videoDrivers) depend on it. Plasma itself runs on Wayland.
  services.xserver.enable = true;

  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  # RU/US toggle on Win+Space
  services.xserver.xkb = {
    layout = "us,ru";
    variant = "";
    options = "grp:win_space_toggle";
  };

  # TTY keymap. Note: the TTY has no layout toggle, so passwords typed
  # there use the RU layout. Switch to "us" if that ever becomes a problem.
  console.keyMap = "ru";

  services.flatpak.enable = true;
  services.printing.enable = true; # CUPS
  services.colord.enable = true; # color profiles
  hardware.i2c.enable = true; # ddcutil / DDC-CI

  programs.dconf.enable = true;
  programs.firefox.enable = true;
  programs.nix-ld.enable = true;
  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  programs.vim = {
    enable = true;
    defaultEditor = true; # sets EDITOR=vim
  };

  # SDDM login background (breeze theme override)
  environment.systemPackages = [
    (pkgs.writeTextDir "share/sddm/themes/breeze/theme.conf.user" ''
      [General]
      type=image
      background=${../../extra/loginW.png}
    '')
  ];
}

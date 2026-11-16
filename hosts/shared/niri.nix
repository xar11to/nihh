# niri session (alongside Plasma). User config: modules/niri-config.nix,
# shell: modules/noctalia.nix
{ pkgs, ... }:
{
  programs.niri.enable = true;

  environment.systemPackages = with pkgs; [
    brightnessctl
    fuzzel
    ghostty
    playerctl
    xwayland-satellite
  ];
}

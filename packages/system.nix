{ pkgs, inputs, ... }:
let
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = pkgs.config;
  };
in
{
  environment.systemPackages = with pkgs; [
    vulkan-tools
    vulkan-validation-layers
    mesa-demos

    git
    vim
    wget
    
    cloudflare-warp

    qbittorrent
    mpv
   
    lutris
    umu-launcher
    ayugram-desktop
    vesktop

    wineWow64Packages.stable
    winetricks

    android-tools
    waydroid-helper

    libreoffice-still
    hunspell

    anydesk
    unrar

    unstable.jetbrains-toolbox

    (python3.withPackages (ps: with ps; [
      dbus-python
    ]))

    (pkgs.callPackage ./opera-gx.nix { })

  ];
}

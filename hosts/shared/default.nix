# Config shared by every machine. A new host only needs its own
# hosts/<name>/ folder plus one mkHost line in flake.nix.
{ ... }:
{
  imports = [
    ./bootloader.nix
    ./network.nix
    ./warp.nix
    ./desktop.nix
    ./niri.nix
    ./ai-clients.nix
    ./audio.nix
    ./fonts.nix
    ./gaming.nix
    ./virtualisation.nix
    ./user.nix
    ./kvm.nix
    ../../packages/system.nix
  ];

  # Time zone follows location automatically
  #time.timeZone = "Asia/Tashkent";
  services.automatic-timezoned.enable = true;

  i18n.defaultLocale = "en_US.UTF-8";

  # Allow unfree packages (NVIDIA driver, Steam, corefonts, Opera GX, ...)
  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  zramSwap.enable = true; # no swap partition, so zram instead
}

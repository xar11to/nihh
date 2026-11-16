{ hostname, ... }:
{
  # hostname comes from mkHost in flake.nix
  networking.hostName = hostname;

  networking.networkmanager.enable = true;
}

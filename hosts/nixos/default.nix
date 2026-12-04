# Acer Nitro laptop. Only machine-specific settings live here;
# everything shared across machines is in ../shared.
{ ... }:
{
  imports = [
    ./hardware-configuration.nix # generated, regenerate on a new machine
    ./gpu.nix # NVIDIA PRIME offload + i915, bus IDs are per-machine
    ./battery.nix # battery limit on 80%
    ./bluetooth.nix
  ];

  # Lexar 1 TB game drive: don't drop into emergency mode if it's missing
  fileSystems."/mnt/games".options = [
    "nofail"
    "x-systemd.device-timeout=5s"
  ];

  # The NixOS release this machine was first installed with. Do not change.
  system.stateVersion = "26.05";
}

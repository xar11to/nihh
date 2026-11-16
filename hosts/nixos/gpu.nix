# Intel iGPU + NVIDIA RTX 4050 on the Acer Nitro ANV16-71 (the BIOS has a MUX).
#
# The boot menu offers four GPU modes (see `specialisation` at the bottom):
#
#   NixOS            offload  desktop on Intel, dGPU sleeps when idle and
#                             wakes up for `nvidia-offload <program>`
#   NixOS (igpu)     igpu     Intel only, NVIDIA powered off: best battery
#   NixOS (awake)    awake    offload, but the dGPU never sleeps: no wake-up
#                             lag, no "GPU has fallen off the bus" after sleep
#   NixOS (dgpu)     dgpu     NVIDIA only. Needs the BIOS display mode set to
#                             "discrete GPU only"; the other three need the
#                             BIOS in its hybrid/Optimus mode.
#
# `gpu-mode` prints the mode you booted and the current dGPU power state.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  mode = config.nitro.gpuMode;
  usesNvidia = mode != "igpu";
  hybrid = mode != "dgpu"; # internal panel is wired to the Intel GPU

  # Per-machine: check with `lspci` on new hardware
  intelBusId = "PCI:0:2:0";
  nvidiaBusId = "PCI:1:0:0";
  intelSysfs = "/sys/bus/pci/devices/0000:00:02.0";
  nvidiaSysfs = "/sys/bus/pci/devices/0000:01:00.0";

  # Modes without PRIME offload: keeps `nvidia-offload %command%` launch
  # options (Steam, Lutris) working by simply running the program.
  offloadPassthrough = pkgs.writeShellScriptBin "nvidia-offload" ''
    exec "$@"
  '';

  gpuModeCmd = pkgs.writeShellScriptBin "gpu-mode" ''
    echo "boot mode: ${mode}"
    panel=$(for c in /sys/class/drm/card*-eDP-*; do [ "$(cat "$c/status")" = connected ] && basename "$(readlink -f "$c/device/device")"; done | head -1)
    case "$panel" in
      0000:00:02.0) wired="Intel (BIOS in hybrid mode)" ;;
      0000:01:00.0) wired="NVIDIA (BIOS in discrete mode)" ;;
      *) wired="unknown" ;;
    esac
    echo "panel:     $wired"
    ${lib.optionalString (mode == "dgpu") ''
      [ "$panel" = 0000:00:02.0 ] && echo "WARNING:   dgpu entry needs the BIOS in discrete mode; brightness will not work. Boot NixOS or NixOS (awake) instead."
    ''}${lib.optionalString (mode != "dgpu") ''
      [ "$panel" = 0000:01:00.0 ] && echo "WARNING:   BIOS is in discrete mode; boot the NixOS (dgpu) entry."
    ''}    if [ -e ${nvidiaSysfs} ]; then
      echo "dGPU:      $(cat ${nvidiaSysfs}/power/runtime_status), power control $(cat ${nvidiaSysfs}/power/control)"
    else
      echo "dGPU:      off (removed from the PCI bus)"
    fi
    for b in /sys/class/backlight/*; do
      [ -e "$b" ] && echo "backlight: $(basename "$b") $(cat "$b/brightness")/$(cat "$b/max_brightness")"
    done
  '';
in
{
  options.nitro.gpuMode = lib.mkOption {
    type = lib.types.enum [
      "offload"
      "igpu"
      "awake"
      "dgpu"
    ];
    default = "offload";
    description = "GPU mode of this boot entry; set by the specialisations in gpu.nix.";
  };

  config = lib.mkMerge [
    # ---- every mode -------------------------------------------------------
    {
      boot.initrd.kernelModules = [ "i915" ];
      boot.blacklistedKernelModules = [ "nouveau" ];
      boot.kernelParams = [ "nouveau.modeset=0" ];

      hardware.graphics = {
        enable = true;
        enable32Bit = true; # for 32-bit games
        extraPackages = with pkgs; [
          intel-media-driver
          vpl-gpu-rt
        ];
        extraPackages32 = with pkgs.pkgsi686Linux; [ intel-media-driver ];
      };

      environment.systemPackages = [ gpuModeCmd ];
    }

    # ---- brightness -------------------------------------------------------
    # Hybrid: the panel hangs off Intel, so force the native intel_backlight
    # (without this the firmware's EC backlight is picked and does nothing).
    (lib.mkIf hybrid {
      boot.kernelParams = [ "acpi_backlight=native" ];
      boot.blacklistedKernelModules = [ "nvidia_wmi_ec_backlight" ];
    })
    # dgpu: nothing forced on purpose. The kernel asks the firmware and uses
    # nvidia_wmi_ec_backlight (EC) or the NVIDIA driver's own backlight.

    # ---- NVIDIA driver (offload, awake, dgpu) -------------------------------
    (lib.mkIf usesNvidia {
      # resume-safe VRAM save location
      boot.kernelParams = [ "nvidia.NVreg_TemporaryFilePath=/var/tmp" ];

      # "modesetting" first is needed for offload, otherwise X runs on nvidia
      services.xserver.videoDrivers = lib.optional hybrid "modesetting" ++ [ "nvidia" ];

      hardware.nvidia = {
        open = true; # required choice since driver 560; matches openSha256 below
        modesetting.enable = true;

        # Pinned on purpose for stability (see project notes)
        package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
          version = "595.104.02";
          sha256_64bit = "sha256-5CHCAuTHn1jDx/MWG75xRU67PYiTb4ggWg4yfNBMWco=";
          sha256_aarch64 = "sha256-PafStmwNMufeDp3VtpTGGCoW+53Gor/mieO1m1pI7gI=";
          openSha256 = "sha256-FWk5ra2yjz8VAxAA8GXrSoeBj/XC1BKvsKsBKR09joE=";
          settingsSha256 = "sha256-4Kxro6tvI5aX4nu2RspgyBsW+Jq3/VYjSAS5UGdzTCU=";
          persistencedSha256 = "sha256-JsMLPqJuZwAtHngsQODMsmgO7F2tVkQ2arc7fYa2bwo=";
        };

        powerManagement = {
          enable = true; # save/restore VRAM across suspend
          finegrained = mode == "offload"; # RTD3/D3cold: dGPU sleeps when idle
        };

        prime = lib.mkIf hybrid {
          offload = {
            enable = true;
            enableOffloadCmd = true; # provides the `nvidia-offload` wrapper
          };
          inherit intelBusId nvidiaBusId;
        };
      };
    })

    # ---- awake: offload, dGPU never powers down ----------------------------
    (lib.mkIf (mode == "awake") {
      boot.extraModprobeConfig = ''
        options nvidia NVreg_DynamicPowerManagement=0x00
      '';
    })

    # ---- dgpu: NVIDIA drives the panel (BIOS MUX set to discrete) -----------
    (lib.mkIf (mode == "dgpu") {
      environment.systemPackages = [ offloadPassthrough ];
    })

    # ---- igpu: Intel only, NVIDIA powered off ------------------------------
    (lib.mkIf (mode == "igpu") {
      services.xserver.videoDrivers = [ "modesetting" ];
      boot.blacklistedKernelModules = [
        "nova_core"
        "nvidiafb"
        "nvidia"
        "nvidia_drm"
        "nvidia_modeset"
        "nvidia_uvm"
      ];
      # Drop the card (and its HDMI audio) from the PCI bus so it can power
      # off. Only when the Intel GPU exists: with the BIOS in discrete mode
      # NVIDIA is the only display and must stay.
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", TEST=="${intelSysfs}", ATTR{power/control}="auto", ATTR{remove}="1"
      '';
      environment.systemPackages = [ offloadPassthrough ];
    })

    # ---- boot menu entries --------------------------------------------------
    {
      specialisation = {
        igpu.configuration = {
          nitro.gpuMode = "igpu";
          system.nixos.tags = [ "igpu" ];
        };
        awake.configuration = {
          nitro.gpuMode = "awake";
          system.nixos.tags = [ "awake" ];
        };
        dgpu.configuration = {
          nitro.gpuMode = "dgpu";
          system.nixos.tags = [ "dgpu" ];
        };
      };
    }
  ];
}

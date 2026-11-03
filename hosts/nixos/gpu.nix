{ config, pkgs, ... }:
{  
  boot.initrd.kernelModules = [ "i915" ];  
  boot.blacklistedKernelModules = [ "nouveau" "nvidia_wmi_ec_backlight" ];  
  boot.kernelParams = [  
    "nouveau.modeset=0"  
    "acpi_backlight=native"  
    "nvidia.NVreg_TemporaryFilePath=/var/tmp"  # resume-safe VRAM save location  
  ];  
  
  # Required: NVIDIA userspace is unfree even with open kernel modules  
  nixpkgs.config.allowUnfree = true;  
  
  # "modesetting" needed for offload — otherwise X runs permanently on nvidia  
  services.xserver.videoDrivers = [ "modesetting" "nvidia" ];  
  
  # OpenGL/Vulkan for offload rendering  
  hardware.graphics = {  
    enable = true;  
    enable32Bit = true; # for 32-bit games  
    extraPackages = with pkgs; [ intel-media-driver vpl-gpu-rt ];
    extraPackages32 = with pkgs.pkgsi686Linux; [ intel-media-driver ];
  };  
  
  hardware.nvidia = {  
    open = true; # required choice since driver 560; matches openSha256 below  
    modesetting.enable = true;  
  
    package = config.boot.kernelPackages.nvidiaPackages.mkDriver {  
      version = "595.104.02";  
      sha256_64bit = "sha256-5CHCAuTHn1jDx/MWG75xRU67PYiTb4ggWg4yfNBMWco=";  
      sha256_aarch64 = "sha256-PafStmwNMufeDp3VtpTGGCoW+53Gor/mieO1m1pI7gI=";  
      openSha256 = "sha256-FWk5ra2yjz8VAxAA8GXrSoeBj/XC1BKvsKsBKR09joE=";  
      settingsSha256 = "sha256-4Kxro6tvI5aX4nu2RspgyBsW+Jq3/VYjSAS5UGdzTCU=";  
      persistencedSha256 = "sha256-JsMLPqJuZwAtHngsQODMsmgO7F2tVkQ2arc7fYa2bwo=";  
    };  
  
    powerManagement = {  
      enable = true;  
      finegrained = true; # RTD3/D3cold — lets the dGPU sleep when idle
    };  
  
    prime = {  
      offload = {  
        enable = true;  
        enableOffloadCmd = true; # provides `nvidia-offload` wrapper  
      };  
  
      intelBusId = "PCI:0:2:0";  
      nvidiaBusId = "PCI:1:0:0";  
    };  
  };  
}

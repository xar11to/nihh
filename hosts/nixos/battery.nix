{ config, ... }:
{
    boot.extraModulePackages = [ config.boot.kernelPackages.acer-wmi-battery ];
    boot.kernelModules = [ "acer-wmi-battery" ];
    boot.extraModprobeConfig = ''
        options acer-wmi-battery enable_health_mode=1
    '';
}

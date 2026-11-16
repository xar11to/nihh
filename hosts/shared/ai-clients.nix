{ pkgs, inputs, ... }:
{
  environment.systemPackages = with inputs.ai-clients.packages.${pkgs.stdenv.hostPlatform.system}; [
    claude-desktop
  ];
}

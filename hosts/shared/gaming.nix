# Steam. Game launchers and Wine are in packages/system.nix (Gaming section).
{ pkgs, ... }:
{
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    protontricks.enable = true; # for dotnet48 etc. if you ever need it
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };
}

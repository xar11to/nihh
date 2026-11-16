# The user account and its home-manager wiring. `username` comes from
# mkHost in flake.nix, so nothing here is tied to one machine.
{
  pkgs,
  inputs,
  username,
  ...
}:
{
  imports = [ inputs.home-manager.nixosModules.home-manager ];

  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = [
      "networkmanager"
      "wheel"
      "i2c"
    ];
    packages = with pkgs; [
      kdePackages.kate
      thunderbird
    ];
  };

  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    # Move pre-existing files (e.g. old fontconfig/kdeglobals) aside as
    # *.backup instead of aborting activation on a collision.
    backupFileExtension = "backup";

    sharedModules = [ inputs.plasma-manager.homeModules.plasma-manager ];

    extraSpecialArgs = { inherit inputs username; };
    users.${username} = import ../../home-manager;
  };
}

# Home-manager entry for the user. `username` comes from mkHost via
# extraSpecialArgs, and every module in ../modules is imported automatically.
{ username, ... }:
{
  imports = import ../lib/folder.nix ../modules;

  home.username = username;
  home.homeDirectory = "/home/${username}";

  # The home-manager release this config was first set up on. Do not change.
  home.stateVersion = "26.05";
}

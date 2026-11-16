{ config, ... }:
{
  # Live symlink into the repo so config.kdl edits apply without a rebuild.
  # Path assumes the repo lives at /etc/nixos/nihh.
  xdg.configFile."niri/config.kdl".source =
    config.lib.file.mkOutOfStoreSymlink "/etc/nixos/nihh/extra/config.kdl";
}

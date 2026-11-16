# Returns every importable module in `dir`: `*.nix` files, plus
# subfolders that contain a default.nix. Anything else (a niri
# config.kdl, a README, images) is ignored instead of breaking the build.
#
# Usage: imports = import ../lib/folder.nix ../modules;
dir:
let
  entries = builtins.readDir dir;
  isModule =
    name: type:
    (type == "regular" && builtins.match ".*\\.nix" name != null)
    || (type == "directory" && builtins.pathExists (dir + "/${name}/default.nix"));
in
map (name: dir + "/${name}") (
  builtins.filter (name: isModule name entries.${name}) (builtins.attrNames entries)
)

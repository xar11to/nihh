{ pkgs, ... }:
let
  # Custom KDE splash screens kept inside the flake (see ../splash/README.md).
  themes = [
    "org.xar.sakura"
    "org.xar.overdrive"
  ];

  # Installed as a package, not with xdg.dataFile: home-manager links every
  # file separately into /nix/store, and KPackage refuses files whose real path
  # is outside the theme folder, so Plasma silently fell back to Breeze.
  # In a package each theme folder is one unit, like Breeze itself.
  splashThemes = pkgs.runCommand "xar-splash-themes" { } ''
    mkdir -p $out/share/plasma/look-and-feel
    ${builtins.concatStringsSep "\n" (
      map (id: "cp -r ${../splash + "/${id}"} $out/share/plasma/look-and-feel/${id}") themes
    )}
  '';
in
{
  home.packages = [ splashThemes ];

  programs.plasma.workspace.splashScreen = {
    # Pick the active one: "org.xar.sakura" or "org.xar.overdrive"
    # ("Breeze" for stock, "None" to turn the splash off).
    theme = "org.xar.sakura";
    # Name the engine explicitly: left unset, plasma-manager lets Plasma guess
    # and its docs warn that can fail, leaving no splash at all.
    engine = "KSplashQML";
  };
}

{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    liberation_ttf
    carlito
    caladea

    # Windows-metric fonts many Wine/Proton games and launchers expect
    # (Arial, Times New Roman, Tahoma, Segoe UI, Calibri, ...). Unfree.
    corefonts
    vista-fonts

    # Broad Unicode fallback so CJK, symbols and emoji don't show as tofu
    dejavu_fonts
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji

    # Used by the custom splash screens (see splash/README.md)
    inter
    jetbrains-mono
  ];
}

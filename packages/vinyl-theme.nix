# Vinyl theme suite for KDE Plasma 6 (github:ekaaty/vinyl-theme).
# Every part is picked separately in System Settings → Colors & Themes:
# Global Theme, Application Style, Plasma Style, Colors, Window
# Decorations, Icons, Cursors, Splash Screen; plus Konsole profiles,
# wallpapers, a menu launcher widget and an SDDM theme.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  kdePackages,
  python3,
  xcursorgen,
}:
stdenv.mkDerivation {
  pname = "vinyl-theme";
  version = "6.7.3-unstable-2026-08-03";

  src = fetchFromGitHub {
    owner = "ekaaty";
    repo = "vinyl-theme";
    rev = "40d8312d47ad2b62478ef3f1ed876384b15d6429";
    hash = "sha256-mJ59zxuQV8oRDDud0/ykXYd09NiNdEr7Dn0bprj00gc=";
  };

  nativeBuildInputs = [
    cmake
    kdePackages.extra-cmake-modules
    kdePackages.wrapQtAppsHook
    # cursor themes are rendered from SVG at build time
    (python3.withPackages (ps: [
      ps.cairosvg
      ps.lxml
    ]))
    xcursorgen
  ];

  buildInputs = with kdePackages; [
    qtbase
    qtdeclarative
    qtsvg
    frameworkintegration
    kcmutils
    kcolorscheme
    kconfig
    kcoreaddons
    kdecoration
    kguiaddons
    ki18n
    kiconthemes
    kwindowsystem
    kirigami
    kpackage
    libplasma
  ];

  postPatch = ''
    patchShebangs cursors/svgslice.py
  '';

  cmakeFlags = [ "-DBUILD_TESTING=OFF" ];

  # upstream icon theme ships a few symlinks to icons that don't exist
  postInstall = ''
    find $out -xtype l -delete
  '';

  # Qt style/decoration plugins are loaded by Plasma, not run as programs
  dontWrapQtApps = true;

  meta = {
    description = "Vinyl theme suite for KDE Plasma 6";
    homepage = "https://github.com/ekaaty/vinyl-theme";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
}

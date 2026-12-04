{ pkgs, inputs, ... }:
let
  # Only for packages that are broken on stable 26.05
  unstable = import inputs.nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = pkgs.config;
  };
in
{
  environment.systemPackages = with pkgs; [
    # ── CLI essentials ──────────────────────────────
    git
    unrar
    wget
    wl-clipboard
    (python3.withPackages (ps: with ps; [ dbus-python ]))

    # ── Browsers ────────────────────────────────────
    (callPackage ./opera-gx.nix { }) # local .deb repack
    # firefox: programs.firefox in hosts/shared/desktop.nix

    # ── Communication ───────────────────────────────
    ayugram-desktop # Telegram
    unstable.vesktop # Discord

    # ── Media & downloads ───────────────────────────
    mpv
    qbittorrent

    # ── Office ──────────────────────────────────────
    hunspell
    libreoffice-still

    # ── Remote access ───────────────────────────────
    anydesk

    # ── Development ─────────────────────────────────
    unstable.jetbrains-toolbox # stable build 404s on the JetBrains CDN
    android-studio
    android-tools

    # ── Gaming (Steam: hosts/shared/gaming.nix) ─────
    lutris
    umu-launcher
    wineWow64Packages.stable
    winetricks

    # ── Android / Waydroid ──────────────────────────
    android-tools
    waydroid-helper

    # ── GPU diagnostics ─────────────────────────────
    mesa-demos
    vulkan-tools
    vulkan-validation-layers

    # ── Themes ──────────────────────────────────────
    (callPackage ./vinyl-theme.nix { }) # Vinyl: app style, colors, icons, cursors, decorations...
  ];
}

# xar-nixos-flake

Flake-based NixOS config for an Acer Nitro (Intel i915 + NVIDIA RTX 4050,
PRIME offload). Two Wayland sessions: KDE Plasma 6 and niri + Noctalia.
Layout follows
[aelloc/nihh](https://github.com/aelloc/nihh).

```
sudo nixos-rebuild switch --flake .#nixos
```

Flakes only see git-tracked files: always `git add -A` before rebuilding.

## Layout

```
flake.nix                 inputs + mkHost { hostname, username }
hosts/
  nixos/                  ONLY what is specific to this laptop
    default.nix           imports below, /mnt/games options, system.stateVersion
    hardware-configuration.nix   generated (UUIDs)
    gpu.nix               GPU modes (boot menu): offload / igpu / awake / dgpu
  shared/                 everything reused by any machine
    default.nix           imports, locale, timezone, unfree, flakes, zram
    bootloader.nix        systemd-boot
    network.nix           NetworkManager, hostname from mkHost
    warp.nix              Cloudflare WARP
    desktop.nix           Plasma/SDDM, keyboard, login background, desktop services
    niri.nix              niri session + its tools (ghostty, fuzzel, ...)
    ai-clients.nix        Claude Desktop (numtide/llm-agents.nix)
    audio.nix             PipeWire (48 kHz)
    fonts.nix             Wine-friendly + Unicode fallback fonts, splash fonts
    gaming.nix            Steam, protontricks, Proton GE
    virtualisation.nix    Waydroid
    user.nix              user account + home-manager wiring
packages/
  system.nix              system packages, grouped by category
  opera-gx.nix            local derivation (.deb repack)
home-manager/
  default.nix             user entry; auto-imports modules/
lib/
  folder.nix              imports *.nix and folders with default.nix from a dir
modules/                  home-manager modules (auto-imported)
  plasma.nix              wallpaper + lock screen (plasma-manager)
  noctalia.nix            Noctalia shell for niri
  niri-config.nix         symlinks ~/.config/niri/config.kdl -> extra/config.kdl
  weather.nix             `pogoda` / `pogoda3` for Jizzakh
  easyeffects.nix
  splash.nix              installs + selects the KDE splash (Sakura / Overdrive)
splash/                   custom KDE splash screens, see splash/README.md
extra/                    wallpapers, loginW.png, niri config.kdl (must be committed)
```

## Adding a machine

1. `mkdir hosts/<name>` and put the output of
   `nixos-generate-config --show-hardware-config` there as
   `hardware-configuration.nix`.
2. Write `hosts/<name>/default.nix` importing it, plus any machine-only
   bits (GPU, mounts) and `system.stateVersion`.
3. Add `nixosConfigurations.<name> = mkHost { hostname = "<name>"; username = "xar11to"; };`
   to `flake.nix`.

## GPU modes

Picked in the boot menu, defined in `hosts/nixos/gpu.nix`:

| Entry | Mode | BIOS display mode |
|---|---|---|
| NixOS | offload, dGPU sleeps when idle | hybrid / Optimus |
| NixOS (igpu) | Intel only, NVIDIA powered off | hybrid / Optimus |
| NixOS (awake) | offload, dGPU never sleeps | hybrid / Optimus |
| NixOS (dgpu) | NVIDIA only | discrete GPU only |

`gpu-mode` shows the booted mode, dGPU power state and backlight device.
`nixos-rebuild switch` always activates the default entry; reboot to pick
another mode.

## Reinstalling this laptop

1. Clone, regenerate `hosts/nixos/hardware-configuration.nix` (UUIDs differ).
2. Check the bus IDs and sysfs paths at the top of `gpu.nix` with `lspci`.
3. Clone to `/etc/nixos/nihh` (niri-config.nix symlinks into that path),
   or update the path in `modules/niri-config.nix`.
4. Make sure everything in `extra/` is committed.
5. `git add -A && sudo nixos-rebuild switch --flake .#nixos`

## Gotchas

- plasma-manager `workspace.wallpaper` may need a logout/login to re-apply
  after a Plasma point release (upstream issue #583).
- Stale `*.backup` files from home-manager block re-activation; delete them.
- Opera GX is pinned to one `.deb` URL; if Opera removes that version from
  its CDN, bump `version` and `hash` in `packages/opera-gx.nix`.

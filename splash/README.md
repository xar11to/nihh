# Splash screens

Two KDE Plasma 6 splash screens, written in plain QtQuick + QtQuick.Shapes
(no shaders, no bitmaps, no Kirigami). Everything is vector, drawn with Qt's
curve renderer and curve-rendered text, so it stays sharp at any resolution
or scale factor (tuned and checked at 1920×1200).

| Id | Idea | Progress shown as |
|---|---|---|
| `org.xar.sakura` | Anime dusk: banded moon, cel-shaded clouds, a torii on the hill and a cherry branch shedding petals into a gusting wind; おかえりなさい greeting; petal-storm exit | paper lanterns, strung from the branch, lighting up one by one |
| `org.xar.overdrive` | Game-HUD boot: spinning reticle, typed systemd-style log, RGB-split glitch, CRT power-off on exit | percentage, gauge arc, segmented bar |

Both read the real `stage` that `ksplashqml` reports (1 → 6), with a slow
creep so nothing looks frozen if one stage takes a while. Every animated value
is a function of one clock, which is also how the preview videos are rendered.

Sakura's petals live on three depth layers (distant ones behind the hills,
mid-air ones, and large soft-focus ones drifting past the "lens"), fall with
a leaf's zig-zag, tumble in 3D with lit fronts and darker backs, and all ride
the same wind, which swells and gusts. Some petals visibly let go of the
branch's blossoms.

## Using them

`modules/splash.nix` installs both into `~/.local/share/plasma/look-and-feel/`
and selects one through plasma-manager:

```nix
programs.plasma.workspace.splashScreen = {
  theme = "org.xar.sakura";   # or "org.xar.overdrive"
  engine = "KSplashQML";
};
```

Change the id, `git add -A`, rebuild. You can also switch in
System Settings → Colors & Themes → Splash Screen; the next rebuild will set
it back to whatever the module says.

Fonts: **Inter** and **JetBrains Mono** (`pkgs.inter`, `pkgs.jetbrains-mono` in
`fonts.packages`), and **Noto Sans CJK JP** for Sakura's Japanese text, which
`noto-fonts-cjk-sans` already provides. Without them the screens fall back to
other fonts and still work.

## Testing without logging out

```sh
ksplashqml --test org.xar.sakura
```

Press Escape to close it.

## Re-rendering the preview videos

`tools/render_preview.py` loads a `Splash.qml`, drives its clock frame by
frame, simulates the ksplash stages and pipes the frames to ffmpeg:

```sh
nix shell nixpkgs#python3Packages.pyside6 nixpkgs#ffmpeg -c \
  python3 splash/tools/render_preview.py \
    splash/org.xar.sakura/contents/splash/Splash.qml sakura.mp4 --size 1920x1200 --fps 60
```

`--stages 0.5,1.7,3.0,5.2` sets when stages 2–5 arrive (seconds);
`--stills 1.0,3.5` also writes PNG frames; `--crf` / `--preset` set quality.

## Notes for editing the QML

- Qt's curve renderer can crash on a filled outline that crosses itself.
  That's why Sakura's branch is built from round-capped stroke runs rather
  than a tapered polygon, and the torii parts are separate fills.
- `Canvas.toDataURL()` emits `painted` again; the grain texture grabs once
  behind a guard flag to avoid infinite recursion.

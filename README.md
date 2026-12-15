# Bar clear when empty for Omarchy

The bar is clear while the workspace on screen has no tiled window (an empty
desktop, or floating windows only), with its text dark or light to suit the
wallpaper. Once a window is tiled, the bar turns solid, so it reads as one
piece with the windows below it. The fill and the text fade from one look to
the other in a quarter of a second.

While a panel of the bar is open (network, audio, a plugin's panel), the bar
is solid too: a panel is drawn in the theme's own colors and grows out of the
bar, so the two stay one piece, and the panel's text stays readable.

It is the rule GNOME's top bar and macOS's menu bar follow: see-through over
the bare desktop, solid when a window sits against it.

Part of taomarchy, an opinionated set of interface tweaks for
[Omarchy](https://omarchy.org).

## Install

```bash
git clone https://github.com/praxis-dev/omarchy-bar-clear-when-empty ~/.local/share/omarchy-bar-clear-when-empty
cat >> ~/.config/hypr/bindings.lua <<'LUA'

-- Bar clear when empty (remove this line to uninstall).
dofile(os.getenv("HOME") .. "/.local/share/omarchy-bar-clear-when-empty/bar-clear-when-empty.lua")
LUA
hyprctl reload
```

The bar's own background setting stays as you have it; it should be `opaque`
(`omarchy bar background opaque`) or `glassy`, which is then the look with a
tiled window.

To uninstall, remove that line, run `hyprctl reload`, and give the bar its
fill back for good:

```bash
~/.local/share/omarchy-bar-clear-when-empty/bin/bar-look solid
```

## Settings

At the top of `bar-clear-when-empty.lua`:

- `M.settle_ms`: how long the windows must stay as they are before the bar
  follows (80). It keeps a window that opens and closes at once from flashing
  the bar.
- `M.solid_with`: the shell surfaces that keep the bar solid while open, by
  layer name. The bar's panels by default.
- `M.wallpaper_check_ms`: while the bar is clear, how often its text color is
  checked against the wallpaper (3000), since a new wallpaper raises no event.

## How it works

Omarchy lets a file, `~/.config/omarchy/shell.toml`, override a theme's
colors, and its shell watches that file and fades the bar to new colors by
itself. This tweak uses exactly that:

- A small Hyprland script checks, after every change to the windows or the
  workspace, whether a tiled window is on a workspace that a screen shows.
- When the answer changes it runs `bin/bar-look clear` or `bin/bar-look solid`.
- `clear` adds a marked `[bar]` section at the end of that file: the fill's
  opacity at 0 and a text color that reads on the wallpaper. The color is
  Omarchy's own answer for the wallpaper (the one its clear bar uses), kept
  per wallpaper so it is worked out once. `solid` removes the section. The
  rest of the file is never touched.

Nothing in Omarchy is patched or copied, and the bar's background setting is
not changed.

- On a wallpaper too busy for any one text color, the bar keeps a veil of its
  fill (60 %) and the theme's text instead of going fully clear.
- With several screens there is still one bar look: a tiled window on any
  screen makes every bar solid.
- A window in fullscreen hides the bar as before.
- A small popup card (the tray's overflow, the media card) is not a surface
  the script can see, so the bar stays clear under it.
- Icons that take the bar's text color follow along. An app's own tray icon
  drawn in a fixed color stays as the app drew it.

## Test

```bash
lua tests/run.lua && tests/bar-look.sh
```

## License

MIT

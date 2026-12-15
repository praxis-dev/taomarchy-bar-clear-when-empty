# Bar clear when empty for Omarchy

The bar is clear while the workspace on screen has no tiled window (an empty
desktop, or floating windows only), with its text dark or light to suit the
wallpaper. Once a window is tiled, the bar turns solid, so it reads as one
piece with the windows below it.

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

To uninstall, remove that line, run `hyprctl reload`, and set the bar the way
you want it: `omarchy bar background opaque` (or `glassy`, or `none`).

## Settings

At the top of `bar-clear-when-empty.lua`:

- `M.empty`: the bar with no tiled window in view. `"none"` (clear) by default.
- `M.tiled`: the bar with a tiled window in view. `"opaque"` by default;
  `"glassy"` for a frosted bar over the windows.
- `M.settle_ms`: how long the windows must stay as they are before the bar
  follows (150). It keeps a window that opens and closes at once from flashing
  the bar.

## How it works

Omarchy's bar already has both looks, and in the clear one it reads the
wallpaper to pick dark or light text. This script only chooses between them:
after every change to the windows or the workspace it checks whether a tiled
window is on a workspace that a screen shows, and runs `omarchy bar background`
when the answer changed. Nothing in Omarchy is patched or copied.

- With several screens there is still one bar setting: a tiled window on any
  screen makes every bar solid.
- A window in fullscreen hides the bar as before.
- While the script is loaded it owns the bar's background: a background set by
  hand (or by a double click on the bar) lasts until the next change of tiling.

## Test

```bash
lua tests/run.lua
```

## License

MIT

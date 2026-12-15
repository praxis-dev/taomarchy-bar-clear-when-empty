# Bar clear when empty for Omarchy

The bar is clear while the workspace on screen has no tiled window (an empty
desktop, or floating windows only), with its text dark or light to suit the
wallpaper. Once a window is tiled, the bar turns solid, so it reads as one
piece with the windows below it. The fill and the text fade from one look to
the other in a quarter of a second.

The clear bar is Omarchy's own clear bar, so the panels that open from it
(network, audio, a plugin's panel) keep their usual look.

It is the rule GNOME's top bar and macOS's menu bar follow: see-through over
the bare desktop, solid when a window sits against it.

Part of taomarchy, an opinionated set of interface tweaks for
[Omarchy](https://omarchy.org).

## Install

```bash
git clone https://github.com/praxis-dev/taomarchy-bar-clear-when-empty ~/.local/share/taomarchy-bar-clear-when-empty
cat >> ~/.config/hypr/bindings.lua <<'LUA'

-- Bar clear when empty (remove this line to uninstall).
dofile(os.getenv("HOME") .. "/.local/share/taomarchy-bar-clear-when-empty/bar-clear-when-empty.lua")
LUA
hyprctl reload
```

The tweak now owns the bar's background setting: it sets it to `none` while
the bar is clear and to `opaque` while it is solid.

To uninstall, remove that line, run `hyprctl reload`, and give the bar its
fill back for good:

```bash
~/.local/share/taomarchy-bar-clear-when-empty/bin/bar-look solid
```

## Settings

At the top of `bar-clear-when-empty.lua`:

- `M.settle_ms`: how long the windows must stay as they are before the bar
  follows a window that opened, closed or changed (80). It keeps a window
  that opens and closes at once from flashing the bar. A change of workspace
  is followed at once.
- `M.filled`: the bar with a tiled window in view, `"opaque"` or `"glassy"`.

## How it works

Omarchy has a clear bar and a filled one (`omarchy bar background`), but the
switch between them jumps. Its bar does fade when the theme's colors change,
and `~/.config/omarchy/shell.toml`, your own overrides of those colors, is a
file its shell watches. This tweak puts the two together:

- A small Hyprland script checks, after every change to the windows or the
  workspace, whether a tiled window is on a workspace that a screen shows.
- When the answer changes it runs `bin/bar-look clear` or `bin/bar-look solid`.
- `clear` adds a marked `[bar]` section at the end of `shell.toml` (the fill's
  opacity at 0 and the text color that reads on the wallpaper), which fades
  the filled bar out. If the bar is still to be clear 0.8 s later, it switches
  to Omarchy's clear bar, which now looks the same, and takes the section out
  once that bar has arrived.
- `solid` does the reverse: the section goes in, the bar is switched to the
  filled one, which the section keeps looking clear, and the section comes
  out: the bar fades in.

The section is added with one append and removed with one truncate, so the
shell acts on it within a few hundredths of a second. At rest nothing is left
in `shell.toml`, and the rest of that file is never touched. Nothing in
Omarchy is patched or copied.

- The fade to clear starts about 0.1 s after the workspace empties.
- The fade to solid starts as fast when the bar has been clear for under a
  second (a pass over an empty workspace). After that it starts about a
  second after the window appears: Omarchy's own switch back to the filled
  bar takes that long, and it is made under cover.
- On a wallpaper too busy for any one text color, Omarchy's clear bar lays a
  soft veil behind the text by itself.
- With several screens there is still one bar look: a tiled window on any
  screen makes every bar solid.
- A window in fullscreen hides the bar as before.
- A widget that draws its icon in the theme's text color, not the bar's, can
  be hard to see on a clear bar over a light wallpaper. Omarchy's own widgets
  use the bar's (`bar.barForeground`).

## Test

```bash
lua tests/run.lua && tests/bar-look.sh
```

## License

MIT

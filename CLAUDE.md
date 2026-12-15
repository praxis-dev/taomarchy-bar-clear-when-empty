# Bar clear when empty (Hyprland Lua script for Omarchy)

Public, open source. Keep every detail of a real setup out of code, tests,
commits and the README.

- `bar-clear-when-empty.lua`: decides between clear and solid and runs
  `bin/bar-look`; loaded by a dofile line in `~/.config/hypr/bindings.lua`
- `bin/bar-look clear|solid`: adds or removes the marked `[bar]` section in
  `~/.config/omarchy/shell.toml`
- `tests/run.lua`: the script against a fake `hl`; `tests/bar-look.sh`: the
  command against a scratch file, theme and wallpaper tool

## Rules

- The fade is Omarchy's own: `Behavior on background` and `on barForeground`
  in its `Bar.qml` (250 ms) act when the theme colors change, and the user's
  `shell.toml` is a watched source of them (`bar.background-alpha`,
  `bar.text`). Measured: the fade starts about 120 ms after the file is
  written and ends by 310 ms.
- Do not switch the bar with `omarchy bar background none|opaque`: that change
  jumps by design (see the comment above `colorFadeDuration` in `Bar.qml`),
  and in Omarchy's clear mode icons that take the theme's text color, not the
  bar's, vanish on a light wallpaper. The first version did this.
- Do not copy or patch Omarchy's bar. A copy of it selected with `omarchy bar
  use` draws nothing: the shell hands a bar outside `/usr/share/omarchy` a
  restricted shell, widget registry and plugin registry, and Omarchy's
  `Bar.qml` needs the real ones. Tried on 2026-12-15. A bar widget cannot set
  the background either: the bar gives plugins a read-only view of it.
- Panels (`KeyboardPanel`, layer `omarchy-keyboard-panel`) take their text
  color from the bar and their fill from the theme: over a clear bar with dark
  text they are dark on dark. Hence solid while one is open, applied on
  `layer.opened` without the pause. Recoloring the panels to match a clear bar
  does not work: inside one panel some text follows the bar and some the
  theme's popup colors. A `PopupCard` is an xdg popup, not a layer, and raises
  no event here.
- `shell.toml` is the user's file. Only the section between the two marker
  lines is ours; `solid` must give the file back byte for byte. Write beside
  the file and move into place: the shell reads it the moment it changes, and
  a half-written settings file sends the shell back to its defaults.
- The shell's reader of that file goes line by line and accepts a second
  `[bar]` section; other tools (and users) may have one of their own.
- `omarchy-bar-text-color` is Omarchy's internal tool; when it gives no usable
  answer the bar keeps its fill.
- The command runs only when the look changes, after `settle_ms` without
  further change; the wallpaper check runs it while clear and writes nothing
  unless the wallpaper changed.
- Handlers of an earlier load stay registered after a config reload; the
  generation counter makes only the newest load act. The look last asked for
  is a global, so a reload does not run the command again.
- Hyprland has no event for a window changing between tiled and floating by
  that name; `window.update_state` covers it (checked live).
- In this Hyprland `hyprctl dispatch` takes Lua. To try a case by hand:
  `hyprctl eval 'hl.dispatch(hl.dsp.focus({ workspace = 9 }))'`,
  `hl.dsp.window.float({ window = w })`, `hl.dsp.window.close({ window = w })`.
- Never edit `/usr/share/omarchy`.

## Checks

```bash
lua tests/run.lua && tests/bar-look.sh
hyprctl reload && hyprctl configerrors
hyprctl repl 'return tostring(taomarchy_bar_clear_look)'   # the look in use now
```

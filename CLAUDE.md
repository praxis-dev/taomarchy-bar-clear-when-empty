# Bar clear when empty (Hyprland Lua script for Omarchy)

Public, open source. Keep every detail of a real setup out of code, tests,
commits and the README.

- `bar-clear-when-empty.lua`: decides between clear and solid and runs
  `bin/bar-look`; loaded by a dofile line in `~/.config/hypr/bindings.lua`
- `bin/bar-look clear | solid [opaque|glassy]`: fades the bar through a marked
  `[bar]` section in `~/.config/omarchy/shell.toml` and switches
  `omarchy bar background` while both looks are the same
- `tests/run.lua`: the script against a fake `hl`; `tests/bar-look.sh`: the
  command against a scratch file, theme and wallpaper tool

## Rules

- The fade is Omarchy's own: `Behavior on background` and `on barForeground`
  in its `Bar.qml` (250 ms) act when the theme colors change, and the user's
  `shell.toml` is a watched source of them (`bar.background-alpha`,
  `bar.text`). `omarchy bar background none|opaque` alone jumps by design (see
  the comment above `colorFadeDuration` in `Bar.qml`).
- The clear bar at rest must be Omarchy's own (`background none`), not a
  filled bar held clear by the section. With the section, panels
  (`KeyboardPanel`) take the section's dark text onto their dark fill. The owner
  rejected turning the bar solid while a panel is open (2026-12-15): a panel
  on an empty screen opens as usual and the bar stays clear. Both earlier
  versions are in the history.
- Hence two steps each way, with the switch hidden where both looks match.
  Measured on Omarchy 4.6: the shell applies a changed `shell.toml` 0.12 to
  0.3 s after the write, `omarchy bar background <x>` takes 0.2 s and is
  applied about 0.05 s after it returns. To solid, the section must be in
  and faded before the switch lands: a lead under 0.2 s shows a grey flash
  (0.16 s: faint; 0.06 s: plain). The fade to solid starts about 0.8 s after
  the command. Check any change of the pauses frame by frame (`grim -g` on a
  bar pixel in a loop).
- In Omarchy's clear bar a widget must draw with `bar.barForeground` (the
  wallpaper's color); `bar.foreground` is the theme's and vanishes on a light
  wallpaper. Widgets that got this wrong are fixed in their own repos.
- Do not copy or patch Omarchy's bar. A copy of it selected with `omarchy bar
  use` draws nothing: the shell hands a bar outside `/usr/share/omarchy` a
  restricted shell, widget registry and plugin registry, and Omarchy's
  `Bar.qml` needs the real ones. Tried on 2026-12-15. A bar widget cannot set
  the background either: the bar gives plugins a read-only view of it.
- Omarchy fills a clear bar by itself while the Quake console is down
  (`consoleBlend` in `Bar.qml`); nothing outside the shell can drive that.
- `shell.toml` is the user's file. Only the section between the two marker
  lines is ours, and only during a change; every run must give the file back
  byte for byte. Write beside
  the file and move into place: the shell reads it the moment it changes, and
  a half-written settings file sends the shell back to its defaults.
- The shell's reader of that file goes line by line and accepts a second
  `[bar]` section; other tools (and users) may have one of their own.
- `omarchy-bar-text-color` is Omarchy's internal tool; when it gives no usable
  answer the bar keeps its fill.
- The command runs only when the look changes, after `settle_ms` without
  further change. Runs queue on a lock, so the last one asked for wins.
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

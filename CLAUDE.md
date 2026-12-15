# Bar clear when empty (Hyprland Lua script for Omarchy)

Public, open source. Keep every detail of a real setup out of code, tests,
commits and the README.

- `bar-clear-when-empty.lua`: decides between clear and solid and runs
  `bin/bar-look`; loaded by a dofile line in `~/.config/hypr/bindings.lua`
- `bin/bar-look clear | solid [opaque|glassy]`: fades the bar through a marked
  `[bar]` section at the end of `~/.config/omarchy/shell.toml` and switches
  `omarchy-bar background` while both looks are the same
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
  Measured on Omarchy 4.6, frame by frame (`grim -g` on a bar pixel in a
  loop; check any change of the pauses the same way):
  - The shell acts on an append to or a truncate of `shell.toml` within
    0.06 s. A file moved into place is noticed 0.12 to 0.3 s late. That was
    the lag before 2026-12-15; do not go back to writing beside the file.
  - `omarchy-bar background <x>` takes 0.25 to 0.35 s, and the shell then
    draws nothing new for about 0.3 s more while it takes in `shell.json`.
    No route through `shell.json` is faster, so the return to solid from
    Omarchy's clear bar starts about a second late. Hence `stay`: for 0.8 s
    the bar is clear by the section alone, and a return to solid is only a
    truncate.
  - Omarchy's clear bar arrives only with its text color (50 ms timer, then
    `omarchy-bar-text-color`, about 0.2 s), and asks again from the start
    when the theme's text color changes meanwhile, which taking the section
    out does. A section taken out before the arrival shows the theme's fill
    for a quarter of a second: the dark blink fixed on 2026-12-15. Hence
    `arrived` (1.5 s, unseen). Nothing outside the shell can ask whether the
    clear bar has arrived.
  - To solid, the section must be in for 0.3 s before the switch starts: the
    hidden fade under Omarchy's clear bar runs later than a visible one, and
    a lead of 0.08 s showed a grey flash for 0.3 s.
- The newest request wins: each run writes its mark to the cache's `wanted`
  file, and stops at its next step when it finds another's. A clear run
  waiting out `stay` makes way at once.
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
  byte for byte (one exception: a file without a last line end gets one).
  The shell reads the file the moment it changes, and a half-written settings
  file sends the shell back to its defaults: change it only with one append
  or one truncate, or, when the section is not at the end, with a copy moved
  into place.
- The shell's reader of that file goes line by line and accepts a second
  `[bar]` section; other tools (and users) may have one of their own.
- `omarchy-bar-text-color` is Omarchy's internal tool; when it gives no usable
  answer the bar keeps its fill.
- The command runs only when the look changes: at once on a change of
  workspace or screen, after `settle_ms` without further change for windows.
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

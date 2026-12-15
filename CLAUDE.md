# Bar clear when empty (Hyprland Lua script for Omarchy)

Public, open source. Keep every detail of a real setup out of code, tests,
commits and the README.

- `bar-clear-when-empty.lua`: decides between the clear and the solid bar and
  runs `omarchy bar background`; loaded by a dofile line in
  `~/.config/hypr/bindings.lua`
- `tests/run.lua`: the script against a fake `hl`

## Rules

- Do not copy or patch Omarchy's bar. A copy of it selected with `omarchy bar
  use` draws nothing: the shell hands a bar outside `/usr/share/omarchy` a
  restricted shell, widget registry and plugin registry, and Omarchy's
  `Bar.qml` needs the real ones. Tried on 2026-12-15. A bar widget cannot set
  the background either: the bar gives plugins a read-only view of it.
- The command writes `~/.config/omarchy/shell.json`, so it runs only when the
  look changes, never per event, and after `settle_ms` without further change.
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
lua tests/run.lua
hyprctl reload && hyprctl configerrors
omarchy bar background        # the look in use now
```

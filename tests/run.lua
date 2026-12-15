-- Runs the script against a fake Hyprland: lua tests/run.lua
local monitors, windows, layers, commands, timers, handlers = {}, {}, {}, {}, {}, {}
hl = {
  get_monitors = function() return monitors end,
  get_windows = function() return windows end,
  get_layers = function() return layers end,
  exec_cmd = function(command) commands[#commands + 1] = command end,
  timer = function(callback, options)
    -- The wallpaper check re-arms itself for ever; the tests run it by hand.
    if options and options.timeout >= 1000 then wallpaper_check = callback else timers[#timers + 1] = callback end
  end,
  on = function(event, handler) handlers[event] = handler end,
}
local function settle() local due = timers; timers = {}; for _, callback in ipairs(due) do callback() end end
local function window(workspace, floating, extra)
  local w = { mapped = true, hidden = false, floating = floating or false, workspace = { id = workspace } }
  for key, value in pairs(extra or {}) do w[key] = value end
  return w
end

local failed = false
local function check(label, got, expected)
  if got == expected then print("ok   " .. label)
  else print(("FAIL %s: got %s, expected %s"):format(label, tostring(got), tostring(expected))); failed = true end
end
local function last() return (commands[#commands] or ""):match("(%a+)$") end

local here = arg[0]:match("^(.*)/tests/[^/]+$") or "."
monitors = { { active_workspace = { id = 1 } } }
local M = dofile(here .. "/bar-clear-when-empty.lua")

settle()
check("empty desktop: clear", last(), "clear")

windows = { window(1) }; handlers["window.open"](); settle()
check("a tiled window: solid", last(), "solid")

local count = #commands
handlers["window.active"](); handlers["window.active"](); settle()
check("no change, no command", #commands, count)

windows = { window(1, true) }; handlers["window.update_state"](); settle()
check("floating only: clear", last(), "clear")

windows = { window(1, true), window(2) }; handlers["window.open"](); settle()
check("tiled on a workspace not shown: still clear", last(), "clear")

monitors = { { active_workspace = { id = 2 } } }; handlers["workspace.active"](); settle()
check("switch to that workspace: solid", last(), "solid")

windows = { window(2, false, { mapped = false }), window(2, false, { hidden = true }) }; handlers["window.close"](); settle()
check("unmapped and hidden windows do not count", last(), "clear")

monitors = { { active_workspace = { id = 1 } }, { active_workspace = { id = 3 } } }
windows = { window(3) }; handlers["monitor.added"](); settle()
check("tiled on a second screen: solid", last(), "solid")

count = #commands
windows = {}; handlers["window.close"](); windows = { window(3) }; handlers["window.open"](); settle()
check("a window gone and back within the pause: no flash", #commands, count)

local before = #commands
local second = dofile(here .. "/bar-clear-when-empty.lua")
settle()
windows = {}; handlers["window.close"](); settle()
check("after a config reload one command per change", #commands, before + 1)

check("the command is this folder's bar-look", commands[#commands], "'" .. here .. "/bin/bar-look' clear")

before = #commands
wallpaper_check()
check("clear: the wallpaper is checked", #commands, before + 1)
windows = { window(3) }; handlers["window.open"](); settle()
before = #commands
wallpaper_check()
check("solid: nothing to check", #commands, before)

windows = {}; handlers["window.close"](); settle()
check("empty again: clear", last(), "clear")
layers = { { namespace = "omarchy-bar", mapped = true }, { namespace = "omarchy-keyboard-panel", mapped = true } }
handlers["layer.opened"]()
check("a panel opens: solid at once, without the pause", last(), "solid")
layers = { { namespace = "omarchy-bar", mapped = true }, { namespace = "omarchy-keyboard-panel", mapped = false } }
handlers["layer.closed"](); settle()
check("the panel closes: clear", last(), "clear")
layers = { { namespace = "omarchy-bar", mapped = true }, { namespace = "omarchy-notifications", mapped = true } }
before = #commands
handlers["layer.opened"](); settle()
check("other shell surfaces do not count", #commands, before)

os.exit(failed and 1 or 0)

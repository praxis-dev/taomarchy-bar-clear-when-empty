-- Bar clear when empty: the bar is clear while the workspace on screen has no
-- tiled window (an empty desktop, or floating windows only) and solid once a
-- window is tiled, so it reads as one piece with the windows below it. It is
-- solid, too, while one of its panels is open.
--
-- Loaded by a dofile line in ~/.config/hypr/bindings.lua.
--
-- How it works: after every change to the windows or the workspace it checks
-- whether a tiled window is in view, and when the answer changed it runs
-- bin/bar-look, which makes the bar clear or solid through Omarchy's style
-- file. The shell fades the fill and the text to the new colors by itself.

local M = {}

-- The command that changes the bar; it takes "clear" or "solid".
local here = debug.getinfo(1, "S").source:match("^@(.*)/[^/]*$") or "."
M.command = "'" .. here:gsub("'", "'\\''") .. "/bin/bar-look'"

-- While the bar is clear, how often to check that its text still suits the
-- wallpaper, in milliseconds: a new wallpaper raises no event. The check
-- costs one short command and writes nothing unless the wallpaper changed.
M.wallpaper_check_ms = 3000

-- How long the windows must stay as they are before the bar follows, in
-- milliseconds. It keeps a window that opens and closes at once, or a quick
-- pass over an empty workspace, from flashing the bar.
M.settle_ms = 80

-- True when a tiled window is on a workspace that a screen shows.
function M.tiled_in_view()
  local shown = {}
  for _, monitor in ipairs(hl.get_monitors()) do
    local workspace = monitor.active_workspace
    if workspace and workspace.id then
      shown[workspace.id] = true
    end
  end
  for _, window in ipairs(hl.get_windows()) do
    local workspace = window.workspace
    if window.mapped and not window.hidden and not window.floating
      and workspace and workspace.id and shown[workspace.id] then
      return true
    end
  end
  return false
end

-- Surfaces of the shell that keep the bar solid while they are open, by
-- layer name: the panels that open from the bar. They are drawn in the
-- theme's own colors and take their text color from the bar, so over a clear
-- bar with dark text they would be dark on dark; and a panel grows out of the
-- bar, so the two should be one piece.
M.solid_with = { ["omarchy-keyboard-panel"] = true }

-- True when one of those surfaces is open.
function M.panel_open()
  for _, layer in ipairs(hl.get_layers()) do
    if layer.mapped and M.solid_with[layer.namespace or ""] then
      return true
    end
  end
  return false
end

-- The look last asked for, so the command runs only on a change. Kept across
-- config reloads, which run this file again.
taomarchy_bar_clear_look = taomarchy_bar_clear_look or nil

function M.apply()
  local look = (M.tiled_in_view() or M.panel_open()) and "solid" or "clear"
  if look ~= taomarchy_bar_clear_look then
    taomarchy_bar_clear_look = look
    hl.exec_cmd(M.command .. " " .. look)
  end
end

-- Handlers of an earlier load of this file stay registered after a config
-- reload; only the newest load acts.
taomarchy_bar_clear_generation = (taomarchy_bar_clear_generation or 0) + 1
local generation = taomarchy_bar_clear_generation
local waiting = false

function M.changed()
  if generation ~= taomarchy_bar_clear_generation or waiting then
    return
  end
  waiting = true
  hl.timer(function()
    waiting = false
    if generation == taomarchy_bar_clear_generation then
      pcall(M.apply)
    end
  end, { type = "oneshot", timeout = M.settle_ms })
end

for _, event in ipairs({
  "hyprland.start", "config.reloaded",
  "window.open", "window.close", "window.destroy", "window.move_to_workspace",
  "window.update_state", "window.update_rules", "window.fullscreen", "window.active",
  "workspace.active", "workspace.move_to_monitor",
  "monitor.added", "monitor.removed", "monitor.focused",
}) do
  hl.on(event, M.changed)
end

local function check_wallpaper()
  if generation ~= taomarchy_bar_clear_generation then
    return
  end
  if taomarchy_bar_clear_look == "clear" then
    hl.exec_cmd(M.command .. " clear")
  end
  hl.timer(check_wallpaper, { type = "oneshot", timeout = M.wallpaper_check_ms })
end

-- A panel opening does not wait for the pause: its text is unreadable until
-- the bar has turned. Closing goes through the pause like everything else.
hl.on("layer.opened", function()
  if generation == taomarchy_bar_clear_generation then
    pcall(M.apply)
  end
end)
hl.on("layer.closed", M.changed)

M.changed()
hl.timer(check_wallpaper, { type = "oneshot", timeout = M.wallpaper_check_ms })

return M

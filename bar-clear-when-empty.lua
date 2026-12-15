-- Bar clear when empty: the bar is clear while the workspace on screen has no
-- tiled window (an empty desktop, or floating windows only) and solid once a
-- window is tiled, so it reads as one piece with the windows below it.
--
-- Loaded by a dofile line in ~/.config/hypr/bindings.lua.
--
-- How it works: Omarchy's bar already has both looks (`omarchy bar background
-- none` and `opaque`), and in the clear one it reads the wallpaper to pick
-- dark or light text. This script only chooses between them: after every
-- change to the windows or the workspace it checks whether a tiled window is
-- in view, and runs the command when the answer changed.

local M = {}

-- The bar's background with no tiled window in view, and with one: "none"
-- (clear), "glassy" or "opaque".
M.empty = "none"
M.tiled = "opaque"

-- How long the windows must stay as they are before the bar follows, in
-- milliseconds. It keeps a window that opens and closes at once, or a quick
-- pass over an empty workspace, from flashing the bar.
M.settle_ms = 150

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

-- The look last asked for, so the command runs only on a change. Kept across
-- config reloads, which run this file again.
taomarchy_bar_clear_look = taomarchy_bar_clear_look or nil

function M.apply()
  local look = M.tiled_in_view() and M.tiled or M.empty
  if look ~= taomarchy_bar_clear_look then
    taomarchy_bar_clear_look = look
    hl.exec_cmd("omarchy bar background " .. look)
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

M.changed()

return M

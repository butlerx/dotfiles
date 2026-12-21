-- pets: symlink=~/.config/rex/tabnumbers.lua
--
-- Shared by tabs.lua (init.lua) and renumber.lua (rex do), so the numbering
-- rule lives in one place.

local M = {}

-- Number tabs in the sidebar, like tmux's window index: a tab named "edge"
-- in position 3 becomes "3 edge", matching ctrl+a 3. Tabs still on Rex's
-- default name ("Window 1a2b3c4d") show a live program title in the sidebar,
-- so they are left alone rather than frozen, but still count.
function M.number_tabs(sid)
  -- reading and relabelling need the caller attached to the session
  rex.call("session.attach", { session_id = sid })
  local v = rex.call("session.view", { session_id = sid })
  if not v then return end
  for i, w in ipairs(v.windows) do
    local base = (w.label or ""):gsub("^%d+%s+", "")
    if base ~= "" and not base:match("^Window %x+$") then
      local want = tostring(i) .. " " .. base
      if w.label ~= want then
        local ok, e = rex.call("session.set_window_label",
          { session_id = sid, window_id = w.window_id, label = want })
        if not ok then rex.log("warn", "number_tabs: " .. tostring(e)) end
      end
    end
  end
end

return M

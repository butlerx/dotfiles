-- pets: symlink=~/.config/rex/renumber.lua
--
-- Keep sidebar tab numbers in step with tab positions, like tmux's
-- renumber-windows: close, open, or move a tab and every tab's "N " prefix
-- updates. init.lua numbers tabs only when its own ctrl+a bindings run;
-- rex.on handlers don't run from init.lua, so this runs as its own script:
--
--   rex do ~/.config/rex/renumber.lua --all
--
-- It also records each session's previous tab for ctrl+a ctrl+a (tmux's
-- last-window), since only a script hears every tab switch: mouse,
-- cmd+digit, ctrl+a n/p. init.lua's tab_last reads what it writes.

-- Same rule as number_tabs in init.lua: a tab named "edge" in position 3
-- becomes "3 edge", matching ctrl+a 3. Tabs still on Rex's default name
-- ("Window 1a2b3c4d") show a live program title in the sidebar, so they are
-- left alone rather than frozen, but still count.
local function number_tabs(sid)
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

-- session_view_changed follows every open, close, move and rename. It comes
-- in bursts, so renumber once per session, a moment after the burst ends.
-- Our own relabels fire it again; the second pass finds nothing to change.
local pending = {}
rex.on("session_view_changed", function(ctx)
  local sid = ctx.session_id
  if not sid then return end
  if pending[sid] then pending[sid]:cancel() end
  pending[sid] = rex.after(0.3, function()
    pending[sid] = nil
    number_tabs(sid)
  end)
end)

-- Previous tab per session, for ctrl+a ctrl+a. One file per session holding
-- "<previous window id> <current window id>"; init.lua reads the first.
local LAST_DIR = os.getenv("HOME") .. "/.cache/rex/lasttab"
rex.exec{ "mkdir", "-p", LAST_DIR }
local current = {}

local function last_file(sid) return LAST_DIR .. "/" .. sid:gsub("[^%w%-]", "_") end

local function remember(sid, id)
  if not id or current[sid] == id then return end
  local prev = current[sid]
  current[sid] = id
  if not prev then return end
  local f = io.open(last_file(sid), "w")
  if f then f:write(prev, " ", id, "\n"); f:close() end
end

rex.on("active_window_changed", function(ctx, ev)
  if ctx.session_id then remember(ctx.session_id, ev.window_id) end
end)

-- Fix any tabs already out of step when the script starts.
local res = rex.call("session.list", {})
for _, s in ipairs(res and res.sessions or {}) do
  number_tabs(s.session_id)
  local v = rex.call("session.view", { session_id = s.session_id })
  if v then current[s.session_id] = v.active_window_id end
end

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

-- A tab named "edge" in position 3 becomes "3 edge", matching ctrl+a 3.
-- A tab still on Rex's default name ("Window 1a2b3c4d") becomes
-- "3 <title of its focused pane>", and the title is kept current as the
-- program changes it. Such tabs are remembered as auto-titled (in
-- ~/.cache/rex/autotitle, so a restart keeps them); renaming one yourself
-- makes your name stick.
local CACHE = os.getenv("HOME") .. "/.cache/rex"
rex.exec({ "mkdir", "-p", CACHE .. "/lasttab" })
local AUTO_FILE = CACHE .. "/autotitle"
local MAX_TITLE = 40

local auto = {} -- window_id -> title we put after the number
do
  local f = io.open(AUTO_FILE, "r")
  if f then
    for line in f:lines() do
      local id, t = line:match("^(%S+)\t(.*)$")
      if id then
        auto[id] = t
      end
    end
    f:close()
  end
end

local function save_auto()
  local f = io.open(AUTO_FILE, "w")
  if not f then
    return
  end
  for id, t in pairs(auto) do
    f:write(id, "\t", t, "\n")
  end
  f:close()
end

local function pane_title(w)
  local id = w.focused_block_id
  if not id then
    return nil
  end
  local ok, r = pcall(rex.block.call, "com.superlogical.terminal", "title", { block_id = id })
  local t = ok and r and r.title or ""
  t = t:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
  if t == "" then
    return nil
  end
  if #t > MAX_TITLE then
    t = t:sub(1, MAX_TITLE - 1) .. "…"
  end
  return t
end

local function number_tabs(sid)
  -- reading and relabelling need the caller attached to the session
  rex.call("session.attach", { session_id = sid })
  local v = rex.call("session.view", { session_id = sid })
  if not v then
    return
  end
  local changed = false
  for i, w in ipairs(v.windows) do
    local id = w.window_id
    local base = (w.label or ""):gsub("^%d+%s+", "")
    if base:match("^Window %x+$") or (auto[id] and auto[id] == base) then
      base = pane_title(w) or auto[id] or "shell"
      if auto[id] ~= base then
        auto[id] = base
        changed = true
      end
    elseif auto[id] then
      auto[id] = nil
      changed = true -- renamed by hand: keep that name
    end
    if base ~= "" then
      local want = tostring(i) .. " " .. base
      if w.label ~= want then
        local ok, e = rex.call("session.set_window_label", { session_id = sid, window_id = id, label = want })
        if not ok then
          rex.log("warn", "number_tabs: " .. tostring(e))
        end
      end
    end
  end
  if changed then
    save_auto()
  end
end

-- session_view_changed follows every open, close, move and rename. It comes
-- in bursts, so renumber once per session, a moment after the burst ends.
-- Our own relabels fire it again; the second pass finds nothing to change.
local pending = {}
rex.on("session_view_changed", function(ctx)
  local sid = ctx.session_id
  if not sid then
    return
  end
  if pending[sid] then
    pending[sid]:cancel()
  end
  pending[sid] = rex.after(0.3, function()
    pending[sid] = nil
    number_tabs(sid)
  end)
end)

-- A program changed its title: refresh that session's auto-titled tabs.
rex.on("terminal.title_changed", function(ctx)
  local sid = ctx.session_id
  if not sid then
    return
  end
  if pending[sid] then
    pending[sid]:cancel()
  end
  pending[sid] = rex.after(0.3, function()
    pending[sid] = nil
    number_tabs(sid)
  end)
end)

-- Previous tab per session, for ctrl+a ctrl+a. One file per session holding
-- "<previous window id> <current window id>"; init.lua reads the first.
local LAST_DIR = CACHE .. "/lasttab"
local current = {}

local function last_file(sid)
  return LAST_DIR .. "/" .. sid:gsub("[^%w%-]", "_")
end

local function remember(sid, id)
  if not id or current[sid] == id then
    return
  end
  local prev = current[sid]
  current[sid] = id
  if not prev then
    return
  end
  local f = io.open(last_file(sid), "w")
  if f then
    f:write(prev, " ", id, "\n")
    f:close()
  end
end

rex.on("active_window_changed", function(ctx, ev)
  if ctx.session_id then
    remember(ctx.session_id, ev.window_id)
  end
end)

-- Fix any tabs already out of step when the script starts.
local res = rex.call("session.list", {})
for _, s in ipairs(res and res.sessions or {}) do
  number_tabs(s.session_id)
  local v = rex.call("session.view", { session_id = s.session_id })
  if v then
    current[s.session_id] = v.active_window_id
  end
end

-- pets: symlink=~/.config/rex/init.lua
--
-- Migrated from ~/.tmux.conf (prefix ctrl+a).
-- tmux windows are Rex tabs, tmux panes are Rex panes, tmux sessions are Rex
-- sessions. Reload with ctrl+a r.

local P = "ctrl+a>"

-- Prefix passthrough --------------------------------------------------------
-- tmux: bind-key a send-prefix
rex.bind(P .. "a", "pane.send_key", { key = "ctrl+a" })
-- ctrl+a ctrl+a (last-window) is in the tabs section below.

-- Splits (tmux.conf: v = side by side, b and " = stacked) --------------------
rex.bind(P .. "v", "pane.split", { direction = "right" })
rex.bind(P .. "shift+5", "pane.split", { direction = "right" }) -- %
rex.bind(P .. "b", "pane.split", { direction = "down" })
rex.bind(P .. "shift+'", "pane.split", { direction = "down" })  -- "

-- Pane focus: hjkl (tmux.conf) and arrows (tmux default) ---------------------
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right",
                        left = "left", down = "down", up = "up", right = "right" }) do
  rex.bind(P .. key, "pane.focus", { direction = dir })
end
rex.bind(P .. "o", "pane.focus_next")
rex.bind(P .. "z", "pane.zoom")
rex.bind(P .. "x", "pane.close")
rex.bind(P .. "shift+1", "pane.move_to_new_tab") -- ! break-pane

-- Pane resize. tmux's default ctrl+arrow is taken by macOS (switch Space /
-- Mission Control), so use H/J/K/L; alt+arrow = 5 steps (tmux default).
for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind(P .. "shift+" .. key, "pane.resize", { direction = dir })
end
for _, dir in ipairs({ "left", "right", "up", "down" }) do
  rex.bind(P .. "alt+" .. dir, "pane.resize", { direction = dir, amount = 5 })
end

-- vim-tmux-navigator: ctrl+hjkl move between panes, but pass through to
-- (n)vim so it can move between its own splits.
local VIM = { vim = true, nvim = true, view = true, vimdiff = true, fzf = true }
local function navigate(dir)
  return function(ctx)
    local ok, proc = pcall(rex.block.call, "com.superlogical.terminal", "process",
      { block_id = ctx.block_id })
    local fg = ok and proc and proc.foreground and proc.foreground.name
    if fg and VIM[fg] then
      return false -- let the key reach vim
    end
    local done, err = rex.call("session.focus_direction",
      { session_id = ctx.session_id, direction = dir })
    if not done then
      rex.log("warn", "navigate " .. dir .. ": " .. tostring(err))
    end
    return true
  end
end
rex.bind("ctrl+h", navigate("left"))
rex.bind("ctrl+j", navigate("down"))
rex.bind("ctrl+k", navigate("up"))
rex.bind("ctrl+l", navigate("right"))

-- Windows -> tabs ------------------------------------------------------------
-- Rex has no "last tab" action, so track it per session, like tmux's
-- last-window. observe() runs before and after every tab switch made by these
-- bindings; a switch made some other way (mouse, cmd+digit) is still caught as
-- one hop the next time any of them runs.
local seen, last = {}, {}

local function view(sid)
  local v = rex.call("session.view", { session_id = sid })
  return v
end

local function observe(sid)
  local v = view(sid)
  if not v then return nil end
  local a = v.active_window_id
  if seen[sid] and seen[sid] ~= a then last[sid] = seen[sid] end
  seen[sid] = a
  return v
end

local function has_window(v, id)
  for _, w in ipairs(v.windows) do
    if w.window_id == id then return true end
  end
  return false
end

-- Number tabs in the sidebar, like tmux's window index: a tab named "edge"
-- in position 3 becomes "3 edge", matching ctrl+a 3. Tabs still on Rex's
-- default name ("Window 1a2b3c4d") show a live program title in the sidebar,
-- so they are left alone rather than frozen, but still count.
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

rex.action{
  name     = "number_tabs",
  title    = "Number Tabs",
  keywords = "renumber tab window index",
  run      = function()
    local res = rex.call("session.list", {})
    for _, s in ipairs(res and res.sessions or {}) do number_tabs(s.session_id) end
  end,
}

-- run fn(ctx, view) between two observe() calls
local function tab_key(fn)
  return function(ctx)
    if not ctx.session_id then return false end
    local v = observe(ctx.session_id)
    if not v then return false end
    fn(ctx, v)
    observe(ctx.session_id)
    pcall(number_tabs, ctx.session_id)
    return true
  end
end

local function focus(sid, id)
  rex.call("session.focus_window", { session_id = sid, window_id = id })
end

local function new_tab(ctx, label)
  local cwd
  if ctx.block_id then
    local ok, p = pcall(rex.block.call, "com.superlogical.terminal", "process",
      { block_id = ctx.block_id })
    cwd = ok and p and p.foreground and p.foreground.cwd or nil
  end
  local res, err = rex.session.new_window{
    session_id   = ctx.session_id,
    window_label = label,
    focus        = true,
    layout       = rex.layout.block{
      flavor  = "com.superlogical.terminal.shell",
      options = { cwd = cwd },
    },
  }
  if not res then error("new tab: " .. tostring(err)) end
end

-- tmux: bind-key C-a last-window
rex.bind(P .. "ctrl+a", tab_key(function(ctx, v)
  local target = last[ctx.session_id]
  if target and target ~= v.active_window_id and has_window(v, target) then
    focus(ctx.session_id, target)
  end
end))

-- tmux.conf: bind c new-window -c "#{pane_current_path}"
rex.bind(P .. "c", tab_key(function(ctx) new_tab(ctx, nil) end))
rex.bind(P .. "n", tab_key(function(ctx)
  rex.call("session.focus_next_window", { session_id = ctx.session_id, wrap = true })
end))
rex.bind(P .. "p", tab_key(function(ctx)
  rex.call("session.focus_previous_window", { session_id = ctx.session_id, wrap = true })
end))
-- base-index 1: ctrl+a 1 is the first tab
for i = 1, 9 do
  rex.bind(P .. tostring(i), tab_key(function(ctx, v)
    local w = v.windows[i]
    if w then focus(ctx.session_id, w.window_id) end
  end))
end
rex.bind(P .. ",", "client.tab.rename")
rex.bind(P .. "shift+7", "client.tab.close") -- &

-- tmux.conf: bind C -> new window, prompt for its name
rex.action{
  name  = "tab_new_named",
  title = "New Named Tab",
  run   = function(ctx)
    local name = rex.ui.input{ title = "Name of new window", confirm = "Create" }
    if not name or name == "" then return end
    observe(ctx.session_id)
    new_tab(ctx, name)
    observe(ctx.session_id)
    pcall(number_tabs, ctx.session_id)
  end,
}
rex.bind(P .. "shift+c", "tab_new_named")

-- Sessions -------------------------------------------------------------------
rex.bind(P .. "s", "session.switch")
rex.bind(P .. "w", "session.switch")
rex.bind(P .. "shift+4", "session.rename") -- $
rex.bind(P .. "shift+9", "session.previous") -- (
rex.bind(P .. "shift+0", "session.next")     -- )

-- Copy mode -------------------------------------------------------------------
rex.bind(P .. "[", "pane.copy_mode.enter")
rex.bind(P .. "]", "pane.paste")

-- Misc ------------------------------------------------------------------------
rex.bind(P .. "r", "client.config.reload")
rex.bind(P .. "shift+;", "client.palette.toggle") -- :
rex.bind(P .. "shift+/", "client.key_hints.show") -- ?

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
rex.bind(P .. "shift+'", "pane.split", { direction = "down" }) -- "

-- Pane focus: hjkl (tmux.conf) and arrows (tmux default) ---------------------
for key, dir in pairs({
  h = "left",
  j = "down",
  k = "up",
  l = "right",
  left = "left",
  down = "down",
  up = "up",
  right = "right",
}) do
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

-- Ctrl+hjkl move between panes, but pass through to (n)vim/fzf or nested
-- tmux/tmate. Neovim's plugin/navigation.lua handles its splits and gives tmux
-- precedence; without tmux it calls rex at an edge.
local PASSTHROUGH = {
  vim = true,
  nvim = true,
  view = true,
  vimdiff = true,
  fzf = true,
  tmux = true,
  tmate = true,
  ["tmux: client"] = true,
  ["vim.basic"] = true,
  ["vim.tiny"] = true,
  [".nvim-wrapped"] = true,
}
local function navigate(dir)
  return function(ctx)
    local ok, proc = pcall(rex.block.call, "com.superlogical.terminal", "process", { block_id = ctx.block_id })
    local fg = ok and proc and proc.foreground and proc.foreground.name
    fg = fg and fg:match("([^/]+)$") -- Some systems report an absolute executable path.
    if fg and PASSTHROUGH[fg] then
      return false -- let the key reach the nested program
    end
    local done, err =
      rex.call("session.focus_direction", { session_id = ctx.session_id, direction = dir, wrap = false })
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
-- Number tabs in the sidebar, like tmux's window index: a tab named "edge"
-- in position 3 becomes "3 edge", matching ctrl+a 3. Tabs still on Rex's
-- default name ("Window 1a2b3c4d") show a live program title in the sidebar,
-- so they are left alone rather than frozen, but still count.
local function number_tabs(sid)
  -- reading and relabelling need the caller attached to the session
  rex.call("session.attach", { session_id = sid })
  local v = rex.call("session.view", { session_id = sid })
  if not v then
    return
  end
  for i, w in ipairs(v.windows) do
    local base = (w.label or ""):gsub("^%d+%s+", "")
    if base ~= "" and not base:match("^Window %x+$") then
      local want = tostring(i) .. " " .. base
      if w.label ~= want then
        local ok, e = rex.call("session.set_window_label", { session_id = sid, window_id = w.window_id, label = want })
        if not ok then
          rex.log("warn", "number_tabs: " .. tostring(e))
        end
      end
    end
  end
end

rex.action({
  name = "number_tabs",
  title = "Number Tabs",
  keywords = "renumber tab window index",
  run = function()
    local res = rex.call("session.list", {})
    for _, s in ipairs(res and res.sessions or {}) do
      number_tabs(s.session_id)
    end
  end,
})

-- Each app (Mac, iPhone) keeps its own current tab, so the session's
-- server-side active window doesn't move the app on screen. Tab switches go
-- through the app instead: an action that queues the app's session.select
-- with the tab's window ID. (client.tab.goto counts tabs across the whole
-- sidebar, every session, so it lands in the wrong session.) Only actions can
-- queue app actions; plain Lua key functions can't.

-- Per-session digits typed. Previous-tab history comes from renumber.lua.
local typed = {}

local function windows(sid)
  local v = rex.call("session.view", { session_id = sid })
  return v and v.windows or {}, v and v.active_window_id
end

local function has(ws, id)
  for _, w in ipairs(ws) do
    if w.window_id == id then
      return true
    end
  end
  return false
end

local function goto_window(ctx, id)
  local sid = ctx.session_id
  local ws = windows(sid)
  if not has(ws, id) then
    return
  end
  rex.client.queue("session.select", { session_id = sid, window_id = id })
end

local function goto_index(ctx, i)
  local w = windows(ctx.session_id)[i]
  if w then
    goto_window(ctx, w.window_id)
  end
end

local function tab_count(sid)
  return #windows(sid)
end

-- base-index 1: ctrl+a 1 is the first tab, ctrl+a 0 is tab 10. Tabs past
-- that take more digits, each with the prefix: ctrl+a 1 then ctrl+a 2
-- within a couple of seconds goes to tab 12. If there is no tab 12 it goes
-- to tab 2. Only the current session's tabs count.
local TABNUM_WINDOW = 2 -- seconds between digits (os.time is whole seconds)

rex.action({
  name = "tab_goto_digit",
  title = "Go to Tab by Number",
  args = { digit = "string" },
  run = function(ctx, args)
    local sid, d, now = ctx.session_id, args.digit, os.time()
    if not sid then
      return
    end
    local t = typed[sid]
    local want = d == "0" and "10" or d
    if t and now - t.at <= TABNUM_WINDOW and tonumber(t.digits .. d) <= tab_count(sid) then
      want = t.digits .. d
    end
    typed[sid] = { digits = want, at = now }
    goto_index(ctx, tonumber(want))
  end,
})
for i = 0, 9 do
  rex.bind(P .. tostring(i), "tab_goto_digit", { digit = tostring(i) })
end

-- tmux: bind-key C-a last-window. renumber.lua (the background watcher)
-- hears every tab switch and writes each session's previous tab to
-- ~/.cache/rex/lasttab/<session>; this reads it.
local LAST_DIR = os.getenv("HOME") .. "/.cache/rex/lasttab"

rex.action({
  name = "tab_last",
  title = "Go to Last Tab",
  run = function(ctx)
    local sid = ctx.session_id
    if not sid then
      return
    end
    local f = io.open(LAST_DIR .. "/" .. sid:gsub("[^%w%-]", "_"), "r")
    local prev = f and f:read("*l")
    if f then
      f:close()
    end
    prev = prev and prev:match("^(%S+)")
    if prev then
      goto_window(ctx, prev)
    end
  end,
})
rex.bind(P .. "ctrl+a", "tab_last")

rex.bind(P .. "n", "client.tab.next")
rex.bind(P .. "p", "client.tab.previous")

-- New tabs always start in the home directory, and the app shows them.
local function new_tab(ctx, label)
  local res, err = rex.session.new_window({
    session_id = ctx.session_id,
    window_label = label,
    focus = true,
    layout = rex.layout.block({
      flavor = "com.superlogical.terminal.shell",
      options = { cwd = os.getenv("HOME") },
    }),
  })
  if not res then
    error("new tab: " .. tostring(err))
  end
  local id = res.window_id or (res.window and res.window.window_id)
  if id then
    goto_window(ctx, id)
  else
    goto_index(ctx, tab_count(ctx.session_id))
  end
  pcall(number_tabs, ctx.session_id)
end

-- tmux: bind c new-window (in ~, not the pane's directory)
rex.action({
  name = "tab_new_home",
  title = "New Tab in Home",
  run = function(ctx)
    new_tab(ctx, nil)
  end,
})
rex.bind(P .. "c", "tab_new_home")
rex.bind("cmd+t", "tab_new_home")
rex.bind(P .. ",", "client.tab.rename")
rex.bind(P .. "shift+7", "client.tab.close") -- &

-- tmux.conf: bind C -> new window, prompt for its name
rex.action({
  name = "tab_new_named",
  title = "New Named Tab",
  run = function(ctx)
    local name = rex.ui.input({ title = "Name of new window", confirm = "Create" })
    if not name or name == "" then
      return
    end
    new_tab(ctx, name)
  end,
})
rex.bind(P .. "shift+c", "tab_new_named")

-- Sessions -------------------------------------------------------------------
rex.bind(P .. "s", "session.switch")
rex.bind(P .. "w", "session.switch")
rex.bind(P .. "shift+4", "session.rename") -- $
rex.bind(P .. "shift+9", "session.previous") -- (
rex.bind(P .. "shift+0", "session.next") -- )

-- Copy mode -------------------------------------------------------------------
rex.bind(P .. "[", "pane.copy_mode.enter")
rex.bind(P .. "]", "pane.paste")

-- Misc ------------------------------------------------------------------------
rex.bind(P .. "r", "client.config.reload")
rex.bind(P .. "shift+;", "client.palette.toggle") -- :
rex.bind(P .. "shift+/", "client.key_hints.show") -- ?

-- Rex stores imported themes on the client. Run this from the command
-- palette on each Mac after syncing dotfiles or changing Ghostty's theme.
rex.action({
  name = "sync_ghostty_theme",
  title = "Sync Theme from Ghostty",
  run = function()
    local root = os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config"
    local config = root .. "/ghostty"
    local file = assert(io.open(config .. "/config", "r"))
    local theme
    for line in file:lines() do
      theme = line:match("^%s*theme%s*=%s*(.-)%s*$") or theme
    end
    file:close()
    assert(theme and theme:match("^[^/:]+$"), "Expected a single Ghostty theme name")

    for _, dir in ipairs({
      config .. "/themes/",
      "/Applications/Ghostty.app/Contents/Resources/ghostty/themes/",
    }) do
      local path = dir .. theme
      local palette = io.open(path, "r")
      if palette then
        palette:close()
        rex.client.queue("client.theme.import", { path = path })
        return
      end
    end
    error("Ghostty theme not found: " .. theme)
  end,
})

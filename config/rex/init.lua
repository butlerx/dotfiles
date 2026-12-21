-- pets: symlink=~/.config/rex/init.lua
--
-- Migrated from ~/.tmux.conf (prefix ctrl+a).
-- tmux windows are Rex tabs, tmux panes are Rex panes, tmux sessions are Rex
-- sessions. Reload with ctrl+a r.

local P = "ctrl+a>"

-- Prefix passthrough --------------------------------------------------------
-- tmux: bind-key a send-prefix
rex.bind(P .. "a", "pane.send_key", { key = "ctrl+a" })
-- tmux: bind-key C-a last-window (closest Rex action: jump back in focus history)
rex.bind(P .. "ctrl+a", "client.navigate.back")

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
rex.bind(P .. "c", "client.tab.new")
rex.bind(P .. "n", "client.tab.next")
rex.bind(P .. "p", "client.tab.previous")
rex.bind(P .. ",", "client.tab.rename")
rex.bind(P .. "shift+7", "client.tab.close") -- &
-- base-index 1: ctrl+a 1 is the first tab
for i = 1, 9 do
  rex.bind(P .. tostring(i), "client.tab.goto", { index = i })
end

-- tmux.conf: bind C -> new window, prompt for its name
rex.action{
  name  = "tab_new_named",
  title = "New Named Tab",
  run   = function(ctx)
    local name = rex.ui.input{ title = "Name of new window", confirm = "Create" }
    if not name or name == "" then return end
    local cwd
    if ctx.block_id then
      local ok, p = pcall(rex.block.call, "com.superlogical.terminal", "process",
        { block_id = ctx.block_id })
      cwd = ok and p and p.foreground and p.foreground.cwd or nil
    end
    local res, err = rex.session.new_window{
      session_id   = ctx.session_id,
      window_label = name,
      focus        = true,
      layout       = rex.layout.block{
        flavor  = "com.superlogical.terminal.shell",
        options = { cwd = cwd },
      },
    }
    if not res then error("new named tab: " .. tostring(err)) end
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

-- pets: symlink=~/.config/rex/tabs.lua
--
-- tmux windows -> Rex tabs: last-window, new-window, next/prev, numbered
-- switching (ctrl+a N, multi-digit past 9), and sidebar numbering.
-- Loaded by init.lua: require("tabs")(prefix).

return function(P)
  local number_tabs = require("tabnumbers").number_tabs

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

  -- New tabs always start in the home directory.
  local function new_tab(ctx, label)
    local res, err = rex.session.new_window{
      session_id   = ctx.session_id,
      window_label = label,
      focus        = true,
      layout       = rex.layout.block{
        flavor  = "com.superlogical.terminal.shell",
        options = { cwd = os.getenv("HOME") },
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

  -- tmux: bind c new-window (in ~, not the pane's directory)
  rex.bind(P .. "c", tab_key(function(ctx) new_tab(ctx, nil) end))
  rex.bind(P .. "n", tab_key(function(ctx)
    rex.call("session.focus_next_window", { session_id = ctx.session_id, wrap = true })
  end))
  rex.bind(P .. "p", tab_key(function(ctx)
    rex.call("session.focus_previous_window", { session_id = ctx.session_id, wrap = true })
  end))
  -- base-index 1: ctrl+a 1 is the first tab. Tabs past 9 take more digits:
  -- ctrl+a 1 jumps to tab 1, then 2 within a moment jumps on to tab 12.
  -- ctrl+a 0 is tab 10. Only the current session's tabs are used.
  -- After ctrl+a N the "tabnum" mode listens for one more key. A digit that
  -- arrives late, or makes no tab, goes to the terminal instead, so numbers
  -- typed in the shell after a switch are not eaten.
  local TABNUM_WINDOW = 2 -- seconds between digits (os.time is whole seconds)
  local typed = {}          -- session_id -> { digits, at }

  local function goto_tab(ctx, digits)
    return tab_key(function(c, v)
      local w = v.windows[tonumber(digits)]
      if w then focus(c.session_id, w.window_id) end
    end)(ctx)
  end

  local function listen()
    rex.client.queue("client.mode.enter", { name = "tabnum", once = true })
  end

  rex.action{
    name  = "tab_goto_digit",
    title = "Go to Tab by Number",
    args  = { digit = "string" },
    run   = function(ctx, args)
      if not ctx.session_id then return end
      local digits = args.digit == "0" and "10" or args.digit
      typed[ctx.session_id] = { digits = digits, at = os.time() }
      goto_tab(ctx, digits)
      listen()
    end,
  }

  rex.action{
    name  = "tab_goto_more",
    title = "Go to Tab: Next Digit",
    args  = { digit = "string" },
    run   = function(ctx, args)
      local t = ctx.session_id and typed[ctx.session_id]
      local now = os.time()
      local want = t and (t.digits .. args.digit)
      local v = want and rex.call("session.view", { session_id = ctx.session_id })
      if t and now - t.at <= TABNUM_WINDOW and v and v.windows[tonumber(want)] then
        typed[ctx.session_id] = { digits = want, at = now }
        goto_tab(ctx, want)
        listen()
      else
        typed[ctx.session_id] = nil
        rex.client.queue("pane.send_key", { key = args.digit })
      end
    end,
  }

  for i = 0, 9 do
    local d = tostring(i)
    rex.bind(P .. d, "tab_goto_digit", { digit = d })
    rex.bind("tabnum/" .. d, "tab_goto_more", { digit = d })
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
end

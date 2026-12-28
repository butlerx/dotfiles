-- Run from the repository root: nvim --headless -u NONE -l tests/agent_terminal.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd() .. "/config/nvim")
local rex_used = 0
package.loaded.rex_terminal = {
  is_available = function()
    return true
  end,
  new = function()
    rex_used = rex_used + 1
    return { open = function() end, close = function() end }
  end,
}
local calls, panes, next_id, failed = {}, {}, 0, false
vim.notify = function() end
vim.system = function(args)
  table.insert(calls, args)
  local stdout = ""
  if args[2] == "list-panes" then
    stdout = table.concat(vim.tbl_keys(panes), "\n")
  end
  if args[2] == "split-window" then
    next_id = next_id + 1
    stdout = "%" .. next_id
    panes[stdout] = true
  elseif args[2] == "kill-pane" and not failed then
    panes[args[#args]] = nil
  end
  return {
    wait = function()
      return { code = failed and 1 or 0, stdout = stdout, stderr = "error" }
    end,
  }
end
vim.env.TMUX = "/tmp/tmux,1,0"
vim.env.TMUX_PANE = "%editor"
local agent_terminal = require("agent_terminal")
local pi = agent_terminal.new("pi")
local codex = agent_terminal.new("codex")
assert(rex_used == 0) -- Nested tmux must not create an outer Rex pane.
pi.open("pi --resume")
codex.open("codex")
assert(next_id == 2 and calls[1][#calls[1]] == "pi --resume")
pi.open("pi")
assert(next_id == 2 and calls[#calls][2] == "select-pane" and calls[#calls][#calls[#calls]] == "%1")
failed = true
pi.open("pi")
pi.close()
assert(next_id == 2 and panes["%1"])
failed = false
pi.close()
assert(not panes["%1"] and panes["%2"])
panes["%2"] = nil
codex.open("codex")
assert(next_id == 3)

vim.env.TMUX = nil
agent_terminal.new("pi")
assert(rex_used == 1)
package.loaded.rex_terminal.is_available = function()
  return false
end
local opens, shows, focuses = 0, 0, 0
local buf
package.loaded.snacks = {
  terminal = {
    open = function(command, opts)
      assert(command == "pi" and opts.win.position == "right")
      opens = opens + 1
      buf = vim.api.nvim_create_buf(false, true)
      return {
        buf = buf,
        show = function()
          shows = shows + 1
        end,
        focus = function()
          focuses = focuses + 1
        end,
        close = function(self)
          vim.api.nvim_buf_delete(self.buf, { force = true })
        end,
      }
    end,
  },
}
local native = agent_terminal.new("pi")
native.open("pi")
native.open("pi")
assert(opens == 1 and shows == 1 and focuses == 1)
native.close()
assert(not vim.api.nvim_buf_is_valid(buf))
native.open("pi")
assert(opens == 2)

-- Commands and mappings are available regardless of the chosen multiplexer.
local commands = {}
package.loaded.agent_terminal = {
  new = function(label)
    return {
      open = function(command)
        commands[label] = command
      end,
      close = function()
        commands[label] = "closed"
      end,
    }
  end,
}
dofile("config/nvim/plugin/agents.lua")
vim.cmd("Pi --resume")
vim.cmd("Codex resume")
assert(commands.pi == "pi --resume" and commands.codex == "codex resume")
vim.cmd("PiClose")
assert(commands.pi == "closed" and vim.fn.maparg("<leader>ap", "n") ~= "")

-- Copilot completion and suggestion setup remains configured.
local copilot, cmp = false, false
package.loaded.copilot = {
  setup = function(opts)
    copilot = opts.panel.enabled == false
  end,
}
package.loaded.copilot_cmp = {
  setup = function()
    cmp = true
  end,
}
-- Model copilot-cmp's legacy dot call; the config must replace it before setup.
local source = {
  is_available = function(self)
    return not self.client.is_stopped()
  end,
}
package.loaded["copilot_cmp.source"] = source
package.loaded["render-markdown"] = { setup = function() end }
dofile("config/nvim/plugin/copilot.lua")
assert(copilot and cmp)
local stopped, attached = false, true
local client
client = {
  id = 42,
  name = "copilot",
  is_stopped = function(self)
    assert(self == client, "Copilot availability must use client:is_stopped()")
    return stopped
  end,
}
local get_clients = vim.lsp.get_clients
local lookups = 0
vim.lsp.get_clients = function(opts)
  if not opts then
    return {}
  end
  assert(opts.id == client.id and opts.bufnr == vim.api.nvim_get_current_buf())
  lookups = lookups + 1
  return attached and { client } or {}
end
assert(source.is_available({ client = client }), "attached Copilot must remain available")
attached = false
assert(not source.is_available({ client = client }), "detached Copilot must be unavailable")
attached, stopped = true, true
assert(not source.is_available({ client = client }), "stopped Copilot must be unavailable")
stopped, client.name = false, "other"
assert(not source.is_available({ client = client }), "other LSP clients must be unavailable")
assert(lookups == 2, "stopped and non-Copilot clients must not query attachments")
client.name = "copilot"
dofile("config/nvim/plugin/copilot.lua")
assert(source.is_available({ client = client }), "Copilot compatibility must survive config reload")
vim.lsp.get_clients = get_clients

-- Claude keeps the tmux provider, falls back outside multiplexers.
local provider, tmux_config
package.loaded.claudecode = {
  setup = function(opts)
    provider = opts.terminal.provider
  end,
}
package.loaded["claude-tmux"] = {
  setup = function(opts)
    tmux_config = opts
    return "tmux-test"
  end,
}
vim.env.TMUX = "/tmp/tmux,1,0"
dofile("config/nvim/plugin/claudecode.lua")
assert(provider == "tmux-test" and tmux_config.split_size == 35 and tmux_config.toggle_key == false)
vim.env.TMUX = nil
dofile("config/nvim/plugin/claudecode.lua")
assert(provider == "auto")
print(
  "PASS: Pi/Codex tmux precedence, per-agent lifecycle, native fallback, commands, Copilot and Claude compatibility"
)

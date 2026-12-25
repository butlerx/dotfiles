-- Run from the repository root: nvim --headless -u NONE -l tests/nvim_rex.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd() .. "/config/nvim")
vim.env.REX_BLOCK = "block:editor"
vim.env.TMUX = nil
local calls, blocks, serial = {}, {}, 0
local fail_list, bad_json, fail_close, fail_spawn = false, false, false, false
local notices = {}
vim.notify = function(message)
  table.insert(notices, message)
end
local executable = vim.fn.executable
local rex_executable = 1
vim.fn.executable = function(name)
  if name == "rex" then
    return rex_executable
  end
  return executable(name)
end

local function index(args, value)
  for i, arg in ipairs(args) do
    if arg == value then
      return i
    end
  end
end
vim.system = function(args)
  if fail_spawn then
    error("spawn failed")
  end
  table.insert(calls, vim.deepcopy(args))
  local code, stdout = 0, ""
  if index(args, "ls") then
    code = fail_list and 1 or 0
    stdout = table.concat(vim.tbl_keys(blocks), "\n")
  elseif index(args, "split") then
    serial = serial + 1
    local id = "block:ai-" .. serial
    blocks[id] = true
    stdout = bad_json and "bad json" or vim.json.encode({ block_ids = { id } })
  elseif index(args, "close") then
    code = fail_close and 1 or 0
    if code == 0 then
      blocks[args[#args]] = nil
    end
  end
  return {
    wait = function(_, timeout)
      assert(timeout == 3000)
      return { code = code, stdout = stdout, stderr = code ~= 0 and "connection failed" or "" }
    end,
  }
end

local rex_terminal = require("rex_terminal")
assert(rex_terminal.is_available())
rex_executable = 0
assert(not rex_terminal.is_available())
rex_executable = 1
fail_spawn = true
local failed_terminal = rex_terminal.new("failed")
failed_terminal.open("pi")
assert(not failed_terminal.is_open() and notices[#notices]:find("spawn failed", 1, true))
fail_spawn = false
local ai = rex_terminal.new("claude")
local cwd = "/tmp/project with 'quotes'"
ai.open("claude --resume 'hello world'", { CLAUDE_CODE_SSE_PORT = "1234" }, { cwd = cwd }, false)
local creation = calls[#calls]
assert(creation[index(creation, "-b") + 1] == "block:editor")
assert(creation[index(creation, "--cwd") + 1] == cwd)
assert(index(creation, "--focus=false") and index(creation, "CLAUDE_CODE_SSE_PORT=1234"))
assert(creation[#creation] == "claude --resume 'hello world'")
assert(ai.is_open(), vim.inspect({ calls = calls, blocks = blocks, notices = notices }))
local before = serial
ai.open("claude")
assert(serial == before and calls[#calls][#calls[#calls]] == "block:ai-1")
-- Different integrations own different blocks, not a shared title search.
local other = rex_terminal.new("codex")
other.open("codex")
ai.close()
assert(not blocks["block:ai-1"] and blocks["block:ai-2"])
fail_close = true
other.close()
assert(other.is_open())
fail_close = false
-- A lost connection must not create duplicate terminals or clear tracking.
fail_list = true
before = serial
other.open("codex")
assert(serial == before)
fail_list = false
blocks["block:ai-2"] = nil -- User manually closed it.
other.open("codex")
assert(serial == before + 1)
other.close()
assert(not other.is_open())
bad_json = true
other.open("codex")
assert(not other.is_open() and notices[#notices] == "Rex returned invalid JSON")
bad_json = false
before = serial
other.open("codex", { ["not-a-variable"] = "bad" })
assert(serial == before)

local provider = rex_terminal.claude_provider()
for _, name in ipairs({ "setup", "open", "close", "simple_toggle", "focus_toggle", "get_active_bufnr", "is_available" }) do
  assert(type(provider[name]) == "function", name)
end
provider.simple_toggle("claude")
before = serial
provider.simple_toggle("claude")
assert(serial == before and provider.get_active_bufnr() == nil)
vim.cmd("RexClaudeClose")

-- Real Neovim windows: internal movement must not call Rex; edges must.
dofile("config/nvim/plugin/navigation.lua")
for _, spec in ipairs({
  { "Left", "vsplit", "l" },
  { "Right", "vsplit", "h" },
  { "Up", "split", "j" },
  { "Down", "split", "k" },
}) do
  vim.cmd("only!")
  vim.cmd(spec[2])
  vim.cmd("wincmd " .. spec[3])
  calls = {}
  vim.cmd("TerminalNavigate" .. spec[1])
  assert(#calls == 0, "internal split movement should not call Rex")
  vim.cmd("TerminalNavigate" .. spec[1])
  assert(#calls == 2 and calls[1][#calls[1]] == "block:editor" and calls[2][#calls[2]] == spec[1]:lower())
end
vim.bo.filetype = "fzf"
local terminal_map = vim.fn.maparg("<C-j>", "t", false, true)
assert(terminal_map.callback() == "<C-j>", "fzf navigation must pass through")
vim.bo.filetype = ""
assert(terminal_map.callback():find("TerminalNavigateDown", 1, true))
vim.env.TMUX = "/tmp/tmux,1,0"
local tmux_calls = 0
vim.api.nvim_create_user_command("TmuxNavigateLeft", function()
  tmux_calls = tmux_calls + 1
end, {})
vim.cmd("TerminalNavigateLeft")
assert(tmux_calls == 1)
vim.env.TMUX = nil
vim.env.REX_BLOCK = nil
calls = {}
vim.cmd("TerminalNavigateRight")
assert(#calls == 0)
vim.env.REX_BLOCK = "block:editor"

-- Clipboard writes use OSC 52; register paste never waits for a client query.
local copied
package.loaded["vim.ui.clipboard.osc52"] = {
  copy = function()
    return function(lines)
      copied = lines
    end
  end,
}
dofile("config/nvim/plugin/terminal.lua")
vim.g.clipboard.copy["+"]({ "remote yank" }, "v")
assert(copied[1] == "remote yank")
assert(vim.g.clipboard.paste["+"]()[1][1] == "remote yank")
assert(vim.o.title)
local osc_clipboard, has = vim.g.clipboard, vim.fn.has
vim.fn.has = function(name)
  return name == "mac" and 1 or has(name)
end
vim.g.clipboard = { name = "native clipboard" }
vim.env.SSH_TTY, vim.env.SSH_CONNECTION = nil, nil
dofile("config/nvim/plugin/terminal.lua")
assert(vim.g.clipboard.name == "native clipboard", "local macOS must keep its native provider")
vim.env.SSH_TTY = "/dev/tty-test"
dofile("config/nvim/plugin/terminal.lua")
assert(vim.g.clipboard.name:find("OSC 52", 1, true), "SSH on macOS must use client copying")
vim.env.SSH_TTY, vim.fn.has, vim.g.clipboard = nil, has, osc_clipboard

-- Focus refreshes clean buffers after external edits.
local file = vim.fn.tempname()
vim.fn.writefile({ "original" }, file)
vim.cmd("edit " .. vim.fn.fnameescape(file))
vim.fn.writefile({ "changed externally" }, file)
vim.api.nvim_exec_autocmds("FocusGained", {})
assert(
  vim.wait(1000, function()
    return vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] == "changed externally"
  end, 10),
  "FocusGained did not refresh the buffer"
)
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "unsaved work" })
vim.fn.writefile({ "another external change" }, file)
vim.api.nvim_exec_autocmds("FocusGained", {})
local refreshed = false
vim.schedule(function()
  refreshed = true
end)
assert(vim.wait(1000, function()
  return refreshed
end, 10))
assert(
  vim.bo.modified and vim.api.nvim_buf_get_lines(0, 0, -1, false)[1] == "unsaved work",
  "focus overwrote unsaved work"
)
vim.fn.delete(file)

-- Rex passes keys into Neovim and nested tmux, instead of consuming them.
local bindings, process, focus_calls = {}, "nvim", 0
_G.rex = {
  bind = function(key, callback)
    bindings[key] = callback
  end,
  action = function() end,
  block = {
    call = function()
      return { foreground = { name = process } }
    end,
  },
  call = function(_, args)
    assert(args.wrap == false)
    focus_calls = focus_calls + 1
    return true
  end,
}
dofile("config/rex/init.lua")
for _, name in ipairs({ "nvim", "/usr/bin/nvim", ".nvim-wrapped", "vim.basic", "fzf", "tmux", "tmate", "tmux: client" }) do
  process = name
  assert(bindings["ctrl+h"]({ block_id = "block:editor", session_id = "session:test" }) == false)
end
process = "zsh"
assert(bindings["ctrl+h"]({ block_id = "block:editor", session_id = "session:test" }) == true)
assert(focus_calls == 1)
print("PASS: Rex terminal lifecycle, provider contract, split navigation, clipboard and keyboard passthrough")

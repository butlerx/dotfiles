-- Run before init with --cmd so errors from config and VimEnter are captured.
-- The runner checks a result marker, so an early exit cannot falsely pass.
local errors, finished = {}, false
local function result(status, detail)
  if vim.env.DOTFILES_STARTUP_RESULT then
    vim.fn.writefile({ status, detail or "" }, vim.env.DOTFILES_STARTUP_RESULT)
  end
end
vim.defer_fn(function()
  if not finished then
    result("FAIL", "Startup did not finish")
    vim.cmd("cquit 1")
  end
end, 30000)
local function record(message)
  errors[#errors + 1] = tostring(message)
end
local notify = vim.notify
vim.notify = function(message, level, opts)
  if level and level >= vim.log.levels.ERROR then
    record(message)
  end
  return notify(message, level, opts)
end
local echo = vim.api.nvim_echo
vim.api.nvim_echo = function(chunks, history, opts)
  for _, chunk in ipairs(chunks) do
    if chunk[2] == "ErrorMsg" then
      record(chunk[1])
    end
  end
  return echo(chunks, history, opts)
end
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.defer_fn(function()
      local ok, err = pcall(function()
        local messages = vim.api.nvim_exec2("messages", { output = true }).output
        assert(not messages:match("E%d+:"), messages)
        assert(#errors == 0, table.concat(errors, "\n"))
        for _, name in ipairs({ "Pi", "Codex", "ClaudeCode", "TerminalNavigateLeft", "Neotree" }) do
          assert(vim.fn.exists(":" .. name) == 2, "Missing startup command: " .. name)
        end
        assert(vim.g.mapleader == " ", "Unexpected leader")
        if vim.env.DOTFILES_STARTUP_NEOTREE_MODIFIED == "buffers" then
          local handlers = vim.api.nvim_get_autocmds({ group = "NeoTreeEvent_vim_buffer_modified_set" })
          assert(#handlers > 0, "Neo-tree modified-buffer subscription was not initialized")
          for _, handler in ipairs(handlers) do
            assert(
              vim.fn.exists("##" .. handler.event) == 1,
              "Neo-tree registered unsupported event: " .. handler.event
            )
          end
        end
      end)
      finished = true
      if not ok then
        result("FAIL", tostring(err))
        vim.api.nvim_err_writeln("FAIL: Neovim startup\n" .. tostring(err))
        vim.cmd("cquit 1")
        return
      end
      result("PASS")
      print("PASS: real Neovim startup through VimEnter, commands and visible errors")
      vim.cmd("qa!")
    end, 500)
  end,
})

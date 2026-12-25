-- Pi/Codex panes: tmux takes precedence when it is nested inside Rex.
local M = {}

function M.new(label)
  local rex_terminal = require("rex_terminal")
  if not vim.env.TMUX or vim.env.TMUX == "" then
    if rex_terminal.is_available() then
      return rex_terminal.new(label)
    end
    local terminal
    return {
      open = function(command)
        if terminal and terminal.buf and vim.api.nvim_buf_is_valid(terminal.buf) then
          terminal:show()
          terminal:focus()
        else
          terminal = require("snacks").terminal.open(command, {
            cwd = vim.fn.getcwd(),
            win = { position = "right", width = 0.35 },
          })
        end
      end,
      close = function()
        if terminal and terminal.buf and vim.api.nvim_buf_is_valid(terminal.buf) then
          -- An explicit close is not a failed agent exit. Keep BufWipeout
          -- cleanup, but disable Snacks' nonzero-exit notification first.
          if terminal.augroup then
            vim.api.nvim_clear_autocmds({ group = terminal.augroup, event = "TermClose", buffer = terminal.buf })
          end
          terminal:close()
        end
        terminal = nil
      end,
    }
  end

  local pane
  local origin = vim.env.TMUX_PANE
  local function run(args, quiet)
    local argv = { "tmux" }
    vim.list_extend(argv, args)
    local ok, result = pcall(function()
      return vim.system(argv, { text = true }):wait(3000)
    end)
    if not ok or result.code ~= 0 then
      if not quiet then
        vim.notify("tmux: " .. (ok and result.stderr or tostring(result)), vim.log.levels.ERROR)
      end
      return nil
    end
    return vim.trim(result.stdout or "")
  end
  local function exists()
    if not pane then
      return false
    end
    local ids = run({ "list-panes", "-a", "-F", "#{pane_id}" }, true)
    if not ids then
      return nil
    end
    for id in ids:gmatch("[^\r\n]+") do
      if id == pane then
        return true
      end
    end
    pane = nil
    return false
  end
  return {
    open = function(command)
      local live = exists()
      if live then
        run({ "select-pane", "-t", pane })
      elseif live == false then
        pane = run({
          "split-window",
          "-h",
          "-l",
          "35%",
          "-P",
          "-F",
          "#{pane_id}",
          "-t",
          origin or "",
          "-c",
          vim.fn.getcwd(),
          command,
        })
      else
        vim.notify("tmux: unable to check the existing " .. label .. " pane", vim.log.levels.ERROR)
      end
    end,
    close = function()
      if pane and run({ "kill-pane", "-t", pane }) then
        pane = nil
      end
    end,
  }
end

return M

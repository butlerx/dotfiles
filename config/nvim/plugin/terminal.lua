local group = vim.api.nvim_create_augroup("TerminalIntegration", { clear = true })
vim.o.autoread = true
vim.api.nvim_create_autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
  group = group,
  callback = function()
    -- Leave the autocmd before reloading buffers (also safe for TermClose).
    vim.schedule(function()
      if vim.fn.getcmdwintype() == "" and vim.fn.mode() ~= "c" then
        vim.cmd("checktime")
      end
    end)
  end,
})

if not require("rex_terminal").is_available() then
  return
end

vim.o.title = true
vim.o.titlestring = "%t — nvim"

-- A Rex terminal can live on a remote Linux server without SSH environment
-- variables. Copy to the client via OSC 52, not that server's X11 clipboard.
-- Local macOS keeps pbcopy/pbpaste. Do not query an older client's clipboard:
-- paste the last yank via registers, or use Rex's paste shortcut for new text.
if vim.fn.has("mac") == 0 or vim.env.SSH_TTY or vim.env.SSH_CONNECTION then
  local osc52 = require("vim.ui.clipboard.osc52")
  local copied = { { "" }, "v" }
  local function copy(register)
    local send = osc52.copy(register)
    return function(lines, regtype)
      copied = { vim.deepcopy(lines), regtype }
      send(lines)
    end
  end
  local function paste()
    return vim.deepcopy(copied)
  end
  vim.g.clipboard = {
    name = "Rex OSC 52 (copy only)",
    copy = { ["+"] = copy("+"), ["*"] = copy("*") },
    paste = { ["+"] = paste, ["*"] = paste },
    cache_enabled = 0,
  }
end

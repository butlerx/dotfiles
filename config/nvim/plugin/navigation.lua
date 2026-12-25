local rex_terminal = require("rex_terminal")
local directions = { h = "Left", j = "Down", k = "Up", l = "Right" }

for key, name in pairs(directions) do
  local command = "TerminalNavigate" .. name
  vim.api.nvim_create_user_command(command, function()
    if vim.env.TMUX and vim.env.TMUX ~= "" then
      vim.cmd("TmuxNavigate" .. name)
      return
    end
    local before = vim.api.nvim_get_current_win()
    local ok = pcall(vim.cmd, "wincmd " .. key)
    if ok and vim.api.nvim_get_current_win() == before and rex_terminal.is_available() then
      rex_terminal.navigate(name:lower())
    end
  end, { desc = "Navigate Neovim splits and terminal panes " .. name:lower() })
  local lhs = "<C-" .. key .. ">"
  vim.keymap.set("n", lhs, "<Cmd>" .. command .. "<CR>", { silent = true, desc = name .. " split/pane" })
  vim.keymap.set("t", lhs, function()
    if vim.bo.filetype == "fzf" then
      return lhs -- Preserve fzf's own Ctrl+J/K controls.
    end
    return "<C-\\><C-n><Cmd>" .. command .. "<CR>"
  end, { expr = true, silent = true, desc = name .. " split/pane" })
end

-- Older terminals encode Ctrl+H as backspace.
vim.keymap.set("n", "<BS>", "<Cmd>TerminalNavigateLeft<CR>", { silent = true })
vim.keymap.set("n", "<C-\\>", "<Cmd>TmuxNavigatePrevious<CR>", { silent = true })

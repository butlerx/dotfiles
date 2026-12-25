local claude_ok, claudecode = pcall(require, "claudecode")
if not claude_ok then
  vim.notify("claudecode: failed to load claudecode: " .. tostring(claudecode), vim.log.levels.WARN)
  return
end

local provider = "auto" -- Snacks/native when no multiplexer is available.
if vim.env.TMUX and vim.env.TMUX ~= "" then
  local ok, claude_tmux = pcall(require, "claude-tmux")
  if ok then
    provider = claude_tmux.setup({
      split_size = 35,
      toggle_key = false, -- Do not overwrite the shared Ctrl+J navigation binding.
    })
  end
elseif require("rex_terminal").is_available() then
  provider = require("rex_terminal").claude_provider()
end

local cli = require("providers").resolve("claude")
claudecode.setup({ terminal = { provider = provider }, terminal_cmd = cli ~= "" and cli or "claude" })

vim.o.autoread = true

vim.keymap.set({ "n", "t" }, "<leader>aa", "<cmd>ClaudeCode<cr>", { desc = "Claude Toggle" })
vim.keymap.set({ "n", "t" }, "<leader>af", "<cmd>ClaudeCodeFocus<cr>", { desc = "Claude Focus" })
vim.keymap.set("v", "<leader>as", "<cmd>ClaudeCodeSend<cr>", { desc = "Claude Send Selection" })
vim.keymap.set("n", "<leader>ab", "<cmd>ClaudeCodeAdd<cr>", { desc = "Claude Add Buffer" })
vim.keymap.set("n", "<leader>ay", "<cmd>ClaudeCodeDiffAccept<cr>", { desc = "Claude Diff Accept" })
vim.keymap.set("n", "<leader>an", "<cmd>ClaudeCodeDiffDeny<cr>", { desc = "Claude Diff Deny" })

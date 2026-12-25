local agent_terminal = require("agent_terminal")

for _, spec in ipairs({ { "Pi", "pi", "p" }, { "Codex", "codex", "c" } }) do
  local name, executable, key = spec[1], spec[2], spec[3]
  local terminal = agent_terminal.new(executable)
  vim.api.nvim_create_user_command(name, function(opts)
    local command = executable .. (opts.args ~= "" and " " .. opts.args or "")
    terminal.open(command)
  end, { nargs = "*", desc = "Open/focus " .. name .. " in Rex, tmux or a Neovim terminal" })
  vim.api.nvim_create_user_command(
    name .. "Close",
    terminal.close,
    { desc = "Close this Neovim's " .. name .. " terminal" }
  )
  vim.keymap.set({ "n", "t" }, "<leader>a" .. key, "<Cmd>" .. name .. "<CR>", { desc = name .. " Open/Focus" })
end

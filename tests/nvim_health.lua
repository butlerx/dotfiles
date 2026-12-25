-- Capture health after startup, not before configured UI modules initialize.
local output = assert(vim.env.DOTFILES_HEALTH_RESULT)
vim.api.nvim_create_autocmd("VimEnter", {
  once = true,
  callback = function()
    vim.defer_fn(function()
      if #vim.api.nvim_list_uis() == 0 then
        -- Headless sessions do not emit UIEnter, but Snacks initializes input
        -- and picker there. This exercises setup, not terminal capabilities.
        vim.api.nvim_exec_autocmds("UIEnter", {})
      end
      vim.cmd("checkhealth")
      vim.fn.writefile(vim.api.nvim_buf_get_lines(0, 0, -1, false), output)
      print("PASS: captured post-startup Neovim health")
      vim.cmd("qa!")
    end, 100)
  end,
})

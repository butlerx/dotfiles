-- Indent formats supported by Neovim's built-in indent scripts, without
-- loading the user's configuration or sourcing the input as executable code.
local file = assert(vim.env.DOTFILES_FORMAT_FILE)
local output = assert(vim.env.DOTFILES_FORMAT_OUTPUT)
local filetype = assert(vim.env.DOTFILES_FORMAT_TYPE)
vim.o.modeline = false
vim.cmd("filetype indent on")
vim.api.nvim_buf_set_lines(0, 0, -1, false, vim.fn.readfile(file))
vim.bo.filetype = filetype
vim.bo.expandtab = true
vim.bo.shiftwidth = 2
vim.bo.tabstop = 2
vim.cmd("silent normal! gg=G")
vim.fn.writefile(vim.api.nvim_buf_get_lines(0, 0, -1, false), output)
print("PASS: native " .. filetype .. " indentation")

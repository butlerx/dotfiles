-- Compile configuration/tests without loading plugins or running their bodies.
local root = assert(vim.env.DOTFILES_TEST_ROOT, "DOTFILES_TEST_ROOT must name the repository")
assert(vim.pack and vim.pack.add, "Neovim 0.12+ (with vim.pack) is required")
local files = {}
for _, pattern in ipairs({ "/config/nvim/**/*.lua", "/config/rex/*.lua", "/tests/*.lua" }) do
  vim.list_extend(files, vim.fn.glob(root .. pattern, false, true))
end
for _, file in ipairs(files) do
  assert(loadfile(file))
end
print("PASS: Lua syntax (" .. #files .. " configuration/test files)")

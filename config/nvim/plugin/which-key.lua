local icons_ok, icons = pcall(require, "mini.icons")
if icons_ok then
  icons.setup({})
end
local ok, which_key = pcall(require, "which-key")
if ok then
  which_key.setup({})
end

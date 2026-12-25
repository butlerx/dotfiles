local ok, fzf = pcall(require, "fzf-lua")
if not ok then
  return
end
local icons_ok, icons = pcall(require, "nvim-web-devicons")
if icons_ok then
  icons.setup({})
end
fzf.setup({})

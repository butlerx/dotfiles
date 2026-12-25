local ok, ts = pcall(require, "nvim-treesitter")
if not ok then
  return
end

ts.setup({})

-- pets provisions tree-sitter-cli. Keep automatic parser installation, but
-- do not start downloads that cannot build while dependencies are unavailable.
local compiler = vim.fn.executable(vim.env.CC or "cc") == 1
  or vim.fn.executable("gcc") == 1
  or vim.fn.executable("clang") == 1
if
  vim.fn.executable("tree-sitter") == 1
  and compiler
  and vim.fn.executable("tar") == 1
  and vim.fn.executable("curl") == 1
then
  local configured = {
    "bash",
    "css",
    "dockerfile",
    "go",
    "html",
    "javascript",
    "json",
    "lua",
    "latex",
    "norg",
    "markdown",
    "nu",
    "python",
    "query",
    "regex",
    "rust",
    "scss",
    "svelte",
    "typst",
    "vue",
    "terraform",
    "toml",
    "tsx",
    "typescript",
    "vim",
    "vimdoc",
    "yaml",
  }
  local available = ts.get_available()
  ts.install(vim.tbl_filter(function(lang)
    return vim.tbl_contains(available, lang)
  end, configured))
end

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("treesitter_start", { clear = true }),
  callback = function(args)
    local lang = vim.treesitter.language.get_lang(args.match)
    if not lang then
      return
    end
    local has_parser = pcall(vim.treesitter.language.add, lang)
    if not has_parser then
      return
    end
    local ok_start = pcall(vim.treesitter.start, args.buf, lang)
    if ok_start then
      vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

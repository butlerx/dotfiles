-- Offline configuration tests: nvim --headless -u NONE -l tests/nvim_config.lua
local root = vim.fn.getcwd() .. "/config/nvim"
vim.opt.runtimepath:prepend(root)
local executable = vim.fn.executable
local rg, tree_sitter = 1, 0
local dependencies = { cc = 1, gcc = 0, clang = 0, curl = 1, tar = 1 }
vim.env.CC = nil
vim.fn.executable = function(name)
  if name == "rg" then
    return rg
  end
  if name == "tree-sitter" then
    return tree_sitter
  end
  if dependencies[name] ~= nil then
    return dependencies[name]
  end
  return executable(name)
end
package.loaded.providers = {} -- Provider process boundaries have their own suite.
package.preload.plugins = function()
  assert(vim.g.mapleader == " ", "leader must precede plugin mappings")
  return {}
end
local policy = vim.json.decode(table.concat(vim.fn.readfile("pi-lens/config.json"), "\n"))
assert(vim.deep_equal(policy.lsp.servers.ty.command, { "ty", "server" }))
assert(policy.languages.python.lsp.server == "ty")
local default_grep = vim.o.grepprg
local default_format = vim.o.grepformat
dofile(root .. "/init.lua")
assert(vim.o.grepprg == "rg --vimgrep --smart-case" and vim.o.grepformat == "%f:%l:%c:%m")
assert(vim.o.timeout and vim.o.ttimeout and vim.o.timeoutlen == 1000 and vim.o.ttimeoutlen == 50)
assert(vim.o.exrc and vim.g.editorconfig and vim.o.undofile)
assert(vim.fn.maparg("<leader>sr", "n") ~= "")
assert(vim.filetype.match({ filename = "example.py" }) == "python")
assert(vim.filetype.match({ filename = "example.lua" }) == "lua")
assert(vim.filetype.match({ filename = "example.zsh" }) == "zsh")
assert(vim.filetype.match({ filename = "example.gotmpl" }) == "gotmpl")
assert(vim.filetype.match({ filename = "compose.yaml" }) == "yaml.docker-compose")
assert(vim.filetype.match({ filename = ".gitlab-ci.yml" }) == "yaml.gitlab")
assert(
  vim.filetype.match({ filename = "charts/demo/values.yaml" }) == "yaml.helm-values",
  tostring(vim.filetype.match({ filename = "charts/demo/values.yaml" }))
)
local tf = vim.filetype.match({ filename = "main.tf" })
assert(tf == "terraform" or tf == "hcl", "OpenTofu files must remain recognized")

-- Reloading without rg keeps the editor's platform default; options stay unique.
rg = 0
vim.o.grepprg, vim.o.grepformat = default_grep, default_format
dofile(root .. "/init.lua")
assert(vim.o.grepprg == default_grep and vim.o.grepformat == default_format)
local paths = {}
for _, path in ipairs(vim.opt.path:get()) do
  assert(not paths[path], "duplicate path after reload: " .. path)
  paths[path] = true
end
local manifest = table.concat(vim.fn.readfile(root .. "/.petsfile"), "\n")
assert(manifest:find("package=ripgrep", 1, true))
assert(manifest:find("package=cargo:tree-sitter-cli", 1, true), "pets must provision tree-sitter")

-- Neo-tree navigation and actions remain configured.
local neo_tree
package.loaded["neo-tree"] = {
  setup = function(opts)
    neo_tree = opts
  end,
}
dofile(root .. "/plugin/neo-tree.lua")
assert(neo_tree.window.mappings["<cr>"] == "open" and vim.fn.maparg("<C-n>", "n") ~= "")
assert(neo_tree.filesystem.window.mappings["[g"] == "prev_git_modified")

-- Automatic parsers are retained, but downloads require build prerequisites.
local setups, starts, have_parser, start_fails = 0, 0, false, false
local installations = {}
package.loaded["nvim-treesitter"] = {
  get_available = function()
    return { "lua", "python", "terraform", "vim", "go" }
  end,
  setup = function()
    setups = setups + 1
  end,
  install = function(langs)
    installations[#installations + 1] = langs
  end,
}
vim.treesitter.language.get_lang = function(ft)
  return ft == "lua" and "lua" or nil
end
vim.treesitter.language.add = function()
  if not have_parser then
    error("parser unavailable")
  end
end
vim.treesitter.start = function()
  if start_fails then
    error("parser could not start")
  end
  starts = starts + 1
end
dofile(root .. "/plugin/treesitter.lua")
assert(setups == 1 and #installations == 0)
tree_sitter, dependencies.cc = 1, 0
dofile(root .. "/plugin/treesitter.lua")
assert(#installations == 0, "no compiler should mean no doomed downloads")
dependencies.cc, dependencies.curl = 1, 0
dofile(root .. "/plugin/treesitter.lua")
assert(#installations == 0, "curl is required for installation")
dependencies.curl = 1
dofile(root .. "/plugin/treesitter.lua")
assert(#installations == 1 and vim.tbl_contains(installations[1], "python"))
assert(vim.tbl_contains(installations[1], "terraform") and vim.tbl_contains(installations[1], "vim"))
local function filetype(ft)
  vim.api.nvim_exec_autocmds("FileType", { pattern = ft, group = "treesitter_start" })
end
local default_indent = vim.bo.indentexpr
filetype("unknown")
filetype("lua")
assert(starts == 0 and vim.bo.indentexpr == default_indent)
have_parser, start_fails = true, true
filetype("lua")
assert(starts == 0 and vim.bo.indentexpr == default_indent)
start_fails = false
filetype("lua")
assert(starts == 1 and vim.bo.indentexpr == "v:lua.require'nvim-treesitter'.indentexpr()")

-- Exercise real plugin declarations/build hooks without fetching packages.
assert(vim.pack and vim.pack.add, "Tests require Neovim with built-in vim.pack")
local specs, updates, packadds = {}, 0, 0
vim.pack.add = function(items)
  vim.list_extend(specs, items)
end
vim.cmd.packadd = function()
  packadds = packadds + 1
end
vim.api.nvim_create_user_command("TSUpdate", function()
  updates = updates + 1
end, {})
dofile(root .. "/lua/plugins.lua")
local function changed(kind, active)
  vim.api.nvim_exec_autocmds("PackChanged", {
    data = { kind = kind, active = active, spec = { name = "nvim-treesitter" } },
  })
end
tree_sitter = 0
changed("install", false)
assert(updates == 0 and packadds == 0, "missing tree-sitter must not launch a build")
tree_sitter = 1
changed("update", false)
assert(updates == 1 and packadds == 1)
changed("delete", false)
assert(updates == 1 and packadds == 1)
for _, hook in ipairs(vim.api.nvim_get_autocmds({ event = "FileType", pattern = "rust" })) do
  if type(hook.callback) == "function" then
    hook.callback({ match = "rust", buf = vim.api.nvim_get_current_buf() })
  end
end
local rust_spec = vim.tbl_filter(function(spec)
  return type(spec) == "table" and spec.src == "https://github.com/rust-lang/rust.vim"
end, specs)
assert(#rust_spec == 1 and rust_spec[1].version == "main", "rust.vim must track its current upstream branch")
local declared = vim.inspect(specs)
assert(declared:find("copilot.lua", 1, true) and declared:find("copilot-cmp", 1, true))
assert(declared:find("vim-tmux-navigator", 1, true) and declared:find("claude-tmux.nvim", 1, true))
print("PASS: Neovim init/reload, grep fallback, providers, filetypes, Neo-tree and optional parser builds")

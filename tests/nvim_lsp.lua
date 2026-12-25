-- Offline setup/behavior tests: nvim --headless -u NONE -l tests/nvim_lsp.lua
vim.opt.runtimepath:prepend(vim.fn.getcwd() .. "/config/nvim")
local mason, installer, lspconfig, cmp_opts, conform_opts, formatted
local tofu_available = false
local noop = function()
  return {}
end
package.loaded.mason = {
  setup = function(opts)
    mason = opts
  end,
}
package.loaded["mason-tool-installer"] = {
  setup = function(opts)
    installer = opts
  end,
}
package.loaded["mason-lspconfig"] = {
  setup = function(opts)
    lspconfig = opts
  end,
  get_installed_servers = function()
    return { "ty", "rust_analyzer" }
  end,
}
local setup = setmetatable({ filetype = noop, cmdline = noop }, {
  __call = function(_, opts)
    cmp_opts = opts
  end,
})
package.loaded.cmp = {
  setup = setup,
  config = {
    window = { bordered = noop },
    sources = function(...)
      local out = {}
      for _, group in ipairs({ ... }) do
        vim.list_extend(out, group)
      end
      return out
    end,
  },
  mapping = {
    preset = {
      insert = function(opts)
        return opts
      end,
      cmdline = noop,
    },
    scroll_docs = noop,
    complete = noop,
    abort = noop,
    confirm = noop,
  },
}
package.loaded.cmp_nvim_lsp = {
  default_capabilities = function()
    return { test_completion = true }
  end,
}
local localized
package.loaded.project = {
  localize_argv = function(argv, root)
    localized = root
    return argv
  end,
  formatter_cmd = function(name)
    return name
  end,
}
package.loaded["conform.util"] = {
  root_file = function()
    return noop
  end,
}
package.loaded.conform = {
  get_formatter_info = function()
    return { available = tofu_available }
  end,
  setup = function(opts)
    conform_opts = opts
  end,
  format = function(opts)
    formatted = opts
  end,
}
vim.lsp.config("ty", { cmd = { "ty", "server" } })
dofile("config/nvim/plugin/lsp.lua")
assert(mason.pip.upgrade_pip and vim.deep_equal(mason.pip.install_args, { "setuptools<81" }))
for _, name in ipairs({ "ty", "proselint", "vint" }) do
  assert(vim.tbl_contains(installer.ensure_installed, name), "missing desired Mason tool: " .. name)
end
assert(installer.run_on_start and installer.auto_update)
assert(vim.tbl_contains(lspconfig.automatic_enable.exclude, "rust_analyzer"))
assert(vim.tbl_contains(
  vim.tbl_map(function(source)
    return source.name
  end, cmp_opts.sources),
  "copilot"
))
assert(cmp_opts.mapping["<CR>"] ~= nil)
assert(type(vim.lsp.config.ty.cmd) == "function")
local spawned
vim.lsp.rpc.start = function(argv, _, opts)
  spawned = { argv = argv, opts = opts }
  return {}
end
vim.lsp.config.ty.cmd({}, { root_dir = vim.fn.getcwd(), cmd_env = { SAMPLE = "yes" } })
assert(localized == vim.fn.getcwd() and spawned.argv[1] == "ty")
assert(spawned.opts.cwd == vim.fn.getcwd() and spawned.opts.env.SAMPLE == "yes")

-- LSP attachment must not steal Ctrl+K or leak mappings/highlights to other buffers.
vim.keymap.set("n", "<C-k>", "<Cmd>TerminalNavigateUp<CR>")
vim.lsp.get_client_by_id = function(id)
  if id == 1 then
    return { server_capabilities = { documentFormattingProvider = true, documentHighlightProvider = true } }
  end
end
local one, two = vim.api.nvim_create_buf(true, false), vim.api.nvim_create_buf(true, false)
local function attach(buf, id)
  vim.api.nvim_exec_autocmds("LspAttach", { buffer = buf, data = { client_id = id } })
end
attach(one, 1)
attach(two, 1)
attach(one, 1)
assert(vim.fn.maparg("<C-k>", "n") == "<Cmd>TerminalNavigateUp<CR>")
for _, buf in ipairs({ one, two }) do
  local maps = vim.api.nvim_buf_get_keymap(buf, "n")
  local signature = vim.tbl_filter(function(map)
    return map.lhs == " k"
  end, maps)
  assert(#signature == 1 and signature[1].rhs:find("signature_help", 1, true))
  assert(#vim.api.nvim_get_autocmds({ group = "lsp_document_highlight", buffer = buf }) == 2)
end
assert(#vim.api.nvim_buf_get_keymap(0, "n") == 0, "LSP buffer mappings leaked to the current buffer")
local no_client = vim.api.nvim_create_buf(true, false)
attach(no_client, 999)
assert(#vim.tbl_filter(function(map)
  return map.lhs == " f"
end, vim.api.nvim_buf_get_keymap(no_client, "n")) == 0)

-- Formatting stays explicit/controllable and preserves range coordinates.
assert(conform_opts.formatters.prettier.command == "prettier")
assert(conform_opts.formatters.terraform_fmt.command == "tofu")
assert(not vim.tbl_contains(conform_opts.formatters_by_ft.terraform(0), "terraform_fmt"))
tofu_available = true
assert(vim.tbl_contains(conform_opts.formatters_by_ft.terraform(0), "terraform_fmt"))
assert(conform_opts.formatters.eslint_d.require_cwd and conform_opts.formatters.stylelint.require_cwd)
vim.cmd("FormatDisable")
assert(conform_opts.format_on_save(0) == nil and vim.g.disable_autoformat)
vim.cmd("FormatEnable")
assert(not vim.g.disable_autoformat and not vim.b.disable_autoformat)
vim.cmd("FormatDisable!")
assert(conform_opts.format_on_save(0) == nil and vim.b.disable_autoformat)
vim.cmd("FormatEnable")
assert(conform_opts.format_on_save(0).lsp_format == "fallback")
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "first", "second", "third" })
vim.cmd("1,2Format")
assert(formatted.async and formatted.range.start[1] == 1 and formatted.range["end"][1] == 2)
assert(formatted.range["end"][2] == #"second")
vim.cmd("Format")
assert(formatted.range == nil)
print("PASS: Mason Python tools/compatibility, Copilot sources, local LSP commands and format controls")

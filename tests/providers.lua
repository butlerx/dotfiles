-- Provider hosts resolve independently from project environments.
vim.opt.runtimepath:prepend(vim.fn.getcwd() .. "/config/nvim")
local python = vim.fn.stdpath("data") .. "/python-provider/bin/python"
local direct, fallback, calls = true, false, {}
vim.fn.exepath = function(tool)
  return direct and "/test/bin/" .. tool or ""
end
vim.fn.executable = function(path)
  if path == python or path == "mise" or path == "/global/neovim-node-host" then
    return 1
  end
  return 0
end
vim.system = function(argv)
  calls[#calls + 1] = argv
  return {
    wait = function()
      return { code = fallback and 0 or 1, stdout = "/global/neovim-node-host\n" }
    end,
  }
end
local providers = require("providers")
assert(vim.g.python3_host_prog == python)
assert(vim.g.node_host_prog == "/test/bin/neovim-node-host")
assert(providers.resolve("claude") == "/test/bin/claude" and #calls == 0)
direct, fallback = false, true
assert(providers.resolve("neovim-node-host") == "/global/neovim-node-host")
assert(calls[1][1] == "mise" and calls[1][3] == "-C" and calls[1][4] == vim.env.HOME)
fallback = false
assert(providers.resolve("missing") == "")
print("PASS: isolated Python host and direct/global-mise executable resolution")

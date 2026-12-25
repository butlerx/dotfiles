-- Remote-plugin hosts should not depend on a project's Python environment.
local M = {}

function M.resolve(tool)
  local path = vim.fn.exepath(tool)
  if path ~= "" then
    return path
  end
  if vim.fn.executable("mise") ~= 1 then
    return ""
  end
  local ok, result = pcall(function()
    return vim.system({ "mise", "which", "-C", vim.env.HOME, tool }, { text = true }):wait(1000)
  end)
  if ok and result.code == 0 then
    path = vim.trim(result.stdout or "")
    if vim.fn.executable(path) == 1 then
      return path
    end
  end
  return ""
end

local python = vim.fn.stdpath("data") .. "/python-provider/bin/python"
if vim.fn.executable(python) == 1 then
  vim.g.python3_host_prog = python
end
local node = M.resolve("neovim-node-host")
if node ~= "" then
  vim.g.node_host_prog = node
end

return M

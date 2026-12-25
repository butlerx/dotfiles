-- Rex 1.0.1+: use full block IDs, never whichever pane happens to be focused.
local M = {}

function M.is_available()
  return vim.env.REX_BLOCK ~= nil and vim.env.REX_BLOCK ~= "" and vim.fn.executable("rex") == 1
end

local function run(args, json, quiet)
  local argv = { "rex", "--autostart=false", "--timeout", "2s" }
  vim.list_extend(argv, args)
  local ok, result = pcall(function()
    return vim.system(argv, { text = true }):wait(3000)
  end)
  if not ok or result.code ~= 0 then
    if not quiet then
      vim.notify(
        "Rex: " .. (ok and vim.trim(result.stderr or "request failed") or tostring(result)),
        vim.log.levels.ERROR
      )
    end
    return nil
  end
  if not json then
    return result.stdout or ""
  end
  local decoded, value = pcall(vim.json.decode, result.stdout)
  if not decoded or type(value) ~= "table" then
    vim.notify("Rex returned invalid JSON", vim.log.levels.ERROR)
    return nil
  end
  return value
end

function M.navigate(direction)
  -- Directional focus starts from the session's focused block. Anchor first so
  -- a delayed/background Neovim action cannot navigate from an unrelated pane.
  if run({ "focus", vim.env.REX_BLOCK }) then
    run({ "focus", "-s", vim.env.REX_BLOCK, direction })
  end
end

function M.new(label)
  local origin = vim.env.REX_BLOCK
  local block
  local terminal = {}

  function terminal.is_open()
    if not block then
      return false
    end
    local ids = run({ "block", "ls", "--all", "--quiet", "--short=false" }, false, true)
    if not ids then
      return nil -- A connection failure is not proof that the pane disappeared.
    end
    for id in ids:gmatch("[^\r\n]+") do
      if id == block then
        return true
      end
    end
    block = nil
    return false
  end

  function terminal.open(command, env, config, focus)
    local exists = terminal.is_open()
    if exists == nil then
      vim.notify("Rex: unable to check the existing " .. label .. " pane", vim.log.levels.ERROR)
      return
    elseif exists then
      if focus ~= false then
        run({ "focus", block })
      end
      return
    end
    config = config or {}
    local args = {
      "split",
      "-b",
      origin,
      "--split=" .. (config.split_side or "right"),
      "--ratio",
      tostring(math.floor((config.split_width_percentage or 0.35) * 100)),
      "--cwd",
      config.cwd or vim.fn.getcwd(),
      "--label",
      label,
      "--interactive",
      "--focus=" .. tostring(focus ~= false),
      "--json",
      "--",
      "env",
    }
    for key, value in pairs(env or {}) do
      if not key:match("^[%a_][%w_]*$") then
        vim.notify("Rex: invalid environment variable name", vim.log.levels.ERROR)
        return
      end
      table.insert(args, key .. "=" .. tostring(value))
    end
    -- The plugin supplies a shell command, including optional user arguments.
    -- Pass it as one argv element; never interpolate it or cwd into the Rex CLI.
    vim.list_extend(args, { "sh", "-c", command })
    local result = run(args, true)
    block = result and result.block_ids and result.block_ids[1] or nil
    if result and not block then
      vim.notify("Rex did not return a new block ID", vim.log.levels.ERROR)
    end
  end

  function terminal.close()
    if block and run({ "block", "close", block }) then
      block = nil
    end
  end

  return terminal
end

function M.claude_provider()
  local terminal = M.new("claude")
  local provider = {
    setup = function() end,
    open = terminal.open,
    close = terminal.close,
    get_active_bufnr = function()
      return nil
    end, -- External pane, not an Nvim buffer.
    is_available = M.is_available,
  }
  -- Rex has no pane hide/show operation. Reuse and focus instead of killing a
  -- live Claude conversation on toggle; close is always an explicit operation.
  provider.simple_toggle = terminal.open
  provider.focus_toggle = terminal.open
  vim.api.nvim_create_user_command("RexClaudeClose", terminal.close, { desc = "Close this Neovim's Claude pane" })
  return provider
end

return M

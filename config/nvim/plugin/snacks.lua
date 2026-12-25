-- Snacks.nvim configuration
local ok, snacks = pcall(require, "snacks")
if not ok then
  return
end

-- Rex 1.0.1+ answers the Kitty graphics query, but is not in Snacks' terminal
-- name allowlist. Its documented no-placeholder protocol mode is compatible;
-- keep TERM/TERM_PROGRAM intact and allow an explicit user override.
if vim.env.REX_BLOCK and vim.env.REX_BLOCK ~= "" and not vim.env.SNACKS_WEZTERM then
  vim.env.SNACKS_WEZTERM = "1"
end

-- Runtime packages may provide only a versioned SQLite soname (Linux), or a
-- keg-only Homebrew library. Resolve it without requiring development symlinks.
local sqlite_path
local ffi_ok, ffi = pcall(require, "ffi")
if ffi_ok then
  local candidates = { "sqlite3", "libsqlite3.so.0", "/usr/lib/libsqlite3.dylib" }
  if vim.env.HOMEBREW_PREFIX then
    candidates[#candidates + 1] = vim.env.HOMEBREW_PREFIX .. "/opt/sqlite/lib/libsqlite3.dylib"
  end
  for _, path in ipairs(candidates) do
    if pcall(ffi.load, path) then
      sqlite_path = path
      break
    end
  end
end

snacks.setup({
  -- Enable bigfile for large file handling
  bigfile = { enabled = true },

  -- Enable quickfile for fast file operations
  quickfile = { enabled = true },

  -- Enable words for word highlighting
  words = { enabled = true },

  -- Configure terminal
  terminal = {
    enabled = true,
  },

  -- Configure toggle
  toggle = {
    enabled = true,
  },

  -- Configure scope for better indentation
  scope = {
    enabled = true,
  },

  -- Configure scroll for smooth scrolling
  scroll = {
    enabled = true,
  },

  -- Configure statuscolumn
  statuscolumn = {
    enabled = true,
  },

  -- Keep existing Startify/Neo-tree; enable the optional tools provisioned by Pets.
  dashboard = { enabled = false },
  explorer = { enabled = false },
  image = { enabled = true },
  input = { enabled = true },
  lazygit = { enabled = true },
  notifier = { enabled = true },
  picker = { enabled = true, db = { sqlite3_path = sqlite_path } },
})

local utils = require("utils")
local set = vim.opt
local fn = vim.fn
local map = utils.map

vim.g.mapleader = " " -- Set before plugins register their own mappings.
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.tmux_navigator_no_mappings = 1 -- Shared mappings live in plugin/navigation.lua.
-- Neovim handles detection; Polyglot's legacy <afile> hooks fail on unnamed
-- startup buffers. Keep its language syntax without duplicate detection.
vim.g.polyglot_disabled = { "ftdetect", "autoindent" }

require("providers")
require("filetype_detect")
require("plugins")

set.winborder = "rounded"

-- Load a project's own .nvim.lua / .nvimrc / .exrc when it ships one. Neovim
-- prompts once per file and remembers the answer, so an untrusted repo cannot
-- execute code silently.
set.exrc = true

-- On by default; set explicitly because an in-repo .editorconfig is expected to
-- override the indent defaults below. It applies after ftplugin/indent scripts.
vim.g.editorconfig = true

-- Modern Neovim always supports filetypes, syntax and UTF-8.
vim.cmd([[filetype plugin indent on]])
if not vim.g.syntax_on then
  vim.cmd([[syntax enable]])
end
if not pcall(vim.cmd.colorscheme, "monokai") then
  set.background = "dark"
end

-- The all-important default indent settings; filetypes to tweak
set.autoindent = true -- Use indent of previous line on new lines
set.expandtab = true -- Use spaces instead of tabs
set.shiftwidth = 2 -- Indent with two spaces
set.softtabstop = 2 -- Insert two spaces with tab key
set.smartindent = true -- Enable smart-indent
set.smarttab = true -- Enable smart-tabs
set.tabstop = 2
set.cindent = true
set.backspace = { "indent", "eol", "start" } -- Let me backspace over pretty much anything
set.clipboard = { "unnamed", "unnamedplus" } -- use the system clipboard
set.breakindent = true -- Indent wrapped lines
set.confirm = true -- Give me a prompt instead of just rejecting risky :write, :saveas
set.comments = "" -- Clear default 'comments' value, let the filetype handle it

-- Add completion options
set.completeopt:append({
  "noinsert",
  "longest", -- Insert longest common substring
  "menuone", -- Show the menu even if only one match
  "noselect", -- Show the menu even if only one match
})

-- Fold based on indent, but only when I ask
set.foldlevelstart = 99
set.foldenable = false
set.foldcolumn = "1"
set.foldlevel = 0
set.foldmethod = "expr"
set.foldexpr = "v:lua.vim.treesitter.foldexpr()"

-- Delete comment leaders when joining lines, if supported
set.formatoptions:append({ "j" })

-- Prefer ripgrep; keep Neovim's platform default when it is unavailable.
if fn.executable("rg") == 1 then
  set.grepprg = "rg --vimgrep --smart-case"
  set.grepformat = "%f:%l:%c:%m"
end

-- Allow buffers to have changes without being displayed
set.hidden = true

-- Keep much more command and search history
set.history = 2000

-- Highlight completed searches; clear on reload
set.hlsearch = true
vim.cmd.nohlsearch()

set.include = "" -- Don't assume I'm editing C; let the filetype set this
set.incsearch = true -- Show search matches as I type my pattern
set.joinspaces = false -- Don't join lines with two spaces at the end of sentences
set.lazyredraw = true -- Don't redraw the screen during batch execution
set.linebreak = true -- Break lines at word boundaries

-- Show row and column ruler information
set.ruler = true
set.colorcolumn = "120"

-- Options for file search with gf/:find
set.path:remove({ "/usr/include" }) -- Let the C/C++ filetypes set that
set.path:append({ "**" }) -- Search current directory's whole tree

-- Prefix wrapped rows with three dots
set.showbreak = "..."

-- New windows go below or to the right of a split
set.splitbelow = true
set.splitright = true

-- Bound leader-map and terminal-key waits instead of waiting indefinitely.
set.timeout = true
set.ttimeout = true
set.timeoutlen = 1000
set.ttimeoutlen = 50

-- Keep persistent undo files.
set.undofile = true

-- Number of undo levels
set.undolevels = 1000

-- Wildmenu settings; see also plugin/wildignore.vim
set.wildmenu = true -- Use wildmenu
set.wildignorecase = true -- Case insensitive, if supported

-- Let me move beyond buffer text in visual block mode
set.virtualedit:append({ "block" })

set.diffopt = "filler,iwhite"
set.fileencoding = "utf-8"
set.fillchars:append({ stl = " ", stlnc = " " })
set.ignorecase = true -- Always case-insensitive
set.laststatus = 2
set.list = true
set.listchars = { tab = "❯ ", trail = "⋅", extends = "❯", precedes = "❮" }
set.errorbells = false
set.number = true -- Show line numbers
set.omnifunc = "syntaxcomplete#Complete"
set.scrolloff = 1
set.showcmd = true
set.showmatch = true -- Highlight matching brace
set.smartcase = true -- Enable smart-case search
set.visualbell = true -- Use visual bell (no beeping)

-- Delete Selected word from whole file
map({ "n", "<Leader>sr", ":%s/<C-r><C-w>//g<Left><Left>" }) -- Keep the search prefix free for <leader>st.
-- \R reloads ~/.vimrc
map({ "n", "<Bslash>R", ":<C-U>source $MYVIMRC<CR>" })
-- \DEL deletes the current buffer
map({ "n", "<Bslash><Delete>", ":bdelete<CR>" })
-- \INS edits a new buffer
map({ "n", "<Bslash><Insert>", ":<C-U>enew<CR>" })
-- \/ types :vimgrep for me ready to enter a search pattern
map({ "n", "<Bslash>/", ":<C-U>vimgrep /c/ **<S-Left><S-Left><Right>" })

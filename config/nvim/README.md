# Neovim

A Neovim 0.12+ configuration with Monokai, language tooling, completion,
format-on-save, Git integration, fuzzy search and terminal-based coding agents.
Pets links this directory to `~/.config/nvim`.

## Configuration layout

| Path                                                     | Purpose                                                         |
| -------------------------------------------------------- | --------------------------------------------------------------- |
| `init.lua`                                               | Editor options, leader, core mappings and module loading        |
| `lua/plugins.lua`, `nvim-pack-lock.json`                 | Built-in `vim.pack` specifications and pinned revisions         |
| `lua/project.lua`, `plugin/local_tools.lua`              | Project-local, mise and global executable resolution            |
| `lua/providers.lua`                                      | Python/Node remote-plugin hosts and executable lookup           |
| `plugin/`                                                | Language tooling, Git, completion, UI and startup configuration |
| `ftplugin/`, `after/ftplugin/`                           | Filetype-specific editing commands and settings                 |
| `indent/`, `after/indent/`, `after/syntax/`, `compiler/` | Language indentation, syntax and compiler support               |
| `lua/autoload/`, `autoload/`                             | Editing helpers loaded by their commands                        |
| `spell/`                                                 | Spell dictionaries                                              |
| `.stylua.toml`, `selene.toml`, `vim.yml`                 | Lua formatting and lint settings                                |

Core editing uses two-space indentation, line numbers, a 120-column guide,
persistent undo and system clipboard registers. New splits open below/right.
Tree-sitter folding is available on demand. EditorConfig and trusted project
`.nvim.lua`/`.nvimrc` configuration provide project-specific settings.

## Provisioning and plugins

Use Pets 0.7.3+ from the repository root:

```sh
pets sync
```

Pets installs the declared native/Cargo/npm/Go dependencies, including
`tree-sitter-cli`, fzf, lazygit, SQLite, image/LaTeX utilities and the
Node/Claude/Mermaid CLIs. `.pets.toml` provisions Python 3.12 with `pynvim` at
`$XDG_DATA_HOME/nvim/python-provider`, using `~/.local/share/` by default. The
Mermaid post-hook installs its matching browser.

`vim.pack` loads core plugins at startup and language plugins on their
configured filetypes. To update:

1. Run `:lua vim.pack.update()` or Startify's `up` action.
2. Review the confirmation buffer and run `:write` to apply.
3. Restart Neovim.

Mason provisions the configured language servers, linters and formatters,
including ty, proselint and Vint. Its Python environments include
`setuptools<81`. `:Mason` displays installation status.

Configured Tree-sitter parsers install automatically when the CLI, C compiler,
`tar` and `curl` are available. `:TSInstall` and `:TSUpdate` provide manual
installation/update commands.

## Language tooling and formatting

LSP mappings are buffer-scoped:

| Mapping                              | Action                                                     |
| ------------------------------------ | ---------------------------------------------------------- |
| `gd`, `gD`, `gi`, `gr`, `K`          | Definition, declaration, implementation, references, hover |
| `<leader>k`                          | Signature help                                             |
| `<leader>rn`, `<leader>ca`           | Rename and code actions                                    |
| `<leader>e`, `[d`, `]d`, `<leader>q` | Diagnostics, navigation and location list                  |
| `<leader>f`                          | LSP formatting when supported                              |
| `<leader>sr`                         | Replace the current word                                   |

Conform formats on save. Formatters include StyLua, Ruff, Prettier/ESLint,
Stylelint, rustfmt, shfmt, Go formatting tools, yamlfmt, Tombi and OpenTofu.
Repository configuration selects applicable tools, and project executables are
resolved before mise/global copies.

- `:Format` or a ranged `:Format` formats explicitly.
- `:FormatDisable` disables automatic formatting globally; `!` limits it to the
  current buffer.
- `:FormatEnable` enables automatic formatting.
- `:LocalTools [TOOL]` reports executable resolution; `:LocalTools refresh`
  clears lookup caches.

Completion combines nvim-cmp, LSP, paths, snippets, buffers, Copilot and
self-hosted Tabby. Filetype settings also provide compiler commands, Perl
editing/version helpers, Make targets, prose/spelling helpers and diff tools.
New shebang scripts receive executable-file support.

## Search, Git and UI

- `Ctrl+N` toggles Neo-tree; `<leader>st` opens Startify.
- `:Telescope` and `:FzfLua` expose fuzzy-search pickers.
- Fugitive, Gitsigns and gitv provide Git operations, signs and history views.
- Airline supplies status lines; Which-key and mini.icons supply key help/icons.
- Snacks configures large/quick file handling, scope/word highlighting,
  scrolling, status columns, notifications, terminal windows, images and
  lazygit.

## Terminal and agent controls

`Ctrl+H/J/K/L` traverses editor splits and adjacent terminal panes in normal and
terminal modes. fzf retains its terminal controls. tmux takes precedence when
nested inside Rex; standalone Neovim uses its own windows.
`:TerminalNavigateLeft/Down/Up/Right` expose the same navigation commands.

| Mapping                    | Command                                        | Action                         |
| -------------------------- | ---------------------------------------------- | ------------------------------ |
| `<leader>ap`               | `:Pi`                                          | Open/focus Pi                  |
| `<leader>ac`               | `:Codex`                                       | Open/focus Codex               |
| `<leader>aa`, `<leader>af` | `:ClaudeCode`, `:ClaudeCodeFocus`              | Toggle/focus Claude            |
| `<leader>as`, `<leader>ab` | `:ClaudeCodeSend`, `:ClaudeCodeAdd`            | Send a selection/add a buffer  |
| `<leader>ay`, `<leader>an` | `:ClaudeCodeDiffAccept`, `:ClaudeCodeDiffDeny` | Accept/deny a diff             |
|                            | `:PiClose`, `:CodexClose`, `:RexClaudeClose`   | End the editor's agent process |

Pi/Codex commands accept CLI arguments and reuse their existing pane. Their 35%
right-hand terminals use Rex, tmux or Snacks. Claude uses its dedicated provider
and IDE environment. In Rex, Claude's toggle opens/focuses the pane; closing is
explicit. Agent authentication is configured separately.

Rex integration uses `REX_BLOCK` and full pane IDs. OSC52 copies reach the
client clipboard on remote hosts; local macOS uses its native clipboard. Use
Rex's paste shortcut for new client clipboard text. Focus events reload
externally edited unmodified buffers. Rex image rendering uses the compatible
no-placeholder mode; inline rendering requires a suitable terminal.

## Diagnostics and tests

Run `:checkhealth` in the actual terminal for provider, plugin and terminal
checks. Health reports include optional dependencies and capabilities.

```sh
npm test
npm run test:integration
npm run lint
npm run format
```

See [tests/README.md](../../tests/README.md) for the suite's prerequisites,
coverage and formatting scope.

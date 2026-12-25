# Configuration checks

Regression tests, startup checks, formatting and linting for the repository's
current shell, editor and application configuration.

## Run

Use Zsh, Git, jq, Node 20+ and Neovim 0.12+ with built-in `vim.pack`:

```sh
npm test
# equivalent:
zsh -df tests/run.zsh
```

The default runner uses temporary fixtures, isolated Neovim XDG directories,
`-u NONE` and stubbed plugin/process boundaries. It requires no installed Neovim
plugins or npm packages and uses no network. Each suite must complete
successfully and emit its PASS marker. A portable wall-clock guard terminates
hung processes.

## Coverage

| Suite                 | Current behavior checked                                                                                             |
| --------------------- | -------------------------------------------------------------------------------------------------------------------- |
| Syntax                | Zsh configuration/test scripts and compilation of Neovim/Rex/test Lua                                                |
| `shell.zsh`           | PATH/fpath, mise/uv, system Go, completion, project-local OpenTofu, workspaces and startup cache/profile handling    |
| `shell_helpers.zsh`   | Terminal titles, binary file output, encryption safety, network/disk helpers and fallback prompt                     |
| `nvim_config.lua`     | Editor setup/reload, leader, formatting defaults, filetypes, tool declarations, Neo-tree and parser/build hooks      |
| `nvim_lsp.lua`        | Mason tools, completion sources, local server commands, buffer mappings/highlights and formatting controls           |
| `nvim_rex.lua`        | Pane lifecycle, process failures, split/terminal navigation, clipboard paths and external-edit handling              |
| `agent_terminal.lua`  | Pi/Codex commands and providers, Claude setup and Copilot completion                                                 |
| `providers.lua`       | Dedicated Python host and direct/mise executable resolution                                                          |
| `agent_worktrees.zsh` | Pi/Claude/Codex worktree launchers, shared setup, local dependency installs, synthetic paths and checkout protection |
| `weechat.test.mjs`    | Committee command callback and asynchronous JSON response handling                                                   |

## Startup integration

After provisioning the machine and installing the configured plugins:

```sh
npm run test:integration
# equivalent:
zsh -df tests/run.zsh --integration
```

Integration runs the real Neovim configuration for no-file startup, a Lua file
and Neo-tree's buffers source. It waits through `VimEnter`, captures errors and
checks required commands and completion markers.

These runs use the real Neovim data/state and normal parser/tool provisioning,
so they can download or build configured dependencies. They do not approve
plugin updates. Agent TUIs, authentication and remote-client permissions are
outside these checks.

## Formatting and lint

```sh
npm run lint    # check formatting and lint without rewriting
npm run format  # format supported owned files and run the same lint checks
```

The lint runner uses repository npm dependencies and editor tools available
through Mason/Pets:

- StyLua/Selene for Lua; shfmt/Zsh/ShellCheck for shell.
- Prettier/ESLint and TypeScript for JavaScript configuration.
- Stylelint, Markdownlint, Tombi, Ruff, ty and Vint.
- Neovim's indent scripts for Vimscript/XML.
- UTF-8/LF/newline and applicable INI checks for custom text configurations.

Generated JSON is syntax-checked. Binary assets and vendored themes, scripts,
skills and agent definitions are excluded. Custom application semantics are not
validated by a generic formatter.

`test_config_text.py` exercises the custom text validator through Python's
standard unittest runner; the lint command runs it automatically.

## Health and platform checks

Run `:checkhealth` in the actual terminal for providers, plugins and terminal
capabilities. `nvim_health.lua` supports automated post-startup report capture.

Run integration checks on each supported machine. Local fixtures exercise
portable code paths, but cannot establish a remote terminal's graphics/focus/
clipboard permissions or service authentication.

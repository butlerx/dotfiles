# Configuration checks

Regression tests, startup checks, formatting and linting for the repository's
current shell, editor and application configuration.

## Setup and run

[`.mise.toml`](../.mise.toml) selects Node 24.24.0, prek 0.5.10, Tombi 1.11.2,
yamlfmt 0.21.0 and ShellCheck 0.11.0. Pets provisions remaining editor tools and
repository npm dependencies. Tests also require Zsh, Git, jq, Python 3.11+ and
Neovim 0.12+ with built-in `vim.pack`.

```sh
mise trust .mise.toml
mise install
pets sync
mise run check                 # prek checks plus parallel unit tests
mise run test                  # all isolated unit suites
mise run test:unit:nvim-config  # one suite
mise run --jobs 8 test          # choose concurrency
mise tasks deps test           # inspect the graph
```

`test` is a depends-only aggregate over `test:unit:*`. Mise schedules the
individual task files in parallel and propagates failures. The npm scripts
delegate to the same tasks. `t`, `f`, `format:check` and `test-integration`
remain available as aliases.

## Task layout

```text
.mise/tasks/
  check/
    config-text       Text/INI validation and generated JSON syntax
    indentation       Vimscript/XML indentation
  test/
    unit/             One executable task file per regression suite
    startup/          Dedicated empty/file/buffers startup tasks
.mise/lib/tests.zsh   Shared isolation, deadlines and completion checks
```

Task files execute their suites directly and source the shared test library;
they do not invoke another mise task. The library is implementation support, not
an additional test target. One-command prek entry points and aggregate `depends`
definitions live in `.mise.toml`.

Each unit suite has its own temporary state. Neovim runs use isolated XDG
directories and `-u NONE`, with stubbed plugin/process boundaries. Unit tests
need no installed plugins or npm packages and use no network after tooling is
provisioned. A per-suite wall-clock guard and completion checks catch hung or
incomplete runs.

## Unit targets

| Target suffix (`test:unit:`) | Current behavior checked                                                   |
| ---------------------------- | -------------------------------------------------------------------------- |
| `timeout`                    | Portable process termination and timeout status                            |
| `zsh-syntax`                 | Shell, test, task and shared-library syntax                                |
| `lua-syntax`                 | Compilation of Neovim/Rex/test Lua                                         |
| `shell`                      | PATH/fpath, mise/uv, completion, project-local OpenTofu and startup caches |
| `shell-helpers`              | Titles, binary output, encryption safety and portable helpers              |
| `worktrees`                  | Pi/Claude/Codex worktree setup, local installs and checkout protection     |
| `prek`                       | Git hook installation, groups, commit rejection and task definitions       |
| `weechat`                    | Committee callbacks and asynchronous JSON response handling                |
| `nvim-config`                | Editor setup/reload, filetypes, tool declarations and parser hooks         |
| `nvim-lsp`                   | Mason tools, completion, server commands and formatting controls           |
| `nvim-rex`                   | Pane lifecycle, process failures, navigation and clipboard handling        |
| `agents`                     | Pi/Codex terminals, Claude setup and Copilot completion                    |
| `providers`                  | Dedicated Python host and executable resolution                            |
| `config-text`                | Python regression tests for text/INI validation                            |

## Startup integration

After provisioning the machine and installing configured plugins:

```sh
mise run test:integration
mise run test:startup:empty
```

`test:integration` depends on the parallel unit aggregate and the real startup
chain. Dedicated files define `test:startup:empty`, `test:startup:file` and
`test:startup:buffers`. These modes are sequenced by mise dependencies because
they share real plugin/provisioning state. They wait through `VimEnter`, capture
errors and check required commands and completion markers.

Startup checks use real Neovim data/state and normal parser/tool provisioning,
so they can download or build dependencies. They do not approve plugin updates.
Agent TUIs, authentication and remote-client permissions are outside these
checks.

## Lint, formatting and arguments

[`prek.toml`](../prek.toml) owns Rust-native hygiene/JSON/YAML checks,
SHA-pinned shared hooks and dedicated language-tool hooks. The first remote-hook
run can download managed environments. Its groups separate lint, formatting,
unit tests and startup integration.

```sh
mise run lint                   # lint group, without unit/startup tests
mise run format                 # explicit formatting group
mise run lint --dry-run          # list checks without executing them
mise run lint --verbose --show-diff
mise run check:config-text --help
mise run check:config-text --fix
mise run check:indentation --fix
```

Option-bearing tasks declare native mise `usage`/`#USAGE` specifications. Mise
provides argument parsing, help, completion and invalid-input checks.

| Task                | Purpose                                                                           |
| ------------------- | --------------------------------------------------------------------------------- |
| `check:config-text` | UTF-8/LF/final-newline normalization, INI-style parsing and generated JSON syntax |
| `check:indentation` | Neovim indentation for `vimrc` and XML plist files                                |

The two checks have separate prek check/format hooks. Generated lockfile JSON is
syntax-checked but never rewritten. The remaining language checks use
Prettier/ESLint/TypeScript, Stylelint, Markdownlint, StyLua/Selene,
shfmt/ShellCheck, Tombi, yamlfmt, Ruff, ty and Vint. YAML is formatted only by
yamlfmt, not Prettier.

Most language lint hooks check without rewriting. Shared hygiene/TOML/YAML hooks
can fix files and fail until changes are reviewed and staged. The explicit
format group never runs startup integration and may return nonzero when a hook
changes files. Vendored content, binary assets and generated lockfiles are
excluded. Custom application semantics are not validated by a generic tool.

## Git hooks (opt-in)

```sh
mise run hooks                  # install pre-commit and commit-msg hooks
mise run hooks --help
mise exec -- prek uninstall      # remove installed prek hooks
```

The commit-message hook enforces Conventional Commits. Hook installation is an
explicit action, not a directory-entry or Pets-sync action. `--force` explicitly
overwrites existing hooks; normal installation does not request that behavior.

## Health and platform checks

Run `:checkhealth` in the actual terminal for providers, plugins and terminal
capabilities. `nvim_health.lua` supports post-startup report capture.

Run startup checks on each supported machine. Local fixtures exercise portable
code paths, but cannot establish a remote terminal's graphics/focus/clipboard
permissions or service authentication.

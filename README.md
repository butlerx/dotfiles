# Dotfiles

Home-directory configuration for Linux, macOS and Synology DSM, deployed with
[pets-configurator](https://github.com/butlerx/pets-configurator).

The repository configures Zsh, Neovim/Vim, Rex/Ghostty/tmux, Git and SSH, AI
coding agents, Firefox, WeeChat, Linux desktop sessions and Home Assistant.

## Install and sync

Use Pets 0.7.4+ with Cargo, Node/npm, Go and uv available on PATH. Native
package installation may require administrator access. On Synology DSM, use the
[small NAS profile](dsm/README.md) and static release binary instead of syncing
the repository root.

```sh
cargo install pets-configurator
cd ~/.dotfiles
pets --dry-run sync
pets sync
```

Useful inspection commands:

```sh
pets list
pets --check sync
```

`.pets.toml` configures repository-wide resources:

- Git submodules for Powerlevel10k and tmux's plugin manager.
- Generated Zsh completion at `zsh-completions/_pets`.
- The npm toolchain described by `package.json` and `package-lock.json`.
- A uv-managed Python 3.12 environment with `pynvim` for Neovim.

File declarations also install native, Cargo, npm and Go dependencies.
`GOBIN=~/.local/bin` places Go tools beside uv executables.

## Deployment declarations

Source paths resemble `$HOME` without leading dots; the Pets declarations
specify the actual destinations and platform conditions.

| Declaration            | Purpose                                                                    |
| ---------------------- | -------------------------------------------------------------------------- |
| Inline `pets:` comment | Copy/symlink destination, packages, permissions, validation and post-hooks |
| Directory `.petsfile`  | Manage an entire directory                                                 |
| `<filename>.petsfile`  | Declare files whose format cannot contain comments                         |
| `.pets.toml`           | Repository resources and Python environments                               |

`when=os:linux`, `when=os:macos`, `when=os:dsm` and hostname conditions select
applicable resources. Files with multiple conditions require all of them to
match. DSM also matches Linux conditions; `dsm/` is a separate profile so NAS
syncs do not provision desktop services or the workstation toolchain.

## Configuration map

| Area           | Sources                                                                                                    | Function                                                                                        |
| -------------- | ---------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| Shell          | `zshrc`, `zsh.d/`, `zsh-completions/`                                                                      | Vi editing, completion, Powerlevel10k, runtime environments, Git/worktree and container helpers |
| Editors        | `config/nvim/`, `vimrc`                                                                                    | Language tooling, completion, formatting, Git integration and terminal/agent navigation         |
| Terminals      | `config/rex/`, `config/ghostty/`, `tmux.conf`, `tmux/`                                                     | Keybindings, themes, pane/tab navigation and status/session support                             |
| Git/SSH        | `gitconfig`, `gitignore`, `ssh/config`                                                                     | Signed commits, aliases, worktrees, credentials and connection settings                         |
| Code style     | `eslint.config.mjs`, `prettierrc.mjs`, `tombi.toml`, `yamlfmt.yaml`, `flake8`                              | Shared JavaScript/TypeScript, TOML, YAML and Python settings                                    |
| Agents         | `pi/agent/`, `pi-lens/`                                                                                    | Agent settings, extensions, tools, MCP connections and language intelligence                    |
| Browser        | `mozilla/firefox/butlerx.default/`                                                                         | Firefox startup preferences and profile stylesheets                                             |
| Chat           | `weechat/`                                                                                                 | WeeChat layout, servers, relay, aliases and scripts                                             |
| Linux desktop  | `config/i3/`, `config/picom/`, `config/polybar/`, `config/rofi/`, `config/autorandr/`, `config/autostart/` | Window management, display profiles, panels, launchers and session services                     |
| Home Assistant | `config/homeassistant/`, `local/share/homeassistant/`                                                      | Home Assistant and Matter services on artemis                                                   |

Detailed documentation:

- [Zsh](zsh.d/README.md)
- [Neovim](config/nvim/README.md)
- [Pi](pi/README.md)
- [Firefox](mozilla/README.md)
- [WeeChat](weechat/README.md)
- [Checks](tests/README.md)

## Terminal configuration

Ghostty and Rex use Monokai Soda; tmux uses Monokai-style status colors. tmux
and Rex use `Ctrl+A` as their command prefix and provide pane
splitting/navigation, copy mode and session controls.

Rex creates home-directory tabs with `Cmd+T`, `Ctrl+A c` and the named-tab
`Ctrl+A Shift+C` action. Its Lua watcher maintains tab numbering and
previous-tab state:

```sh
rex do ~/.config/rex/renumber.lua --all
rex config reload
```

On macOS, the managed launch agent runs the watcher. `appearance.sh` applies Rex
font, tab, transparency and light/dark-theme preferences:

```sh
sh ~/.config/rex/appearance.sh --check
sh ~/.config/rex/appearance.sh
```

The **Sync Theme from Ghostty** palette action imports the configured theme into
the Rex client. It needs `jq`, the Rex CLI and a running local Mac client with
Remote Control enabled. Install Hack Nerd Font Mono for the configured Rex font.
Launch-agent paths are machine-specific.

Ghostty configures 13.5-point text, 80% background opacity and minimal window
chrome. tmux provides a status line with user/host, CPU, memory, uptime and
clock information, plus persistent sessions and clipboard support.

## Platform and machine settings

Linux desktop resources include X settings, GTK themes/fonts, display profiles,
gestures and a user SSH-agent service. `xinitrc` selects XFCE by default and
also supports i3. i3 uses Super-based terminal, application and SSH launchers.
Display outputs, wallpaper paths, network interfaces, power/backlight devices
and autostart commands must match the machine.

Home Assistant resources apply to Linux hostname `artemis`. They copy the
Compose and application configuration into `$HOME`, run Home Assistant and
Matter Server with host networking, and retain persistent state under
`~/.local/share/`. The UI is `http://artemis:8123`; Matter uses
`ws://localhost:5580/ws`. Docker and the locally included configuration files
are required.

SSH includes local connection fragments; signing keys, service credentials,
agent authentication, relay certificates and client permissions are configured
on each machine.

## Git and SSH

Git configures signed commits, rebase pulls, fetch pruning, `main`
initialization, rerere and Delta paging with `zdiff3` conflicts. Aliases provide
history summaries, PR checkout, branch editing/cleanup and worktree operations.
Configure the signing key and Git LFS locally; GitHub credential helpers use the
`gh` path in `gitconfig`.

SSH reads its configured OrbStack/local fragments before the shared forwarding,
key-addition and keepalive defaults. Host fragments and credentials belong to
the machine's SSH configuration.

## Shared tooling and checks

The shared ESLint configuration uses ESLint 10, typescript-eslint 8 and
import-x. Its dependencies are installed in this repository so the config can
resolve its plugins. Prettier, Tombi, yamlfmt and Flake8 provide additional
formatting/lint settings.

[`.mise.toml`](.mise.toml) selects tools/environment and defines single-command
tasks and test dependencies. Executable [`.mise/tasks/`](.mise/tasks/) files
organize dedicated suites under `test/unit/`, real startup checks under
`test/startup/`, and explicit validators under `check/`. Task bodies execute
suites directly, with shared support in
[`.mise/lib/tests.zsh`](.mise/lib/tests.zsh). [`prek.toml`](prek.toml) owns
native hygiene checks and dedicated language-tool hooks. Pets provides remaining
editor tools and repository npm dependencies.

```sh
mise trust .mise.toml
mise install
mise run check  # shared hooks, repository lint and parallel unit tests
mise run test:unit:nvim-config  # run an individual suite
mise run --jobs 8 test          # set unit-suite concurrency
mise run test:integration       # units plus optional real startup checks
mise run format
```

`mise run hooks` explicitly installs pre-commit and Conventional Commits
commit-message hooks; installation is not automatic. `mise run lint` selects
only lint hooks, while `mise run format` selects explicit formatting hooks;
neither runs startup integration. Shared formatter hooks can fix files. npm
scripts delegate to the same mise tasks.

`test` depends on separate `test:unit:*` targets, which mise runs in parallel.
Each suite has isolated fixtures and a deadline. Optional startup modes are
sequenced to protect shared Neovim provisioning state. `check:config-text` and
`check:indentation` expose native mise `--fix` flags; lint/format commands
operate on supported owned files. See [tests/README.md](tests/README.md) for
prerequisites and coverage.

# Zsh configuration

Interactive Zsh configuration with vi editing, shared history, completion,
Powerlevel10k, terminal titles and development helpers.

Pets links `zshrc` to `~/.zshrc`, this directory to `~/.zsh.d`, and completions
to `~/.zsh-completions`. Startup sources `~/.dotfiles/zsh.d/*.zsh` in filename
order, following optional `.zprofile` setup and completion initialization.

## Modules

| File                            | Function                                                         |
| ------------------------------- | ---------------------------------------------------------------- |
| `01-checks.zsh`                 | Platform and available-package-manager flags                     |
| `02-setopt.zsh`                 | Directory, history, completion, correction and prompt options    |
| `03-history.zsh`                | Persistent/shared history settings                               |
| `04-colors.zsh`                 | Terminal and listing colors                                      |
| `05-environment.zsh`            | PATH, editor/pager, tool environments and mise/direnv hooks      |
| `06-completion.zsh`             | Completion styles, uv and OpenTofu completion                    |
| `07-bindkeys.zsh`               | Vi bindings and control-key navigation/history search            |
| `08-aliases.zsh`                | Directory, Git, command and platform shortcuts                   |
| `09-functions.zsh`              | Archive, navigation, system, text, encryption and lookup helpers |
| `10-docker-functions.zsh`       | Interactive containers and containerized development tools       |
| `11-git-worktree-functions.zsh` | Worktree creation, environment setup and execution               |
| `12-git-flow-completion.zsh`    | Git-flow completion                                              |
| `13-p10k.zsh`                   | Powerlevel10k segments and appearance                            |
| `14-prompt.zsh`                 | Theme loading and fallback prompt                                |
| `15-hooks.zsh`                  | Named terminal-title hooks                                       |

## Environment and completion

- Neovim is the editor; bat is the pager.
- `~/.local/bin`, Cargo tools, system Go and the Go workspace tools are on PATH.
- `GOPATH=~/go` and `GOBIN=~/.local/bin` retain the workspace while placing Go
  executables beside uv tools.
- mise activates configured runtime versions, including Node version files.
- direnv integrates project environment files when available.
- Completion includes repository, Docker and Homebrew directories; `fpath` and
  PATH entries are unique across repeated sourcing.
- Completion dumps are reused for 24 hours before rechecking definitions.
- uv uses its generated completion. OpenTofu completion resolves the currently
  available executable when invoked, including after changing projects.

## Keys and shortcuts

Vi editing is enabled. `Ctrl+R` searches history, `Ctrl+A/E` move to line
boundaries, `Ctrl+K` kills the line and `Ctrl+B/F` move backward/forward.

| Command                                          | Function                                             |
| ------------------------------------------------ | ---------------------------------------------------- |
| `sz`                                             | Reload `~/.zshrc`                                    |
| `..`, `...`, `....`, `bk`, `cdg`                 | Parent, previous and repository directory navigation |
| `s`, `i`                                         | Save and restore a directory                         |
| `ex FILE`                                        | Extract an archive                                   |
| `myip`, `diskUsed [PATH]`                        | Network interfaces and filesystem utilization        |
| `ga`, `gs`, `gd`, `gcb`, `gpu`                   | Git add/status/diff/new branch/pull shortcuts        |
| `tf`                                             | Run OpenTofu                                         |
| `encrypt`, `decrypt`, `gpgEncrypt`, `gpgDecrypt` | Keybase/GPG file operations                          |
| `weather`, `givedef`, dictionary/search helpers  | External information lookups                         |

`ls` uses eza, `cat` uses bat and interactive `rm` prompts. Data-processing
helpers explicitly select plain file-reading commands. Encryption helpers remove
plaintext only after successful output is produced.

## Worktrees and containers

`gwt` manages sibling worktrees at `<checkout>.worktrees/<branch-slug>`:

```sh
gwt add BRANCH [BASE]
gwt cd [BRANCH]
gwt list
gwt status
gwt run BRANCH COMMAND ...
gwt agent BRANCH [BASE]
gwt pi BRANCH [BASE] [-- CLI_ARGS...]
gwt claude BRANCH [BASE] [-- CLI_ARGS...]
gwt codex BRANCH [BASE] [-- CLI_ARGS...]
gwt rm BRANCH
gwt clean
```

Worktree setup handles environment files, direnv, shared dependencies,
worktree-local uv/Node installs and Cargo targets. `gwt agent` prepares a
worktree and prints its path for an agent launcher. The Pi/Claude/Codex
launchers reuse the branch worktree and apply its direnv/mise environment. Dirty
worktrees are protected by cleanup checks. OpenCode launch helpers are available
as `gwt oc` and `gwt oc-run` when that CLI is installed.

`docker-tty` runs an ephemeral interactive container with the current checkout
at `/app` and the host user's IDs. Additional wrappers expose containerized Node
commands, Maven, Compose, Hadolint and other development tools. Each helper
needs the CLI or image it invokes.

## Prompt and terminal

Powerlevel10k is sourced from `powerlevel9k/` in the repository. Segments show
Git/worktree state, command status/time, background jobs, environment/tool
versions, Kubernetes, AWS, OpenTofu workspaces and network context. A fallback
prompt supplies directory, Git and virtualenv information.

Named `precmd`/`preexec` hooks update terminal titles and coexist with other
hooks. Titles strip control characters and emit only to a terminal.

## Checks

```sh
npm test
npm run lint
npm run format
```

See [tests/README.md](../tests/README.md) for the shell and repository checks.

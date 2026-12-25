# Pi configuration

Settings, extensions, agent definitions, skills, themes and MCP connections for
[Pi](https://www.npmjs.com/package/@earendil-works/pi-coding-agent). Pets
installs the Pi CLI and deploys selected entries under `~/.pi/agent`.

## Managed files

| Source                                             | Destination                                              |
| -------------------------------------------------- | -------------------------------------------------------- |
| `agent/settings.json`                              | `~/.pi/agent/settings.json`                              |
| `agent/settings-extensions.json`                   | `~/.pi/agent/settings-extensions.json`                   |
| `agent/mcp.json`                                   | `~/.pi/agent/mcp-adapter.json`                           |
| `agent/AGENTS.md`                                  | `~/.pi/agent/AGENTS.md`                                  |
| `agent/agents/`                                    | `~/.pi/agent/agents`                                     |
| `agent/skills/`                                    | `~/.pi/agent/skills`                                     |
| `agent/themes/`                                    | `~/.pi/agent/themes`                                     |
| `agent/extensions/subagent/config.json`            | `~/.pi/agent/extensions/subagent/config.json`            |
| `agent/extensions/subagent/gwt-worktree-setup.zsh` | `~/.pi/agent/extensions/subagent/gwt-worktree-setup.zsh` |

Sidecars declare the individual JSON/Markdown files; directory `.petsfile`
entries declare agents, skills and themes. Authentication, sessions and
installation caches stay in the local Pi directory.

## Agent behavior

`settings.json` selects GitHub Copilot's `gpt-6.1-sol`, `xhigh` thinking and the
**Monokai Pro (CE)** theme. Its package list configures:

- Language/code intelligence, context management and web access.
- Subagents, worktrees, planning, review, questions and task tracking.
- Memory, experiment loops and long-running execution.
- Interactive terminals, paste handling, usage indicators and update tools.

`settings-extensions.json` contains extension-specific preferences. Agent
instructions live in `AGENTS.md`; named agent definitions, skills and themes are
kept in their corresponding directories. Extension operations can update these
managed files.

## MCP and language intelligence

The MCP adapter uses `mcp-adapter.json`. Sentry, Datadog, Linear, incident.io
and Notion are enabled; GitHub, Slack and Excalidraw are configured as optional
connections. Authenticate each service on the machine where Pi runs.

The repository's [`pi-lens/config.json`](../pi-lens/config.json) deploys to
`~/.pi-lens/config.json` and selects `ty server` for Python intelligence.
Neovim's Mason tool list installs the ty executable; it must be available to the
agent's executable resolver.

## Subagent worktrees

For `pi-subagents` runs with `worktree: true`, global settings and
`extensions/subagent/config.json` select the same Zsh setup hook for native Pi
and Claude/Codex profiles. The allocator remains native; Pi owns creation,
resume and cleanup. Isolation is opt-in.

`gwt-worktree-setup.zsh` calls the shared `_gwt_setup_env`: it configures
direnv, links checkout credentials/dependencies and creates worktree-local
uv/Node installs when appropriate. It removes only a generated pre-link that
would prevent a local Node install, preserves tracked configuration, and reports
untracked helper paths separately from the agent's diff. The finite setup budget
is two minutes. Pets provisions Zsh, Git and `jq` for the hook.

For an interactive Pi CLI in a branch-based sibling worktree:

```sh
gwt pi feature/example
gwt pi feature/example main -- --resume
```

`gwt claude` and `gwt codex` use the same launcher and project environment.
These CLI worktrees are reusable; delegated worktrees follow the allocator's
lifecycle. The separate `Agent` extension has its own isolation implementation.

## Use

```sh
pets sync
pi
```

Configure provider/service authentication locally. Reload or start a new Pi
process after changing extension settings or package declarations.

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

`extensions/subagent/config.json` configures the worktree setup hook.
`gwt-worktree-setup.zsh` uses the repository's Git-worktree functions to prepare
environments and dependencies for subagent checkouts. It requires Zsh, Git and
`jq` and returns the prepared paths to the subagent extension.

## Use

```sh
pets sync
pi
```

Configure provider/service authentication locally. Reload or start a new Pi
process after changing extension settings or package declarations.

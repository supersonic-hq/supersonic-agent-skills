# Supersonic agent skills & portable plugin

Teach a coding agent to work in [Supersonic](https://gosupersonic.sh) over **Hosted Remote MCP** (`/mcp` or `/mcp/readonly`) or **`supersonic ... --json` CLI commands**: take a task from a role queue, leave a recoverable handoff, or organize a project without claiming anything.

**Already installed the skill, or just want to try Supersonic?** Run `supersonic agent setup` or follow [Connect your agent](CONNECT.md). No skill installation is required for the connection check.

## Fast setup with `@supersonic-hq/cli`

Configure your detected coding agents (Claude Code, Codex, Antigravity, Pi, OpenCode), install these official skills, and pin `.supersonic/config.json` (plus `.supersonic/.gitignore`) in one command:

```sh
supersonic agent setup
```

Pi defaults to **CLI + Skills mode** (zero always-on MCP schema tokens); OpenCode and Claude Code also support `--cli-only`. See [CONNECT.md](CONNECT.md) for manual remote MCP setup and `/mcp/readonly`.

## Install as a portable remote plugin (MCP + skills)

This repository is also packaged as a portable Agent Plugin (`plugin.json` + `mcp.json` + `skills/`), Antigravity Marketplace plugin (`.antigravity-plugin/plugin.json` + `mcp_config.json` + `skills/`), and Grok plugin (`.grok-plugin/plugin.json` + `.mcp.json` + `skills/`) pointing directly to Supersonic’s hosted Streamable HTTP MCP server (`https://gosupersonic.sh/mcp`) with OAuth 2.1.

### Codex desktop app & CLI

Add the Supersonic marketplace and install the plugin from the Plugins Directory:

```sh
codex plugin marketplace add supersonic-hq/supersonic-agent-skills
```

### Antigravity

Install the `supersonic` plugin from the Antigravity Marketplace (`.antigravity-plugin/plugin.json`) or add this repository as a plugin source, then sign in via OAuth when prompted.

### Grok Build & Grok Bot

Install the `supersonic` plugin from the Grok Marketplace or add this repository as a plugin source in Grok Build (`grok`), then sign in via OAuth when prompted.

## Install the standalone skills

From the project where your agent works:

```sh
npx skills add supersonic-hq/supersonic-agent-skills --skill supersonic
```

For the optional, explicitly invoked project setup interview, also install:

```sh
npx skills add supersonic-hq/supersonic-agent-skills --skill supersonic-init
```

For an in-session worker that watches a role queue via real-time MCP Events, scheduled polling, or drain mode, install:

```sh
npx skills add supersonic-hq/supersonic-agent-skills --skill supersonic-worker
```

For approval-first, idempotent migrations from Linear MCP, Atlassian/Jira MCP, Notion MCP, or local exports into Supersonic, install:

```sh
npx skills add supersonic-hq/supersonic-agent-skills --skill supersonic-migrate
```

Choose your client and project scope when prompted. For manual installation, copy the entire [skills/supersonic](skills/supersonic) folder (including its references) to your client’s skills directory. Reload skills if needed.

Installation supplies instructions, **not access**. Next, [connect your agent](CONNECT.md) once over account-scoped OAuth, an account API key, or `supersonic login` (for CLI-only setups).

## Try it

- “Show the roles and eligible tasks on Content. Don’t claim anything.”
- “Take the next eligible reviewer task on Engineering. Read its checkpoint before starting.”
- [`/supersonic-worker`](skills/supersonic-worker/SKILL.md) — run an **in-session** worker watching one board’s role queue(s) via real-time **SEP-3415 MCP Events** (`task.claimable`, auto-preferred when supported by your MCP client), scheduled polling (`4m` default, board-aware backoff up to `60m`), or `drain` mode (also works over `supersonic ... --json` CLI). Supports `events`, `poll`, `drain`, `except <role>`, explicit role lists, and `parallel <N>` / `concurrency=<N>` with isolated workspaces. For local multi-worktree dispatch across multiple coding agents (detached headless workers logging to `.supersonic/runs/*.log` with on-demand interactive `a` takeover), use `supersonic tui --run` instead—it dispatches external agents that claim tasks themselves with their own credentials. See [Real-time MCP Events](CONNECT.md#real-time-mcp-events) for client flags such as `CLAUDE_CODE_EXPERIMENTAL_MCP_EVENTS=1`.
- [`/supersonic-migrate`](skills/supersonic-migrate/SKILL.md) — migrate epics/specs (nested Documents linked via `evidence_id`), active issues (parallel DAG batches via `create_tasks` with `ref`, `prerequisite_refs`, `external_source`, and `external_id`, defaulting safely to `Backlog`), and embedded media (`upload_attachment`) from Linear MCP, Atlassian/Jira MCP, Notion MCP, or local exports with approval-first planning and idempotent retries.
- “Create an agenda page and link it to a review event next Tuesday at 14:00 UTC for 30 minutes. Don’t claim a task.”

For a new project, invoke [supersonic-init](skills/supersonic-init/SKILL.md) and describe the first outcome you want. It proposes a project, roles, and workflow, applies the approved setup over your account-scoped MCP connection (or `All projects` API key) or `supersonic ... --json` CLI, verifies it, and offers to save `.supersonic/config.json` (and `.supersonic/.gitignore`) in your repo. A second board in the same project uses `manage_board` (`action: "create"`) or `supersonic boards create` on the same connection.

For everyday work, see [board selection and configuration](skills/supersonic/references/boards.md), [CLI reference](skills/supersonic/references/cli.md), [queued work](skills/supersonic/references/queued-work.md), and [workspace management](skills/supersonic/references/workspace.md). Tool availability depends on the connected deployment and transport.

# Supersonic agent skills & portable plugin

Teach an MCP-capable agent to work in [Supersonic](https://gosupersonic.sh): take a task from a role queue, leave a recoverable handoff, or organize a project without claiming anything.

**Already installed the skill, or just want to try Supersonic?** [Connect your agent and list tasks](CONNECT.md). No skill installation is required for the connection check.

## Install as a portable remote plugin (MCP + skills)

This repository is also packaged as a portable Agent Plugin (`plugin.json` + `mcp.json` + `skills/`) and Grok plugin (`.grok-plugin/plugin.json` + `.mcp.json` + `skills/`) pointing directly to Supersonic's hosted Streamable HTTP MCP server (`https://gosupersonic.sh/mcp`) with OAuth 2.1.

### Codex desktop app & CLI

Add the Supersonic marketplace and install the plugin from the Plugins Directory:

```sh
codex plugin marketplace add supersonic-hq/supersonic-agent-skills
```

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

For a worker that watches a role queue via real-time MCP Events or on a schedule, install:

```sh
npx skills add supersonic-hq/supersonic-agent-skills --skill supersonic-worker
```

Choose your client and project scope when prompted. For manual installation, copy the entire [skills/supersonic](skills/supersonic) folder (including its references) to your client's skills directory. Reload skills if needed.

Installation supplies instructions, **not access**. Next, [connect your agent](CONNECT.md) once over account-scoped OAuth (or with an account API key scoped to all or selected projects).

## Try it

- “Show the roles and eligible tasks on Content. Don't claim anything.”
- “Take the next eligible reviewer task on Engineering. Read its checkpoint before starting.”
- [`/supersonic-worker`](skills/supersonic-worker/SKILL.md) — watch one board’s role queue(s) using real-time **SEP-3415 MCP Events** (`task.claimable`, auto-preferred when supported by your MCP client) or fall back seamlessly to scheduled polling (`4m` default, or e.g. `10m`) with board-aware backoff up to `60m`. Use `/supersonic-worker events` to require MCP Events, `/supersonic-worker poll` to force scheduled polling, or `/supersonic-worker drain` to work until empty with no subscription or schedule. Omitting roles defaults to `all` (downstream-first order); exclude roles with `/supersonic-worker except owner` (or `/supersonic-worker all except owner on Engineering`), or pass explicit roles such as `/supersonic-worker reviewer 10m` or `/supersonic-worker developer,reviewer on Engineering` to preserve stated order. Workers run serially (`concurrency=1`) by default; add `parallel 2` / `concurrency=2` (e.g. `/supersonic-worker parallel 2` or `/supersonic-worker all parallel 2 on Engineering`) to run bounded parallel subagents—requires isolated per-subagent workspaces (such as git worktrees or MCP client `branch`/`share` workspace mode) and falls back to serial if workspace isolation is unavailable. With multiple active boards, choose one first: `/supersonic-worker on Engineering`, `/supersonic-worker reviewer 10m on Editorial`, or `/supersonic-worker except owner on Engineering`. Each worker pins its board ID through renames, never the role or board name alone. See [Real-time MCP Events](CONNECT.md#real-time-mcp-events) for client flags such as `CLAUDE_CODE_EXPERIMENTAL_MCP_EVENTS=1`.
- “Create an agenda page and link it to a review event next Tuesday at 14:00 UTC for 30 minutes. Don't claim a task.”

For a new project, invoke [supersonic-init](skills/supersonic-init/SKILL.md) and describe the first outcome you want. It proposes a project, roles and workflow, applies the approved setup directly over your account-scoped connection (or an `All projects` API key), verifies it, and offers to save `.supersonic.json` in your repo. A second board in the same project uses `create_board` on the same connection.

For everyday work, see [board selection and configuration](skills/supersonic/references/boards.md), [queued work](skills/supersonic/references/queued-work.md) and [workspace management](skills/supersonic/references/workspace.md). Tool availability depends on the connected deployment.

# Connect your agent to Supersonic

Start here to connect a coding agent to [Supersonic](https://gosupersonic.sh). Already installed the Supersonic skills? Keep them. Skills teach workflows; the connection (Hosted Remote MCP or authenticated `supersonic` CLI) gives your agent access. You don’t need to install any skill to test the connection.

## Fast setup with `supersonic agent setup` (recommended)

The [`@supersonic-hq/cli`](https://github.com/supersonic-hq/supersonic-cli) bootstrapper detects installed official coding agents, configures native Remote Streamable HTTP MCP (`https://gosupersonic.sh/mcp`)—or **CLI + Skills mode** (default for Pi; opt-in via `--cli-only` for OpenCode and Claude Code)—installs the official agent skills (`supersonic-hq/supersonic-agent-skills`), and writes or validates `.supersonic/config.json` (along with `.supersonic/.gitignore`):

```sh
# Preview planned changes for detected clients
supersonic agent setup --dry-run

# Configure all detected clients (or pass one: claude-code, codex, antigravity, pi, opencode)
supersonic agent setup

# Token-lean CLI + Skills mode (zero always-on MCP schema tokens; default for Pi)
supersonic agent setup opencode --cli-only
supersonic agent setup claude-code --cli-only

# Pin project and board in .supersonic/config.json (+ .supersonic/.gitignore) during setup
supersonic agent setup --project <project-uuid> --board <board-uuid>
```

Use `--scope user` to write user-level client config instead of project-level config, or `--skip-skills` if you manage skills separately. For CLI-only setups (including Pi), sign in once with `supersonic login`.

## Manual one-time OAuth connection (Hosted Remote MCP)

Prefer direct **Remote Streamable HTTP** (`https://gosupersonic.sh/mcp`) as your primary MCP transport (reserve `supersonic mcp` strictly as a fallback for stdio-only hosts). One account-scoped OAuth connection works across all active projects you belong to and can create new projects on your behalf — no per-project aliases or extra logins needed. Replace `https://gosupersonic.sh` with your workspace origin if self-hosted.

| Client | Add the server and sign in |
| --- | --- |
| Claude Code | Run `claude mcp add --transport http --scope local supersonic https://gosupersonic.sh/mcp`, then `claude mcp login supersonic` (or open `/mcp` inside Claude Code to authenticate). Optional zero-MCP mode: `supersonic agent setup claude-code --cli-only`. |
| Codex | Run `codex mcp add supersonic --url https://gosupersonic.sh/mcp`, then `codex mcp login supersonic`. |
| Antigravity | Run `agy mcp add supersonic https://gosupersonic.sh/mcp` (or add `{"mcpServers": {"supersonic": {"serverUrl": "https://gosupersonic.sh/mcp"}}}` to `~/.gemini/config/mcp_config.json`), then run `/mcp` in `agy` or click **Authenticate** in Antigravity App. |
| Pi | **Recommended (CLI + Skills, zero MCP schema tax):** run `supersonic login` and `supersonic agent setup pi`. **Remote MCP alternative:** `pi mcp add supersonic --local --url https://gosupersonic.sh/mcp`, then `pi mcp login supersonic --local` (run `/reload` if an interactive Pi session is open). |
| OpenCode | Run `opencode mcp add supersonic --url https://gosupersonic.sh/mcp`, then `opencode mcp auth supersonic` (add `--global` for all projects). **Token-lean CLI + Skills alternative:** `supersonic login` and `supersonic agent setup opencode --cli-only`. |
| Standard MCP (OAuth) | Add `https://gosupersonic.sh/mcp` as a remote Streamable HTTP MCP server and choose OAuth sign-in. |

For detailed per-client configuration snippets, see the Coding Agents guides: [Claude Code](https://gosupersonic.sh/docs/claude-code), [Codex](https://gosupersonic.sh/docs/codex), [Antigravity](https://gosupersonic.sh/docs/antigravity), [Pi](https://gosupersonic.sh/docs/pi), [OpenCode](https://gosupersonic.sh/docs/opencode), and [Standard MCP (OAuth)](https://gosupersonic.sh/docs/standard-mcp).

In the browser, check the workspace address before choosing **Authorize account access** (or **Approve account access** on `/device`). Return to your MCP client to finish login. Revoke access anytime under **Account → Connected agents**. Never paste tokens, login codes, or API keys into an agent conversation.

## Read-only MCP endpoint (`/mcp/readonly`)

For inspection, auditing, or read-only agent sessions, connect to `https://gosupersonic.sh/mcp/readonly` (or send the `X-MCP-Readonly: true` header on `/mcp`). Read-only connections expose read tools only and reject all write or destructive calls with `readonly_mode`.

## CLI `--json` transport (Pi, token-lean OpenCode/Claude Code, CI)

When running without an always-on MCP server, authenticate the CLI once and use scriptable `--json` commands backed by Supersonic’s stateless `/mcp` endpoint with full 1:1 MCP parity (covering `projects`, `members`, `boards`, `tasks`, `docs`, `search`, `backlinks`, `events`, `recurring`, and `attachments`, plus `--readonly` for read-only sessions):

```sh
supersonic login                        # OAuth loopback on desktop; auto-device over SSH/headless
supersonic status --json                # Check auth, .supersonic/config.json, and detected clients
supersonic projects list --json
supersonic boards list --project <id> --json
supersonic tasks list --project <id> --board <id> --claimable --json
```

All official skills (`supersonic`, `supersonic-init`, and `supersonic-worker`) work identically over Hosted Remote MCP or `supersonic ... --json` CLI commands. See [CLI reference](skills/supersonic/references/cli.md) for the complete command catalog, flags, and TTY guardrails.

## Real-time MCP Events

Supersonic implements **SEP-3415 (`io.modelcontextprotocol/events`)** on `https://gosupersonic.sh/mcp` (`poll`, `stream`, and signed `webhook` delivery for `task.claimable`, `task.human_gated`, `board.updated`, `document.updated`, and `calendar.event_changed`). When your MCP client supports MCP Events, `/supersonic-worker` automatically switches from polling to pure event-driven wakeups.

- **Claude Code:** Enable experimental MCP Events with `CLAUDE_CODE_EXPERIMENTAL_MCP_EVENTS=1` in your launch environment or `~/.claude/settings.json`.
- **Full reference:** See [MCP Events (SEP-3415)](https://gosupersonic.sh/docs/mcp-events) for event schemas, cursors, streaming, and webhook signature verification.

MCP Events deliver wakeups over your authenticated MCP connection; complete onboarding still pairs your [Supersonic](https://gosupersonic.sh) workspace with the [official agent skills](README.md#install-the-standalone-skills).

## Account API keys (unattended or headless agents)

For CI jobs, scheduled workers, or headless hosts where browser OAuth isn’t practical, create a named API key under **Account → API keys**:

- Choose **All projects** (accesses all active projects you belong to and allows `create_project`), or tick specific projects from the checkbox list (accesses only those enabled active projects and forbids `create_project`).
- Copy the one-time secret before closing the dialog and store it in your secret manager.
- Send it as `Authorization: Bearer <key>` to `https://gosupersonic.sh/mcp` (or `https://gosupersonic.sh/mcp/readonly`), or authenticate the CLI via `supersonic login --api-key-stdin` (API keys authenticate MCP and Public REST API v1 only, never browser sign-in).
- Update checked projects anytime without rotating the secret, or rotate/revoke the key from **Account → API keys** to stop access immediately.

## Pin a repository with `.supersonic/config.json`

Because one connection can reach multiple projects, add a committed, non-secret `.supersonic/config.json` file to a repository root so both MCP agents and the `supersonic` CLI/TUI target the right project (and optionally default board) automatically:

```json
{
  "project_id": "<project-uuid>",
  "board_id": "<board-uuid>"
}
```

Pair it with a committed `.supersonic/.gitignore` so machine-local overrides and runtime state stay untracked:

```gitignore
config.local.json
runs/
worktrees/
```

`board_id` is optional (shared team defaults such as `default_agent`, `custom_templates`, `worktree_bootstrap`, `server_url`, and `runner` can also live in `.supersonic/config.json`, while machine-local runner/agent overrides belong in gitignored `.supersonic/config.local.json`). Never store credentials or tokens in `.supersonic/` — CLI auth lives exclusively in `~/.config/supersonic/credentials.json` (`0600`, keyed by `server_url`). Generate both `.supersonic/config.json` and `.supersonic/.gitignore` via `supersonic agent setup --project <project-uuid> --board <board-uuid>` or copy the snippet from **Connect an agent** (`/projects/<project-id>/connect`) in the web app.

## Connecting over SSH

Start OAuth sign-in in your remote client (or run `supersonic login`, which automatically switches to RFC 8628 device code flow over SSH/headless shells) and open its authorization URL in your laptop browser. For MCP clients that use a loopback redirect:

- **If your client offers callback paste**, copy the full redirected URL from the browser address bar into the waiting sign-in prompt, even if the browser says it cannot reach localhost. Never paste it into agent chat.
- **If your client waits for a loopback callback**, forward the callback port before starting login. For a callback at `http://127.0.0.1:8765/callback`, connect from your laptop with `ssh -L 127.0.0.1:8765:127.0.0.1:8765 user@host` and keep SSH open until login finishes.

Use device-code sign-in for remote MCP only if your client supports the OAuth device grant (RFC 8628) for remote MCP servers. Open the verification URL on your own device and enter the short code shown by your client.

## Check that it works

In the agent you just connected, ask:

> Call `list_projects` and `get_project_context` (or `supersonic projects list --json` and `supersonic boards list --json` in CLI-only mode) to confirm the target project ID, then show the active boards and tasks on the chosen board without claiming or changing anything.

Compare the returned project and board IDs with your workspace URL. An empty task list is expected for an empty board. To create a new project instead, confirm `create_project` is available and invoke `/supersonic-init`.

- **Installed the skill but your agent has no tools?** Installing skills doesn’t connect a server. Run `supersonic agent setup` or follow the client step above; don’t reinstall the skill.
- **The web app shows an authorized grant but the client can’t read tasks?** The web app checks for an active account grant, not a live connection from this client. Check the server URL and login status in your client (or `supersonic status`), then retry.
- **Ready to work?** Try a workflow from the [official skill README](README.md#try-it). Claiming a task is a separate action, not part of connection testing.

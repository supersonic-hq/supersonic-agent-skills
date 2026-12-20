# Connect your agent to Supersonic

Start here to connect an MCP client to [Supersonic](https://gosupersonic.sh). Already installed the Supersonic skills? Keep them. Skills teach workflows; the MCP connection gives your agent access. You don’t need to install any skill to test the connection.

## One-time OAuth connection

Add `https://gosupersonic.sh/mcp` once as a remote HTTP MCP server named `supersonic`, then sign in through your browser. One account-scoped OAuth connection works across all active projects you belong to and can create new projects on your behalf — no per-project aliases or extra logins needed. Replace `https://gosupersonic.sh` with your workspace origin if self-hosted.

| MCP client | Add the server and sign in |
| --- | --- |
| Claude Code | Run `claude mcp add --transport http --scope local supersonic https://gosupersonic.sh/mcp`, then `claude mcp login supersonic` (or open `/mcp` inside Claude Code to authenticate). |
| Codex | Run `codex mcp add supersonic --url https://gosupersonic.sh/mcp`, then `codex mcp login supersonic`. |
| Antigravity | Run `agy mcp add supersonic https://gosupersonic.sh/mcp` (or add `{"mcpServers": {"supersonic": {"serverUrl": "https://gosupersonic.sh/mcp"}}}` to `~/.gemini/config/mcp_config.json`), then run `/mcp` in `agy` or click **Authenticate** in Antigravity App. |
| Pi | Run `pi mcp add supersonic --local --url https://gosupersonic.sh/mcp`, then `pi mcp login supersonic --local` (run `/reload` if an interactive Pi session is open). |
| OpenCode | Run `opencode mcp add supersonic --url https://gosupersonic.sh/mcp`, then `opencode mcp auth supersonic` (add `--global` for all projects). |
| Standard MCP (OAuth) | Add `https://gosupersonic.sh/mcp` as a remote Streamable HTTP MCP server and choose OAuth sign-in. |

For detailed per-client configuration snippets, see [MCP Client Setup](https://gosupersonic.sh/docs/mcp-clients).

In the browser, check the workspace address before choosing **Authorize account access** (or **Approve account access** on `/device`). Return to your MCP client to finish login. Revoke access anytime under **Account → Connected agents**. Never paste tokens, login codes, or API keys into an agent conversation.

## Real-time MCP Events

Supersonic implements **SEP-3415 (`io.modelcontextprotocol/events`)** on `https://gosupersonic.sh/mcp` (`poll`, `stream`, and signed `webhook` delivery for `task.claimable`, `task.human_gated`, `board.updated`, `document.updated`, and `calendar.event_changed`). When your MCP client supports MCP Events, `/supersonic-worker` automatically switches from polling to pure event-driven wakeups.

- **Claude Code:** Enable experimental MCP Events with `CLAUDE_CODE_EXPERIMENTAL_MCP_EVENTS=1` in your launch environment or `~/.claude/settings.json`.
- **Full reference:** See [MCP Events (SEP-3415)](https://gosupersonic.sh/docs/mcp-events) for event schemas, cursors, streaming, and webhook signature verification.

MCP Events deliver wakeups over your authenticated MCP connection; complete onboarding still pairs your [Supersonic](https://gosupersonic.sh) workspace with the [official agent skills](README.md#install-the-optional-skills).

## Account API keys (unattended or headless agents)

For CI jobs, scheduled workers, or headless hosts where browser OAuth isn’t practical, create a named API key under **Account → API keys**:

- Choose **All projects** (accesses all active projects you belong to and allows `create_project`), or tick specific projects from the checkbox list (accesses only those enabled active projects and forbids `create_project`).
- Copy the one-time secret before closing the dialog and store it in your secret manager.
- Send it as `Authorization: Bearer <key>` to `https://gosupersonic.sh/mcp` (API keys authenticate MCP only, never browser sign-in).
- Update checked projects anytime without rotating the secret, or rotate/revoke the key from **Account → API keys** to stop access immediately.

## Pin a repository with `.supersonic.json`

Because one connection can reach multiple projects, you can add an optional, non-secret `.supersonic.json` file to a repository root so agents working there target the right project (and optionally default board) automatically:

```json
{
  "project_id": "<project-uuid>",
  "board_id": "<board-uuid>"
}
```

`board_id` is optional. Store only IDs in `.supersonic.json` — never credentials or tokens. You can also copy a ready-made snippet from **Connect an agent** (`/projects/<project-id>/connect`) in the web app.

## Connecting over SSH

Start OAuth sign-in in your remote client and open its authorization URL in your laptop browser. After approval, the redirect must reach the client that started sign-in:

- **If your client offers callback paste**, copy the full redirected URL from the browser address bar into the waiting sign-in prompt, even if the browser says it cannot reach localhost. Never paste it into agent chat.
- **If your client waits for a loopback callback**, forward the callback port before starting login. For a callback at `http://127.0.0.1:8765/callback`, connect from your laptop with `ssh -L 127.0.0.1:8765:127.0.0.1:8765 user@host` and keep SSH open until login finishes.

Use device-code sign-in only if your client supports the OAuth device grant (RFC 8628) **for remote MCP servers**. Open the verification URL on your own device and enter the short code shown by your client.

## Check that it works

In the agent you just connected, ask:

> Call `list_projects` and confirm the target project ID, then list its active boards and show the tasks on the chosen board without claiming or changing anything.

Compare the returned project and board IDs with your workspace URL. An empty task list is expected for an empty board. To create a new project instead, confirm `create_project` is available and invoke `/supersonic-init`.

- **Installed the skill but your agent has no tools?** Installing skills doesn’t connect a server. Follow the client step above; don’t reinstall the skill.
- **The web app shows an authorized grant but the client can’t read tasks?** The web app checks for an active account grant, not a live connection from this client. Check the server URL and login status in your client, then retry.
- **Ready to work?** Try a workflow from the [official skill README](README.md#try-it). Claiming a task is a separate action, not part of connection testing.

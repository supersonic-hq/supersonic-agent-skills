# Connect your agent to Supersonic

Start here if you want your agent to read a project. Already installed the Supersonic skill? Keep it. The skill teaches workflows; the MCP connection gives the agent access. You don’t need to install the skill to check the connection.

## Choose your client

Open your project in [Supersonic](https://gosupersonic.sh) (or your team’s Supersonic workspace). On the board choose **Connect an agent** or **Agent setup**. You can also find it in **Settings → Access → Connect an agent**. Choose **Standard MCP (OAuth)**. Add the displayed `/mcp` URL as a remote HTTP server in your client and choose OAuth sign-in. Use the displayed public client settings if prompted; no client secret or login script is needed. For client-specific commands, select your client instead:

| Where you run your agent | What to do with the setup instructions |
| --- | --- |
| Claude Code | Run the add command in your project directory. Open `/mcp` in Claude Code, select `supersonic`, and authenticate. |
| Codex | Run the add command, then the login command. If the callback is rejected, ask your workspace administrator to check the exact callback URL printed by Codex, including its path. |
| Gemini CLI | Merge the server entry into your settings without replacing other servers. Restart Gemini CLI and run `/mcp auth supersonic`. |
| Pi | Run the add and login commands in the trusted directory where you use Pi. For a second **project** or an unexpected project ID, see [Two projects in Pi](#two-projects-in-pi). |

## Two projects in Pi

`--local` puts server configuration in the trusted repo’s `.pi/mcp.json`. It does **not** make credentials repo-local. Pi reuses a sign-in by **server name and URL**. If two repos use the same name at the same endpoint, they can open the same project. A second board within that project needs no new alias or grant: call `list_boards` and select its board ID.

For example, connect repo A to project A and repo B to project B on the same machine. Use the public client and endpoint shown by your workspace. If A already works, keep its current alias and **skip its login**.

```sh
# From repo A (first setup only)
pi mcp add supersonic-a --local --url https://gosupersonic.sh/mcp --oauth-client-id supersonic-harness --oauth-callback-port 8765
pi mcp login supersonic-a --local
```

On first setup, select project A in the browser and approve **Authorize project access**. In repo A, run `/reload` in Pi. Ask the agent to call `list_boards({})` using A’s actual server alias (`supersonic-a` in this example) and compare `project_id` with the project ID in A’s `/projects/<project-id>` URL. Use that same alias when you recheck A below.

```sh
# From repo B (use a name not already used for this endpoint)
pi mcp add supersonic-b --local --url https://gosupersonic.sh/mcp --oauth-client-id supersonic-harness --oauth-callback-port 8766
pi mcp login supersonic-b --local
```

Use a free loopback port if the listener is busy; changing ports alone does not select a different grant. Select project B, then **Authorize project access**. If B does not exist and the user wants to create it, choose **Let the agent create one new project** instead. That grant cannot read existing projects; after approved creation it is bound to the returned project ID.

**Verify each existing-project grant before writing:** Reload Pi in repo B. If B has a new-project grant, use the [new-project connection check](#check-that-it-works). Otherwise call supersonic-b’s `list_boards({})` and check `project_id` against B’s project URL. Back in A, reload and repeat the read with A’s original alias. Expect A → A and B → B, even when both queues are empty. On mismatch, stop: check the current directory, alias, URL and browser selection. Keep A signed in; use an unused alias for a fresh grant in B rather than logging out A or copying any credential. Record only the project-ID checks, not callback URLs or sign-in data.

## Connecting over SSH

Start OAuth sign-in in your remote client and open its authorization URL in your laptop browser. After approval, the redirect must reach the client that started sign-in:

- **If your client offers callback paste**, copy the full redirected URL from the browser address bar into the waiting sign-in prompt, even if the browser says it cannot reach localhost. Never paste it into agent chat.
- **If your client waits for a loopback callback**, forward the callback port before starting login. For a registered callback at `http://127.0.0.1:8765/callback`, connect from your laptop with `ssh -L 127.0.0.1:8765:127.0.0.1:8765 user@host`. Use the address and port for your client’s actual listener and keep SSH open until login finishes.

Use device-code sign-in only if your client supports the OAuth device grant (RFC 8628) **for remote MCP servers**, not just for its own account. In that case, open the verification URL on your own device and enter the short code shown by your client. No callback is needed.

## Approve one project

In the browser, check the workspace address and project name before you choose **Authorize project access**. Return to your client and finish login. Don’t paste tokens, login codes, or API keys into an agent conversation.

## Check that it works

**New-project grant:** Ask the agent to list the available tools and confirm `create_project` is offered. That is the connection check: do not create a project or try to list boards. After you approve and create the project, compare its returned ID with `list_boards({}).project_id`.

**Existing-project grant:** In the agent you just connected, ask:

> List the active boards and verify the project ID. If there is more than one active board, ask which queue to read. Show its tasks without claiming or changing anything.

Compare the result with your board. An empty task list is correct for an empty board. Compare `list_tasks({board_id}).board.id` with the chosen board ID, not the project ID. If the agent reports a different project’s tasks, stop and reconnect to the intended project before asking it to make changes.

- **Installed the skill but your agent has no tools?** Installing instructions doesn’t connect a server. Follow the client step above; don’t reinstall the skill.
- **The board says access is authorized but the client can’t read tasks?** The board checks for a project grant, not a live connection from this client. Check the server and login status in your client, confirm the workspace address, then retry the read.
- **Ready to work?** Try a workflow from the [official skill README](README.md#try-it). Claiming a task is a separate action, not part of connection testing.

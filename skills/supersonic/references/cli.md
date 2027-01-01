# Supersonic CLI reference

Load this reference when operating over `supersonic ... --json` CLI commands instead of Hosted Remote MCP.

## Transport precedence and session pinning

- **Prefer Hosted Remote MCP (`/mcp` or `/mcp/readonly`)** when an authenticated MCP connection is available in this session (preserves SEP-3415 `io.modelcontextprotocol/events`, `ui://` MCP Apps, and native tool schemas).
- **Use `supersonic ... --json` CLI** seamlessly when MCP is absent, unavailable, or when the user/session opts into CLI-only mode (for example Pi or `--cli-only` Claude Code / OpenCode).
- **Pin one transport per session or worker.** Do not mix MCP and CLI mutations across the same lease.

## Global flags, input rules, and structured errors

Most CRUD commands route through stateless `/mcp` (with REST API v1 used for `boards list --include-archived` and `workers list`) and enforce the exact same membership, human-gate, and lease invariants.

- **Always pass `--json`** in agent sessions: guarantees strictly non-interactive execution with JSON output on stdout and structured JSON errors (`{"error": {"code", "message", "status"?, "details"?}}`) on stderr with exit code `1`.
- **Common flags:**
  - `--project <id>` — override `.supersonic/config.json` `project_id` (project- and board-scoped commands).
  - `--board <id|key>` — override `.supersonic/config.json` `board_id` (board-scoped commands).
  - `--readonly` — enforce server-side read-only MCP mode (`/mcp/readonly` + `X-MCP-Readonly: true`); mutations fail with `readonly_mode`.
  - `--server <url>` — override Supersonic server URL.
  - `-h`, `--help` — print group help or `<subcommand> --help` for exact flags.
- **Strict parser & input rules:**
  - Unknown flags fail fast with `unknown_flag`.
  - JSON flags (`--workflow`, `--role-guidance`, `--stage-replacements`, `--role-replacements`, `--input`) and long text flags (`--description`, `--message`/`--checkpoint`, `--replacement`) accept inline values, `@<path>` (read UTF-8 file), or `-` (read stdin). Use `-` at most once per command (`duplicate_stdin` otherwise).
  - Repeatable flags may be specified multiple times: `--prerequisite-id`, `--add-prerequisite-id`, `--remove-prerequisite-id`, `--confirmed`, `--task-id`, `--day-of-week`, `--role` (on `workers heartbeat`, also comma-separated).
  - Nullable flags accept `null` (or `none`) to clear values (e.g., `--due-date null`, `--before-id null`, `--evidence-id null` on `tasks create` / `recurring create|update`—not `tasks update`, `--day-of-month null`, `--due-offset-days null`, `--role null`, `--assignee-account-id null`, `--parent-id root|null`).
  - **Strict `--run-id` on lease continuations:** `tasks renew`, `tasks checkpoint`, and `tasks handoff` require `--run-id <id>` (or `SUPERSONIC_RUN_ID`) matching the claiming run; omitting both fails with `missing_run_id` rather than fabricating a UUID.
- **Common error codes:** `not_authenticated`, `unknown_flag`, `unknown_subcommand`, `missing_flag_value`, `invalid_json`, `invalid_integer`, `invalid_boolean`, `invalid_enum_value`, `duplicate_stdin`, `file_read_error`, `missing_run_id`, `missing_worker_id`, `missing_roles`, `missing_poll_interval`, `invalid_poll_interval`, `readonly_mode`, `task_locked`, `task_blocked`, `human_gated`, `stale_workflow`, `workflow_in_use`, `mcp_rpc_error`.

## Projects and members

- `supersonic projects list [--json] [--readonly]` — list active accessible projects (`list_projects`).
- `supersonic projects create --name <name> [--workflow <json|@file|->] [--json]` — create a project and default board (`create_project`).
- `supersonic projects rename --name <name> [--project <id>] [--json]` — rename an active project (`rename_project`, owners only).
- `supersonic projects context [--project <id>] [--json] [--readonly]` — read boards, active members, leases, recent docs, and activity (`get_project_context`).
- `supersonic members list [--project <id>] [--json] [--readonly]` — list active project members (`account_id`, `@handle`) for human routing (`get_project_context` projection).

## Boards

- `supersonic boards list [--include-archived] [--project <id>] [--json] [--readonly]` — list project boards.
- `supersonic boards open [board-id] [--project <id>] [--board <id|key>] [--json] [--readonly]` — read board metadata, `roles`, `stage_order`, `statuses`, `workflow_revision`, and `role_guidance` (`open_board`).
- `supersonic boards create --name <name> [--key <KEY>] [--workflow <json|@file|->] [--role-guidance <json|@file|->] [--run-id <id>] [--project <id>] [--json]` — create a board (`manage_board` `create`).
- `supersonic boards rename <board-id> [--name <name>] [--key <KEY>] [--run-id <id>] [--project <id>] [--json]` — rename or rekey a board (`manage_board` `rename`).
- `supersonic boards update-workflow <board-id> --base-revision <rev> --workflow <json|@file|-> [--role-guidance <json|@file|->] [--stage-replacements <json|@file|->] [--role-replacements <json|@file|->] [--run-id <id>] [--project <id>] [--json]` — update workflow and/or `role_guidance` with optimistic concurrency (`manage_board` `update_workflow`).

## Tasks

- `supersonic tasks list [--stage <stage>] [--role <role>] [--assignee <@handle|human|role>] [--assignee-kind <role|human>] [--leased [true|false]] [--claimable] [--include-completed [true|false]] [--format <compact|full>] [--cursor <cur>] [--project <id>] [--board <id|key>] [--json] [--readonly]` — list board tasks (`list_tasks`; `--status` aliases `--stage`).
- `supersonic tasks read <task-id> [--mode <detail|resume>] [--cursor <page-cursor>] [--project <id>] [--board <id|key>] [--json] [--readonly]` — read detail/history or resume context (`checkpoint`, `role_guidance`, prerequisite handoffs, evidence outline, and handoff cursor; `read_task`).
- `supersonic tasks catch-up <task-id> --cursor <handoff-cursor> [--project <id>] [--board <id|key>] [--json] [--readonly]` — sync incremental changes since a `tasks read --mode resume` cursor (`catch_up`; distinct from `tasks read --cursor`).
- `supersonic tasks create` — create one task via flags or 1–50 tasks atomically via `--input <json|@file|->` (`create_tasks`):
  - Single-task flags: `--title <text> --stage <stage> [--description <text|@file|->] [--role <role|null>] [--assignee <@handle|human|role>] [--assignee-kind <role|human>] [--assignee-account-id <uuid|null>] [--due-date <YYYY-MM-DD|null>] [--evidence-id <uuid|null>] [--prerequisite-id <uuid> ...] [--run-id <id>]`.
  - Batch input: `--input <json|@file|->` accepting a task array or `{"tasks": [...]}`.
- `supersonic tasks update <task-id>` — atomic update on an unleased task (`update_task`; human-assigned tasks reject stage, routing, and `due_date` edits):
  - `[--title <text>] [--description <text|@file|->] [--stage <stage>] [--role <role|null>] [--assignee <@handle|human|role>] [--assignee-kind <role|human>] [--assignee-account-id <uuid|null>] [--due-date <YYYY-MM-DD|null>] [--evidence-id <uuid>] [--before-id <uuid|null>] [--add-prerequisite-id <uuid> ...] [--remove-prerequisite-id <uuid> ...] [--run-id <id>]`.
- Convenience aliases (each routes through atomic `update_task`):
  - `supersonic tasks depend <task-id> --prerequisite-id <uuid> [...] [--run-id <id>]` (alias `--add-prerequisite-id`).
  - `supersonic tasks undepend <task-id> --prerequisite-id <uuid> [...] [--run-id <id>]` (alias `--remove-prerequisite-id`).
  - `supersonic tasks reorder <task-id> (--before-id <uuid|null> | --last) [--run-id <id>]`.
- Lease lifecycle and archive:
  - `supersonic tasks claim [task-id] [--role <role>] [--run-id <id>] [--project <id>] [--board <id|key>] [--json]` — claim specific task by ID or next eligible task for `--role` (`claim`).
  - `supersonic tasks renew <task-id> --lease-id <uuid> --run-id <id> [--project <id>] [--board <id|key>] [--json]` — extend active lease (`renew`; strict `--run-id` / `SUPERSONIC_RUN_ID`).
  - `supersonic tasks checkpoint <task-id> --lease-id <uuid> --message <text|@file|-> --run-id <id> [--project <id>] [--board <id|key>] [--json]` — save progress (`checkpoint`; alias `--checkpoint`; strict `--run-id` / `SUPERSONIC_RUN_ID`).
  - `supersonic tasks handoff <task-id> --lease-id <uuid> --stage <stage> --message <text|@file|-> [--role <role|null>] [--assignee <@handle|human|role>] [--assignee-kind <role|human>] [--assignee-account-id <uuid|null>] --run-id <id> [--project <id>] [--board <id|key>] [--json]` — save final checkpoint (required; alias `--checkpoint`), route task, and release lease (`handoff`; strict `--run-id` / `SUPERSONIC_RUN_ID`).
  - `supersonic tasks archive <task-id> [--run-id <id>] [--project <id>] [--board <id|key>] [--json]` — archive unleased, non-human-assigned task with no unfinished dependents (`archive_task`).

## Role listeners (workers)

Standing role-listener presence (`supersonic workers heartbeat|stop|list --json`) advertises TTL-bounded (`30..4200` seconds) role coverage on an active board for standing workers (`poll` / `events` `/supersonic-worker` sessions or `supersonic tui --run`). Skip listener registration in one-shot `drain` mode and never register under `--readonly`.

- `supersonic workers heartbeat --worker-id <id> --role <role> [...] [--source <tui|skill|stream>] [--mode <live|poll>] [--poll-interval-seconds <N|null>] [--ttl-seconds <N>] [--project <id>] [--board <id|key>] [--json]` — register or refresh standing role-listener presence (`worker_heartbeat` `action: "heartbeat"`; `--role` is repeatable or comma-separated, alias `--roles`; `--source` defaults to `skill`; `--mode` defaults to `live`; `--poll-interval-seconds` / alias `--poll-interval` is `1..4200` and required when `--mode poll`; `--ttl-seconds` / alias `--ttl` is `30..4200`, default `120`; steady-state renewals are silent; rejected under `--readonly`).
- `supersonic workers stop [worker-id] [--worker-id <id>] [--project <id>] [--board <id|key>] [--json]` — deregister a standing role listener cleanly (`worker_heartbeat` `action: "stop"`; idempotent; rejected under `--readonly`).
- `supersonic workers list [--project <id>] [--board <id|key>] [--json] [--readonly]` — list active non-expired role listeners (`role_counts`, `listeners`, live owner `@handle`, source, mode, and expiry) for a board via REST API v1 (`GET /api/v1/projects/:project_id/boards/:board_id/listeners`).

## Documents, search, and backlinks

- `supersonic docs list [--include-archived] [--cursor <cur>] [--project <id>] [--json] [--readonly]` — list project pages (`list_pages`).
- `supersonic docs read <doc-id> [--first <N> --last <M>] [--project <id>] [--json] [--readonly]` — read Markdown and revision or 1-based inclusive line range (`read_document`; aliases `--start-line`, `--end-line`).
- `supersonic docs create --title <title> [--parent-id <uuid>] [--run-id <id>] [--project <id>] [--json]` — create a blank page (`create_page`).
- `supersonic docs patch <doc-id> --base-revision <N> --first <N> --last <M> (--replacement <text|@file|-> | --file <path>) [--run-id <id>] [--project <id>] [--json]` — revision-checked passage edit (`patch_passage`).
- `supersonic docs update <doc-id>` — rename, move, archive, or restore (`update_page`):
  - Rename: `--title <title> --base-title <title>`.
  - Move: `--base-location <location> [--parent-id <uuid|root|null>] [--before-id <uuid|null>]`.
  - Archive: `--archive [--confirm | --confirmed <uuid> ...]`.
  - Restore: `--restore`.
- `supersonic search <query...> [--kind <all|document|task>] [--cursor <cur>] [--project <id>] [--json] [--readonly]` — search tasks, events, and documents (`search_workspace`).
- `supersonic backlinks <task|document|event> <id> [--cursor <cur>] [--project <id>] [--json] [--readonly]` — find referencing items (`backlinks`).

## Calendar events, recurring tasks, and attachments

- **Calendar events (`list_events`, `manage_events`):**
  - `supersonic events list [--cursor <cur>] [--project <id>] [--json] [--readonly]` — list project calendar events (`list_events`).
  - `supersonic events create --title <title> --starts-at <ISO8601> --ends-at <ISO8601> [--document-id <uuid|null>] [--task-id <uuid> ...] [--project <id>] [--json]` — create an event (`manage_events` `action: "create"`).
  - `supersonic events update <event-id> [--title <title>] [--starts-at <ISO8601>] [--ends-at <ISO8601>] [--document-id <uuid|null>] [--clear-document] [--task-id <uuid> ...] [--clear-tasks] [--project <id>] [--json]` — update an event (`manage_events` `action: "update"`); preserves unspecified linked docs/tasks; pass `--clear-document` or `--clear-tasks` to unlink explicitly.
  - `supersonic events delete <event-id> [--project <id>] [--json]` — delete an event (`manage_events` `action: "delete"`).
- **Recurring task schedules (`list_recurring_tasks`, `manage_recurring_tasks`, UTC times):**
  - `supersonic recurring list [--cursor <cur>] [--project <id>] [--board <id|key>] [--json] [--readonly]` — list board recurring schedules (`list_recurring_tasks`).
  - `supersonic recurring create --title <text> --stage <stage> --cadence <daily|weekly|monthly> --time-of-day <HH:MM> [--description <text>] [--interval <N>] [--day-of-week <1..7> ...] [--day-of-month <1..31|null>] [--due-offset-days <N|null>] [--evidence-id <uuid|null>] [--paused [true|false]] [--role <role|null>] [--assignee <@handle|human|role>] [--assignee-kind <role|human>] [--assignee-account-id <uuid|null>] [--project <id>] [--board <id|key>] [--json]` — create a schedule (`manage_recurring_tasks` `action: "create"`).
  - `supersonic recurring update <recurring-id> [--title ...] [--description ...] [--stage ...] [--cadence ...] [--time-of-day ...] [--interval <N>] [--day-of-week <1..7> ...] [--day-of-month <1..31|null>] [--due-offset-days <N|null>] [--evidence-id <uuid|null>] [--paused [true|false]] [--role <role|null>] [--assignee ...] [--assignee-kind ...] [--assignee-account-id <uuid|null>] [--project <id>] [--board <id|key>] [--json]` — update a schedule (`manage_recurring_tasks` `action: "update"`).
  - `supersonic recurring delete <recurring-id> [--project <id>] [--board <id|key>] [--json]` — delete a schedule (`manage_recurring_tasks` `action: "delete"`).
- **Attachments (`read_attachment`, `upload_attachment`):**
  - `supersonic attachments read <attachment-id> [--out <path>] [--project <id>] [--json] [--readonly]` — read metadata and short-lived download URL, or download bytes to `--out`.
  - `supersonic attachments upload [file] [--display <inline|attachment>] [--content-type <mime>] [--filename <name>] [--mode <presign|inline|complete>] [--attachment-id <uuid>] [--project <id>] [--json]` — default `presign` runs `presign` → unauthenticated storage `PUT` (stripping `Authorization`) → `complete` and returns embeddable `markdown`; `inline` uploads base64 `<= 2 MB`. `--display inline` (default for images/videos) compresses and embeds `![...]`; `--display attachment` preserves original uncompressed bytes, skips compression, raises the image limit to 50 MB, forces download, and emits `[...]` (non-media files default to `attachment`).

## Safe non-interactive operational commands and TTY guardrails

Use only non-interactive operational commands inside agent tool shells:

- `supersonic status --json [--project <id>] [--board <id>]` — inspect redacted auth state, `.supersonic/config.json` pin, runner summary, detected clients, and read-only local skills drift.
- `supersonic open [task-key-or-id] --print-url [--documents|--calendar|--activity|--projects] [--project <id>] [--board <id>]` — resolve and print a web deep-link without launching a browser.
- `supersonic agent setup [claude-code|codex|antigravity|pi|opencode] --dry-run --json [--cli-only] [--scope <project|user>] [--project <id>] [--board <id>]` — preview client, skill, and config setup without modifying disk.
- `supersonic update --skills --check --json` — check upstream skill drift read-only (`supersonic update --check --json` for CLI release drift).
- `supersonic tui --run --headless [--once] [--board <id|key> ...] [--project <id>]` — run the external headless autonomous queue runner when explicitly requested by the user (`supersonic tui --once --json [--view <board|docs|calendar>] [--doc <id>]` for a single read-only snapshot).

**TTY guardrail:** Never run interactive TTY commands inside non-interactive agent tool shells—including bare `supersonic`, `supersonic tui` (without `--headless` or `--once`), `supersonic tui --configure-runner`, or interactive `supersonic login`. Direct the user to run interactive login or TUI commands in their own terminal.

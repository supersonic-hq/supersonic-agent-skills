# Board management

All board discovery, creation, rename/rekey, and workflow/guidance rules below apply identically over Hosted Remote MCP and `supersonic boards ... --json` CLI commands (see [CLI reference](cli.md) for complete flags and `@file`/`-` JSON input).

**Discover before choosing.** Call `get_project_context({project_id})` (CLI: `supersonic boards list --project <id> --json`) to read active boards (`id`, `name`, `key`, `roles`, and stage-kind counts). Verify `project.id` first. If the user chose an active board, resolve it once and keep its ID across calls and renames. Without a selection, infer only a sole active board; with several active boards, ask for a choice before queue work. Do not replace an unavailable explicit target with a default. `open_board({project_id, board_id})` (CLI: `supersonic boards open <id> --project <id> --json`) reads board metadata, workflow (`roles`, `stage_order`, `statuses`), `role_guidance`, and `workflow_revision`; it does not switch a session or authorize a project.

**Create or rename only on request.** Board creation, rename/rekey, and workflow updates use `manage_board` over MCP or `supersonic boards create|rename|update-workflow --project <id> --json` over CLI.
- **Create:** `manage_board({action: "create", project_id, name, key?, workflow?, role_guidance?})` (CLI: `supersonic boards create --name <name> [--key <KEY>] [--workflow <json|@file|->] [--role-guidance <json|@file|->] --project <id> --json`). Include optional `key` (2–8 uppercase ticket prefix) and approved `workflow` / `role_guidance` together; omit `workflow` when the user wants project defaults. Keep the returned board ID.
- **Rename / rekey:** `manage_board({action: "rename", project_id, board_id, name?, key?})` (CLI: `supersonic boards rename <board-id> [--name <name>] [--key <KEY>] --project <id> --json`) changes the label and/or ticket key (at least one of `name` or `key` is required), not the ID or links.
- There is no cross-board move or dependency, and no hard delete. Project membership, Documents, and calendar are shared; role names, stage order, and queues belong to each board.

**Edit guidance on the selected board.** Read `open_board({project_id, board_id})` (CLI: `supersonic boards open <board-id> --project <id> --json`) and verify its `id` and `workflow_revision`. The optional `role_guidance` map is keyed by exact role labels (up to 1,000 Unicode code points per role after trimming; suitable for all board readers). On creation, supply approved `role_guidance` beside `workflow`. On update, pass `base_revision` from `open_board` alongside `workflow` and the **whole** desired `role_guidance` map (`manage_board` `action: "update_workflow"` or `supersonic boards update-workflow <board-id> --base-revision <rev> --workflow <json|@file|-> --role-guidance <json|@file|-> --project <id> --json`): preserve entries the user did not ask to change, omit `role_guidance` to leave guidance unchanged, use blank text to remove one entry, and send `{}` only for an approved clear of all entries. When removing or merging guided roles, agree on what happens to each affected entry rather than silently transferring or losing text. On `stale_workflow`, reopen the board and confirm any conflicting changes. Verify saved text with `open_board`, not `list_tasks`.

**Configure workflows with stage objects.** In `manage_board` (`action: "create"` or `"update_workflow"`) / `supersonic boards create|update-workflow` and `create_project` / `supersonic projects create`, `workflow` has `roles`, `stage_order`, and `statuses`. Each entry in `statuses` maps a stage name to `{"kind": "<kind>", "role": <role | null>}` where `kind` is `waiting`, `claimable`, `working`, `human` (**Waiting for human**), or `completed`.
- `claimable` and `working` stages may lock to one role in `roles` (`"role": "<role>"`) or stay unlocked (`"role": null`; omitted `role` defaults to `null`). `waiting`, `completed`, and `human` stages require `"role": null`.
- Each role may have at most one locked `working` stage, and a board may have at most one unlocked fallback `working` stage. Every role must resolve to a `working` stage (`claim` routes to the role’s locked `working` stage if present, otherwise the unlocked fallback) and have at least one usable `claimable` stage (unlocked or locked to that role). Include at least one `completed` stage.
- Every task and recurring task in a `human` stage requires `assignee_kind: "human"`; every task and recurring task in a role-locked stage requires `assignee_kind: "role"` matching that stage’s `role`.

## Example: configure the Content board

The user selected the **empty** Content board and approved the workflow below. From `get_project_context`, bind `$content` to Content’s ID. Read Content with `open_board`; bind `$rev` to its `workflow_revision`. Substitute real values (not placeholder strings) in the following calls (or pass the same workflow JSON via `supersonic boards update-workflow "$content" --base-revision "$rev" --workflow @workflow.json --project "$project" --json`). Skip the update if the workflow already matches.

```json
[
  ["manage_board", {
    "action": "update_workflow",
    "project_id": "$project",
    "board_id": "$content",
    "base_revision": "$rev",
    "workflow": {
      "roles": ["editor", "reviewer"],
      "stage_order": ["Pitch", "Editing", "Review", "Reviewing", "Sign-off", "Published"],
      "statuses": {
        "Pitch": {"kind": "claimable", "role": "editor"},
        "Editing": {"kind": "working", "role": "editor"},
        "Review": {"kind": "claimable", "role": "reviewer"},
        "Reviewing": {"kind": "working", "role": "reviewer"},
        "Sign-off": {"kind": "human", "role": null},
        "Published": {"kind": "completed", "role": null}
      }
    }
  }],
  ["open_board", {"project_id": "$project", "board_id": "$content"}]
]
```

Verify the returned board ID, roles, ordered stages, and stage `{kind, role}` entries against the requested Content workflow.

**Existing work changes the decision.** Before removing a role or stage used by tasks, agree on a destination in the proposed workflow. Include `role_replacements` or `stage_replacements` on the same `manage_board` (`action: "update_workflow"`) / `supersonic boards update-workflow` (`--role-replacements`, `--stage-replacements`) call (for example, `{"stage_replacements":{"Ready":"Pitch"}}` when both stages are claimable). An in-use stage replacement must keep the same stage kind (including `human -> human`): a replacement cannot silently complete, reopen, or change the kind of a stage. Converting an existing `waiting` or `claimable` stage in place to `human`—or adding/changing a stage’s role lock (or replacing into a role-locked stage)—rejects with `workflow_in_use` if any non-archived task or recurring task in that stage does not match the resulting role or human requirement (after `role_replacements`; archived tasks are exempt). Keep live leases compatible with their role, working stage, and recovery stage (`lease_origin`). On conflict the server rolls back the whole edit. For `stale_workflow`, reread `open_board` and reconcile before resubmitting; for `workflow_in_use`, resolve the mapping or let the affected lease hand off before retrying.

**Archive and restore are human-owner operations.** Ask a human project owner to perform the action in Supersonic. Neither MCP nor the CLI offers board archive or restore. Archive refuses active leases; it preserves task IDs, history, checkpoints, and links, but the archived board cannot receive claims. With no active boards, ask whether to create an approved board or have an owner restore one.

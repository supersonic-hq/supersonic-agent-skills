# Board management

**Discover before choosing.** `list_boards({project_id})` returns `project_id`, active `boards`, and `archived_boards`. Verify the project first. If the user chose an active board, resolve it once and keep its ID across calls and renames. Without a selection, infer only a sole active board; with several active boards, ask for a choice before queue work. Do not replace an unavailable explicit target with the default. `open_board({project_id, board_id})` reads metadata for either state; it does not switch a session or authorize a project.

**Create or rename only on request.** For a custom workflow, send the approved `project_id`, `name`, optional `key` (2–8 uppercase ticket prefix), and `workflow` together in `create_board`. Omit `workflow` when the user wants project defaults. If the connected tool lacks the workflow input, tell the user before creating anything. Keep the returned board ID. `rename_board({project_id, board_id, name, key})` changes the label and/or ticket key (at least one of `name` or `key` is required), not the ID or links. There is no cross-board move or dependency, and no hard delete. Project membership, Documents and calendar are shared; role names, stage order and queues belong to each board.

**Edit guidance on the selected board.** Read `open_board({project_id, board_id})` and verify its `id`. The optional `role_guidance` map is keyed by exact role labels; the directory and queue omit it. Keep only text suitable for all board readers (up to 1,000 Unicode code points per role after trimming). On creation supply approved guidance beside `workflow`. On update keep the three-field routing `base`; add `base_role_guidance` from the same read and the **whole** desired `role_guidance` beside it. Preserve entries the user did not ask to change. Omit both maps to leave guidance alone. Blank text removes an entry; `{}` as the desired map clears all entries, so use it only for an approved clear. When removing or merging guided roles, agree what happens to each affected entry rather than silently transferring or losing text. On a stale base reopen the board and confirm any conflicting changes. Verify saved text with `open_board`, not the queue. If guidance inputs are unavailable, report the limitation rather than attempting the write.

**Configure workflows with stage objects.** In `create_board`, `create_project`, and `update_workflow`, `workflow` has `roles`, `stage_order`, and `statuses`. Each entry in `statuses` maps a stage name to `{"kind": "<kind>", "role": <role | null>}` where `kind` is `waiting`, `claimable`, `working`, `human` (**Waiting for human**), or `completed`.
- `claimable` and `working` stages may lock to one role in `roles` (`"role": "<role>"`) or stay unlocked (`"role": null`; omitted `role` defaults to `null` and is persisted/returned as `null`). `waiting`, `completed`, and `human` stages require `"role": null`.
- Each role may have at most one locked `working` stage, and a board may have at most one unlocked fallback `working` stage. Every role must resolve to a `working` stage (`claim_next` and `claim_task` route to the role’s locked `working` stage if present, otherwise the unlocked fallback) and have at least one usable `claimable` stage (unlocked or locked to that role). Include at least one `completed` stage.
- Every task and recurring task in a `human` stage requires `assignee_kind: "human"`; every task and recurring task in a role-locked stage requires `assignee_kind: "role"` matching that stage’s `role`.

## Example: configure the Content board

The user selected the **empty** Content board and approved the workflow below. From the verified directory bind `$content` to Content’s ID. Read Content with `open_board`; bind `$base` to **only** its observed `roles`, `statuses`, and `stage_order` as an object. Substitute these values (not the placeholder strings) in the following calls. Skip the update if the workflow already matches.

```json
[
  ["update_workflow", {
    "project_id": "$project",
    "board_id": "$content",
    "base": "$base",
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
  ["list_tasks", {"project_id": "$project", "board_id": "$content"}]
]
```

Verify the returned project and board IDs, roles, ordered stages, and stage `{kind, role}` entries against the requested Content workflow.

**Existing work changes the decision.** Before removing a role or stage used by tasks, agree on a destination in the proposed workflow. Include `role_replacements` or `stage_replacements` on the same update (for example, `{"stage_replacements":{"Ready":"Pitch"}}` when both stages are claimable). An in-use stage must keep its kind: a replacement cannot silently complete or reopen a prerequisite. Adding or changing a stage’s role lock—or migrating tasks via `stage_replacements` into a role-locked or `human` stage—rejects with `workflow_in_use` if any non-archived task or recurring task in that stage does not match the resulting role or human requirement (after `role_replacements`; archived tasks are exempt). Keep live leases compatible with their role, working stage, and recovery stage (`lease_origin`). On conflict the server rolls back the whole edit. For `stale_workflow`, reread the board and reconcile before resubmitting; for `workflow_in_use`, resolve the mapping or let the affected lease hand off before retrying.

**Archive and restore are human-owner operations.** Ask a human project owner to perform the action in Supersonic. MCP does not offer either command. Archive refuses active leases; it preserves task IDs, history, checkpoints and links, but the archived board cannot receive claims. Verify the same ID moved between the active and archived lists. With no active boards, ask whether to create an approved board or have an owner restore one.

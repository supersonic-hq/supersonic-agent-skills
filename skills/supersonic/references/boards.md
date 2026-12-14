# Board management

**Discover before choosing.** `list_boards({})` returns `project_id`, active `boards`, and `archived_boards`. Verify the project first. If the user chose an active board, resolve it once and keep its ID across calls and renames. Without a selection, infer only a sole active board; with several active boards, ask for a choice before queue work. Do not replace an unavailable explicit target with the default. `open_board({board_id})` reads metadata for either state; it does not switch a session or authorize a project.

**Create or rename only on request.** For a custom workflow, send the approved `name` and `workflow` together in `create_board`. Send only `name` when the user wants project defaults. If the connected tool lacks the workflow input, tell the user before creating anything. Keep the returned board ID. `rename_board({board_id, name})` changes the label, not the ID or links. There is no cross-board move or dependency, and no hard delete. Project membership, Documents and calendar are shared; role names, stage order and queues belong to each board.

**Edit guidance on the selected board.** Read `open_board({board_id})` and verify its `id`. The optional `role_guidance` map is keyed by exact role labels; the directory and queue omit it. Keep only text suitable for all board readers (up to 1,000 Unicode code points per role after trimming). On creation supply approved guidance beside `workflow`. On update keep the three-field routing `base`; add `base_role_guidance` from the same read and the **whole** desired `role_guidance` beside it. Preserve entries the user did not ask to change. Omit both maps to leave guidance alone. Blank text removes an entry; `{}` as the desired map clears all entries, so use it only for an approved clear. When removing or merging guided roles, agree what happens to each affected entry rather than silently transferring or losing text. On a stale base reopen the board and confirm any conflicting changes. Verify saved text with `open_board`, not the queue. If guidance inputs are unavailable, report the limitation rather than attempting the write.

## Example: configure the Content board

The user selected the **empty** Content board and approved the workflow below. From the verified directory bind `$content` to Content’s ID. Read Content with `open_board`; bind `$base` to **only** its observed `roles`, `statuses`, and `stage_order` as an object. Substitute these values (not the placeholder strings) in the following calls. Skip the update if the workflow already matches.

```json
[
  ["update_workflow", {
    "board_id": "$content",
    "base": "$base",
    "workflow": {
      "roles": ["editor", "reviewer"],
      "stage_order": ["Pitch", "Editing", "Review", "Published"],
      "statuses": {"Pitch": "claimable", "Editing": "working", "Review": "claimable", "Published": "completed"}
    }
  }],
  ["list_tasks", {"board_id": "$content"}]
]
```

Verify the returned project and board IDs, roles, and ordered stages against the requested Content workflow.

**Existing work changes the decision.** Before removing a role or stage used by tasks, agree on a destination in the proposed workflow. Include `role_replacements` or `stage_replacements` on the same update (for example, `{"stage_replacements":{"Ready":"Pitch"}}` when both stages are claimable). An in-use stage must keep its kind: a replacement cannot silently complete or reopen a prerequisite. Do not change a live lease’s role, working stage or recovery stage. On conflict the server rolls back the whole edit. For `stale_workflow`, reread the board and reconcile before resubmitting; for `workflow_in_use`, resolve the mapping or let the affected lease hand off before retrying.

**Archive and restore are human-owner operations.** Ask a human project owner to perform the action in Supersonic. MCP does not offer either command. Archive refuses active leases; it preserves task IDs, history, checkpoints and links, but the archived board cannot receive claims. Verify the same ID moved between the active and archived lists. With no active boards, ask whether to create an approved board or have an owner restore one.

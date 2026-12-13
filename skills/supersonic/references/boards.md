# Board management and cutover

**Discover before choosing.** `list_boards({})` returns `project_id`, active `boards`, and `archived_boards`. Verify the project first. If the user chose an active board, resolve it once and keep its ID across calls and renames. Without a selection, infer only a sole active board; with several active boards, ask for a choice before queue work. Do not replace an unavailable explicit target with the default. `open_board({board_id})` reads metadata for either state; it does not switch a session or authorize a project.

**Create or rename only on request.** `create_board({name})` creates an active board with the project's current workflow; retain its returned ID. `rename_board({board_id, name})` changes the label, not the ID or links. There is no cross-board move or dependency, and no hard delete. Project membership, Documents and calendar are shared; role names, stage order and queues belong to each board.

## Example: configure Content without changing Engineering

Suppose both boards exist, the user selected Content, and approved the workflow below for that **empty** board. Read both boards first and record Engineering’s workflow and queue as a comparison. From the verified directory bind `$content` to Content’s ID. Read Content with `open_board`; bind `$base` to **only** its observed `roles`, `statuses`, and `stage_order` as an object. Substitute these values (not the placeholder strings) in the following calls. Skip the update if the workflow already matches.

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

Check the returned project and board IDs and Content’s workflow. Reread Engineering by **its own** ID and compare with the baseline. No Engineering write or claim is part of this example.

**Existing work changes the decision.** Before removing a role or stage used by tasks, agree on a destination in the proposed workflow. Include `role_replacements` or `stage_replacements` on the same update (for example, `{"stage_replacements":{"Ready":"Pitch"}}` when both stages are claimable). An in-use stage must keep its kind: a replacement cannot silently complete or reopen a prerequisite. Do not change a live lease’s role, working stage or recovery stage. On conflict the server rolls back the whole edit. For `stale_workflow`, reread the board and reconcile before resubmitting; for `workflow_in_use`, resolve the mapping or let the affected lease hand off before retrying.

**Archive and restore are human-owner operations.** Ask a human project owner to perform the action in Supersonic. MCP does not offer either command. Archive refuses active leases; it preserves task IDs, history, checkpoints and links, but the archived board cannot receive claims. Verify the same ID moved between the active and archived lists. With no active boards, ask whether to create an approved board or have an owner restore one.

## Cutover checklist

1. Pause affected workers and writes. Finish or checkpoint and hand off/release live work while its lease is valid. Do not start another role-only worker.
2. The operator takes a restorable backup, migrates offline, and validates before reopening. Existing projects receive a default board with their existing workflow and tasks; the backfill preserves task IDs, links, order, prerequisites, history and checkpoints. If validation fails, keep writes paused and use the [operator recovery runbook](https://github.com/victor36max/supersonic/blob/main/docs/board-cutover.md).
3. On each tester setup after reopening, use the existing project grant and updated skills. Verify `list_boards({}).project_id`, the active board ID, its roles/stages, a known task link and checkpoint. Restart each worker with its intended **board ID and role**. Confirm each reads its own queue independently of the browser selection. Record what was verified per setup; a merged PR is not a hosted sign-off. If board discovery or explicit targeting is missing, keep workers paused.

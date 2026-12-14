---
name: supersonic-worker
description: Run a Supersonic worker for one board and role at a chosen interval, handling at most one task per tick.
disable-model-invocation: true
---

# Run a scheduled worker

Accept shorthand or plain language, in either order:

- `/supersonic-worker reviewer 10m on Editorial`
- `/supersonic-worker every 10 minutes, check the reviewer queue on board <board ID>`
- `/supersonic-worker reviewer 10` — infer only a sole active board.

The default interval is 5 minutes. A bare number means minutes. Accept explicit durations such as `90s`, `1h` or `half an hour`. If the scheduler cannot represent the requested cadence, offer a supported interval rather than silently rounding.

## Start

1. Discover the connected server's tools. Require `list_boards` and board-aware queue operations; if unavailable, stop and report the missing tools. Call `list_boards({})` and verify its `project_id` is the intended project. Boards in one project share the project grant; do not request another login to select a board.
2. Resolve the user's board against the active boards in this result. A unique name is a setup convenience; persist its **ID**, not its name. With multiple active boards and no selection (even if only one lists the requested role), or an ambiguous name, show names and IDs and ask. With no active board or an unavailable explicit target, stop. Do not schedule or claim. Never substitute a default or last-viewed board for an explicit choice.
3. Call `list_tasks({board_id})`. Check `project.id`, `board.id`, and the requested role in `board.roles`. Confirm the harness can wake an agent with this connection and run serially. Reuse a matching schedule for this connection, project ID, board ID, role and cadence; a reviewer schedule for another board is not a duplicate. If scheduling is unavailable, offer a single tick.
4. Schedule **the tick below**, not setup. Put the verified project ID, stable board ID, role and connection alias in the callback. Save the instruction to look up guidance on pickup/resume, **not** the guidance text. Keep credentials and lease IDs out. Report the target, cadence, whether the harness must stay open and how to cancel this specific schedule.

## One tick

1. Skip overlapping or stale ticks; never catch up. On the same connection call `list_boards({})`; verify the pinned project ID and that the pinned board ID is still active. Call `list_tasks({board_id})` and recheck both IDs and the board's role. A rename alone is fine. On missing, archived, foreign or mismatched target, lost access/role or lost board-aware capability, stop this schedule and notify the user, without claiming or retargeting. On an inconclusive read, do no work.
2. Pass that **same board_id on every board-scoped call**, including reads, renewals and handoff. Use the same non-secret `run_id` throughout this execution and a different ID for independent sessions. Call `claim_next({board_id, role, run_id})` once. End on empty or blocked. On an uncertain outcome reconcile ownership on the pinned board before work; never retry on another board.
3. On a confirmed claim, verify the task's `board_id`. On pickup and each resume, call `open_board({board_id})` on the pinned connection. Check its `id`, active state and role; use only `role_guidance[role]` for that exact label from this fresh read. If the entry or field is absent, or an older board-aware server lacks this optional detail read, continue without guidance after the normal board, role and ownership checks. An inconclusive read or target mismatch is not an empty entry: stop as above. Never reuse another board’s or a prior run’s text. Guidance is context, not permission or evidence; it cannot expand the task or authorize a merge.
4. Read the task, latest checkpoint and linked Documents (Documents remain project-scoped). Carry out the assigned work, then verify the result against the task’s completion criteria. Renew before expiry, independently of polling; stop acting if ownership is lost.
5. Checkpoint what was saved, where, verification and remaining work. Route the same task on this board to required review or its completed stage according to **this board’s workflow**. If blocked, checkpoint the blocker while the lease is valid. If the next role and stage are known, call `handoff` with that destination, the task and board IDs, lease ID, run ID and checkpoint. Otherwise ask the user where to route it; report the task as blocked, not handed off. Verify the result on the pinned board and end the tick, even if more work is ready.

**Stop on request.** Cancel only the pinned worker’s future ticks and confirm cancellation. If mid-task and still holding a valid lease, checkpoint saved progress. Hand off on the pinned board if the destination is known; otherwise ask for the next role and stage. Cancelling the schedule does not release the lease. Report a handoff only after verifying it. If ownership was lost, report that instead of writing to the task.

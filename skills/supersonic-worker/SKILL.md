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

1. Discover the connected server's tools. Require `list_boards` and board-aware queue operations; if unavailable, do not start a legacy worker. Call `list_boards({})` and verify its `project_id` is the intended project. Boards in one project share the project grant; do not request another login to select a board.
2. Resolve the user's board against the active boards in this result. A unique name is a setup convenience; persist its **ID**, not its name. With multiple active boards and no selection (even if only one lists the requested role), or an ambiguous name, show names and IDs and ask. With no active board or an unavailable explicit target, stop. Do not schedule or claim. Never substitute a default or last-viewed board for an explicit choice.
3. Call `list_tasks({board_id})`. Check `project.id`, `board.id`, and the requested role in `board.roles`. Confirm the harness can wake an agent with this connection and run serially. Reuse a matching schedule for this connection, project ID, board ID, role and cadence; a reviewer schedule for another board is not a duplicate. If scheduling is unavailable, offer a single tick.
4. Schedule **the tick below**, not setup. Put the verified project ID, stable board ID, role and connection alias in the callback. Keep credentials and lease IDs out. Report the target, cadence, whether the harness must stay open and how to cancel this specific schedule.

## One tick

1. Skip overlapping or stale ticks; never catch up. On the same connection call `list_boards({})`; verify the pinned project ID and that the pinned board ID is still active. Call `list_tasks({board_id})` and recheck both IDs and the board's role. A rename alone is fine. On missing, archived, foreign or mismatched target, lost access/role or lost board-aware capability, stop this schedule and notify the user, without claiming or retargeting. On an inconclusive read, do no work.
2. Pass that **same board_id on every board-scoped call**, including reads, renewals and handoff. Use the same non-secret `run_id` throughout this execution and a different ID for independent sessions. Call `claim_next({board_id, role, run_id})` once. End on empty or blocked. On an uncertain outcome reconcile ownership on the pinned board before work; never retry on another board.
3. On a confirmed claim, verify the task's `board_id`. Read the task, latest checkpoint and linked Documents (Documents remain project-scoped). Carry out the assigned work, then verify the result against the task’s completion criteria. Renew before expiry, independently of polling; stop acting if ownership is lost.
4. Checkpoint what was saved, where, verification and remaining work. Route the same task on this board to required review or its completed stage according to **this board’s workflow**. If blocked, use its configured handoff or release path. Verify the result on the pinned board and end the tick, even if more work is ready.

**Stop on request.** Cancel only the pinned worker’s future ticks and confirm cancellation. If mid-task and still holding a valid lease, checkpoint saved progress and release or hand off the same task on the pinned board. Verify the release or handoff before reporting it. If ownership was lost, report that instead of writing to the task.

**Cutover.** Before a board migration, pause all affected legacy schedules; let active runs finish or checkpoint and release while their leases are valid. Keep schedules paused during migration and validation. After the operator confirms reopening, run Start for each intended board and role with the updated skill; create fresh ID-pinned callbacks, not copies of role-only prompts. Do not replay missed ticks.

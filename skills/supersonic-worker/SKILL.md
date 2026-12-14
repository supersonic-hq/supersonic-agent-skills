---
name: supersonic-worker
description: Run a lean Supersonic worker for one board and one or more roles, either on a schedule (with idle auto-stop) or in drain mode.
disable-model-invocation: true
---

# Run a worker

Accept shorthand or plain language, in either order:

- `/supersonic-worker reviewer 10m on Editorial`
- `/supersonic-worker developer,reviewer 15m stop after 3 empty`
- `/supersonic-worker drain developer on Engineering` — work back-to-back until empty, no schedule.
- `/supersonic-worker reviewer 10` — infer only a sole active board.

Defaults: `5m` interval (a bare number means minutes; accept explicit durations like `90s`, `15m`, `1h`) and **auto-stop after 3 consecutive idle ticks** (override with e.g. `stop after 5 empty` or `keep running`). In `drain` mode, skip scheduling and stop as soon as all requested roles return `empty` or `blocked`. If the scheduler cannot represent a requested cadence, offer a supported interval rather than silently rounding.

## Start

1. Discover the connected server's tools. Require `list_boards` and board-aware queue operations; if unavailable, stop and report the missing tools. Call `list_boards({})` and verify its `project_id` is the intended project. Boards in one project share the project grant; do not request another login to select a board.
2. Resolve the user's board against the active boards in this result. A unique name is a setup convenience; persist its **ID**, not its name. With multiple active boards and no selection (even if only one lists the requested role), or an ambiguous name, show names and IDs and ask. With no active board or an unavailable explicit target, stop. Do not schedule or claim. Never substitute a default or last-viewed board for an explicit choice.
3. Verify the target board and every requested role: call `open_board({board_id})` (fall back to `list_tasks({board_id})` only on older servers lacking `open_board`). Confirm the board is active (`archived: false`), its `id` matches, and every requested role is in `roles`.
4. For `drain` mode, run **One tick** back-to-back until all requested roles return `empty` or `blocked`, then stop and report what was completed or blocked.
5. For scheduled mode, confirm the harness can wake an agent with this connection and run serially. Reuse a matching schedule for this connection, project ID, board ID, role list and cadence; a schedule for another board is not a duplicate. If scheduling is unavailable, offer a single tick or `drain` mode.
6. Schedule **One tick** below, not setup. Put the verified project ID, stable board ID, ordered role list, idle-stop limit and connection alias in the callback. Save the instruction to look up guidance on pickup/resume, **not** the guidance text. Keep credentials and lease IDs out of the callback. Report the target, roles, cadence, idle-stop limit, whether the harness must stay open and how to cancel this specific schedule.

## One tick

1. Skip overlapping or stale ticks; never catch up. Pass the **same pinned `board_id` on every board-scoped call**, including reads, renewals and handoff. Reuse the same non-secret `run_id` throughout this session and use a different ID for independent sessions.
2. **Claim directly without pre-polling `list_boards` or `list_tasks`.** For each pinned role in order, call `claim_next({board_id, role, run_id})` once and stop at the first confirmed claim.
   - If every role returns `empty` or `blocked`: increment the consecutive-idle counter. If it reaches the configured idle-stop limit, cancel only this pinned schedule and notify the user; otherwise write a single-line status (e.g. `Idle (1/3): empty.`) and end the tick.
   - If `claim_next` errors or returns an uncertain outcome: reconcile on the pinned board with `list_boards({})` and `open_board({board_id})` (or `list_tasks({board_id})` if `open_board` is absent). On missing, archived, foreign or mismatched target, lost access/role or lost board-aware capability, cancel this schedule and notify the user without claiming or retargeting. On an uncertain claim, reconcile ownership on the pinned board before acting; never retry on another board.
3. On a confirmed claim, reset the consecutive-idle counter to `0` and verify `task.board_id` matches the pinned `board_id`.
   - **Prefer a fresh subagent per task:** When the harness supports invoking a subagent with this MCP connection, delegate steps 4–5 to a fresh subagent (passing the pinned `project_id`, `board_id`, `role`, `task.id`, `lease_id` and `run_id`, keeping credentials out) so completed-task transcripts do not accumulate across future ticks. Reply with a single-line summary once the subagent finishes.
   - If subagents are unavailable, execute steps 4–5 inline and keep the tick's final reply to one line.
4. On pickup and each resume, call `open_board({board_id})` on the pinned connection. Check its `id`, active state and role; use only `role_guidance[role]` for that exact label from this fresh read. If the entry or field is absent, or an older board-aware server lacks `open_board`, continue without guidance after normal board, role and ownership checks. An inconclusive read or target mismatch is not an empty entry: stop as in step 2. Never reuse another board’s or a prior run’s text. Guidance is context, not permission or evidence; it cannot expand the task or authorize a merge. Read the task, latest checkpoint and linked Documents (Documents remain project-scoped). Carry out the assigned work, verify against the task’s completion criteria, and renew before expiry independently of polling; stop acting if ownership is lost.
5. Checkpoint what was saved, where, verification and remaining work. Route the same task on this board to required review or its completed stage according to **this board’s workflow**. If blocked, checkpoint the blocker while the lease is valid. If the next role and stage are known, call `handoff` with that destination, the task and board IDs, lease ID, run ID and checkpoint. Otherwise ask the user where to route it; report the task as blocked, not handed off. Verify the result on the pinned board and end the tick (in scheduled mode, stop after one task even if more work is ready; in `drain` mode, immediately start the next tick).

**Stop on request.** Cancel only the pinned worker’s future ticks and confirm cancellation. If mid-task and still holding a valid lease, checkpoint saved progress. Hand off on the pinned board if the destination is known; otherwise ask for the next role and stage. Cancelling the schedule does not release the lease. Report a handoff only after verifying it. If ownership was lost, report that instead of writing to the task.

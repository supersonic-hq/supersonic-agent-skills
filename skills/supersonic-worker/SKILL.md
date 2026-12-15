---
name: supersonic-worker
description: Run a lean Supersonic worker for one board and one or more roles, either on a schedule (with board-aware backoff) or in drain mode.
disable-model-invocation: true
---

# Run a worker

Accept shorthand or plain language, in either order:

- `/supersonic-worker reviewer 10m on Editorial`
- `/supersonic-worker developer,reviewer on Engineering`
- `/supersonic-worker drain developer on Engineering` — work back-to-back until empty, no schedule.
- `/supersonic-worker reviewer 10` — infer only a sole active board.

Two modes:

1. **Scheduled mode** (default): base interval `4m` (a bare number means minutes; accept explicit durations like `90s`, `15m`, `1h`). Poll steadily at the base interval while work is active on the board, and back off exponentially up to `max(base, 60m)` when the board is quiescent. Do not add idle auto-stop or max-backoff knobs.
2. **`drain` mode**: skip scheduling, run **One tick** back-to-back until all requested roles return `empty` or `blocked`, then stop immediately.

If the scheduler cannot represent a requested cadence, offer a supported interval rather than silently rounding.

## Start

1. Discover the connected server's tools. Require `list_boards` and board-aware queue operations; if unavailable, stop and report the missing tools. Call `list_boards({})` and verify its `project_id` is the intended project. Boards in one project share the project grant; do not request another login to select a board.
2. Resolve the user's board against the active boards in this result. A unique name is a setup convenience; persist its **ID**, not its name. With multiple active boards and no selection (even if only one lists the requested role), or an ambiguous name, show names and IDs and ask. With no active board or an unavailable explicit target, stop. Do not schedule or claim. Never substitute a default or last-viewed board for an explicit choice.
3. Verify the target board and every requested role: call `open_board({board_id})` (fall back to `list_tasks({board_id})` only on older servers lacking `open_board`). Confirm the board is active (`archived: false`), its `id` matches, and every requested role is in `roles`.
4. For `drain` mode, run **One tick** back-to-back until all requested roles return `empty` or `blocked`, then stop and report what was completed or blocked.
5. For scheduled mode, confirm the harness can wake an agent with this connection and run serially. Reuse a matching schedule for this connection, project ID, board ID, role list and base cadence; a schedule for another board is not a duplicate. If scheduling is unavailable, offer a single tick or `drain` mode. If the harness cannot reschedule dynamically to implement backoff, tell the user up front.
6. Prefer stateless/fresh tick execution (or harness-level dropping of idle tick turns) where the harness supports it so multi-day sessions do not accumulate transcript bloat. In a long-running persistent thread, only self-compact if the harness exposes a programmatic compaction tool/hook—never print a user-only slash command (such as `/compact`) as text or pause an unattended worker to ask a human to compact.
7. Schedule **One tick** below, not setup. Put the verified project ID, stable board ID, ordered role list, base interval, current backoff interval (starting at the base interval) and connection alias in the callback. Save the instruction to look up guidance on pickup/resume, **not** the guidance text. Keep credentials and lease IDs out of the callback. Report the target, roles, base interval and `max(base, 60m)` backoff cap, whether the harness must stay open and how to cancel this specific schedule.

## One tick

1. Skip overlapping or stale ticks; never catch up. Pass the **same pinned `board_id` on every board-scoped call**, including reads, renewals and handoff. Reuse the same non-secret `run_id` throughout this session and use a different ID for independent sessions.
2. **Claim directly without pre-polling `list_boards` or `list_tasks`.** For each pinned role in order, call `claim_next({board_id, role, run_id})` once and stop at the first confirmed claim.
   - If every role returns `empty` or `blocked`, inspect `active_leases` from the response(s) (treating an absent field on older servers as `0`) and apply **board-aware backoff** capped at `cap = max(base, 60m)`:
     - **`active_leases > 0`:** keep or reset the schedule to the base interval (e.g. `4m`) so downstream roles stay responsive while upstream work is in flight.
     - **`active_leases == 0` (or absent):** back off by **actually rescheduling** the next wakeup—never wake the LLM on a fixed short interval just to skip ticks:
       - One-shot timers: double the interval (`T -> 2T -> 4T -> ... -> cap`, e.g. `4m -> 8m -> 16m -> 32m -> 60m`).
       - Cron-only harnesses (5-field cron): step through clean divisors of 60 minutes (e.g. `4m -> 12m -> 20m -> 60m`, or `5m -> 10m -> 20m -> 60m`), and once at `60m` leave the hourly cron untouched at steady state rather than re-creating it each tick.
       - If the harness cannot reschedule dynamically, tell the user rather than faking backoff.
     - Write a single-line status (e.g. `Idle: empty (active_leases=0), next check in 16m.`) and end the tick.
   - If `claim_next` errors or returns an uncertain outcome: reconcile on the pinned board with `list_boards({})` and `open_board({board_id})` (or `list_tasks({board_id})` if `open_board` is absent). On missing, archived, foreign or mismatched target, lost access/role or lost board-aware capability, cancel this schedule immediately and notify the user without claiming or retargeting. On an uncertain claim, reconcile ownership on the pinned board before acting; never retry on another board.
3. On a confirmed claim, reset the scheduled interval back to the base interval (e.g. `4m`) if it was backed off, and verify `task.board_id` matches the pinned `board_id`.
   - **Prefer a fresh subagent per task:** When the harness supports invoking a subagent with this MCP connection, delegate steps 4–5 to a fresh subagent (passing the pinned `project_id`, `board_id`, `role`, `task.id`, `lease_id` and `run_id`, keeping credentials out) so completed-task transcripts do not accumulate across future ticks. Reply with a single-line summary once the subagent finishes.
   - If subagents are unavailable, execute steps 4–5 inline and keep the tick's final reply to one line.
4. On pickup and each resume, call `open_board({board_id})` on the pinned connection. Check its `id`, active state and role; use only `role_guidance[role]` for that exact label from this fresh read. If the entry or field is absent, or an older board-aware server lacks `open_board`, continue without guidance after normal board, role and ownership checks. An inconclusive read or target mismatch is not an empty entry: stop as in step 2. Never reuse another board’s or a prior run’s text. Guidance is context, not permission or evidence; it cannot expand the task or authorize a merge. Read the task, latest checkpoint and linked Documents (Documents remain project-scoped). Carry out the assigned work, verify against the task’s completion criteria, and renew before expiry independently of polling; stop acting if ownership is lost.
5. Checkpoint what was saved, where, verification and remaining work. Route the same task on this board to required review or its completed stage according to **this board’s workflow**. If blocked, checkpoint the blocker while the lease is valid. If the next role and stage are known, call `handoff` with that destination, the task and board IDs, lease ID, run ID and checkpoint. Otherwise ask the user where to route it; report the task as blocked, not handed off. Verify the result on the pinned board and end the tick (in scheduled mode, stop after one task even if more work is ready; in `drain` mode, immediately start the next tick).

**Compaction (persistent threads with a programmatic compact tool only):** Never compact while holding an active lease (never between `claim_next` and handoff). Compact only when no lease is held, in two cases:
- **Idle queue bloat:** after ≥ 12 consecutive `empty`/`blocked` ticks *and* once backed off past the 5-minute prompt-cache window (e.g., `16m+` or `60m`)—avoid compacting during steady `4m` active-lease polling where prompt-cache hits keep ticks cheap.
- **After an inline task finishes:** right after step 5 completes (verified handoff/stop, no active lease) when steps 4–5 ran inline instead of in a fresh subagent, so the next claimed task starts with a clean context. (If steps 4–5 ran in a fresh subagent, no per-task compaction is needed.)

When compacting, explicitly preserve verbatim: `project_id`, `board_id`, ordered `roles`, `run_id`, connection alias, base interval, current backoff interval, and the active schedule handle/ID. Exclude stale `role_guidance` text, credentials, and expired lease IDs (step 4 re-fetches current guidance via `open_board`).

**Stop on request.** Cancel only the pinned worker’s future ticks and confirm cancellation. If mid-task and still holding a valid lease, checkpoint saved progress. Hand off on the pinned board if the destination is known; otherwise ask for the next role and stage. Cancelling the schedule does not release the lease. Report a handoff only after verifying it. If ownership was lost, report that instead of writing to the task.

---
name: supersonic-worker
description: Run a lean Supersonic worker for one board and one or more roles, either on a schedule (with board-aware backoff) or in drain mode.
disable-model-invocation: true
---

# Run a worker

Accept shorthand or plain language, in either order:

- `/supersonic-worker reviewer 10m on Editorial`
- `/supersonic-worker developer,reviewer on Engineering`
- `/supersonic-worker all on Engineering` — watch every role on the board (downstream-first order).
- `/supersonic-worker all except owner on Engineering` — exclude specific roles (also combines with `drain` or an interval, e.g. `drain all`, `all 10m on Editorial`).
- `/supersonic-worker drain developer on Engineering` — work back-to-back until empty, no schedule.
- `/supersonic-worker reviewer 10` — infer only a sole active board.

Two modes:

1. **Scheduled mode** (default): base interval `4m` (a bare number means minutes; accept explicit durations like `90s`, `15m`, `1h`). When a tick finds work, drain available tasks back-to-back until every watched role returns `empty` or `blocked`; then sleep at the base interval while work is active on the board and back off exponentially up to `max(base, 60m)` when quiescent. Do not add idle auto-stop or max-backoff knobs.
2. **`drain` mode**: skip scheduling, run **One tick** back-to-back until every watched role returns `empty` or `blocked`, then stop immediately.

If the scheduler cannot represent a requested cadence, offer a supported interval rather than silently rounding.

## Start

1. Discover the connected server's tools. Require `list_boards` and board-aware queue operations; if unavailable, stop and report the missing tools.
2. Resolve and verify `project_id`:
   - Check `.supersonic.json` in the repo root if present and verify its `project_id` against `list_projects({})` (or `list_boards({project_id})` on older single-project servers).
   - Otherwise call `list_projects({})` (if available): infer only a sole active project. With multiple active projects and no selection, show names and IDs and ask; with no permitted project or a mismatch, stop without scheduling or claiming.
   - Call `list_boards({project_id})` and verify its returned `project_id` matches.
3. Resolve the user's board against the active boards in `list_boards({project_id})` (using `.supersonic.json`’s `board_id` when present and no other board was named). A unique name is a setup convenience; persist its **ID**, not its name. With multiple active boards and no selection (even if only one lists the requested role), or an ambiguous name, show names and IDs and ask. With no active board or an unavailable explicit target, stop. Do not schedule or claim. Never substitute a default or last-viewed board for an explicit choice.
4. Verify the target board and resolve the ordered role list: call `open_board({project_id, board_id})` (fall back to `list_tasks({project_id, board_id})` only on older servers lacking `open_board`). Confirm the board is active (`archived: false`) and its `id` matches. Resolve roles against `board.roles`:
   - **`all` (with optional exclusions such as `except owner` or plain-language equivalents):** validate every excluded role against `board.roles`, remove excluded roles, and reverse the remaining `board.roles` order (downstream first, e.g. `["developer", "reviewer"]` → `["reviewer", "developer"]`) so review/finishing work clears before new tasks pile up.
   - **Explicit role list (e.g. `developer,reviewer`):** validate every requested role against `board.roles` and preserve the user’s stated order.
   - If any requested or excluded role is unknown, or resolution leaves zero claimable roles, stop and report the valid `board.roles` without scheduling or claiming.
5. For `drain` mode, report the target project, board and resolved ordered role list, then run **One tick** back-to-back until every watched role returns `empty` or `blocked`, then stop and report what was completed or blocked.
6. For scheduled mode, confirm the harness can wake an agent with this connection and run serially (preferring stateless/fresh ticks or dropping idle tick turns where supported). Reuse a matching schedule for this connection, project ID, board ID, resolved ordered role list and base cadence; a schedule for another project or board is not a duplicate. If scheduling is unavailable, offer a single tick or `drain` mode. If the harness cannot reschedule dynamically to implement backoff, tell the user up front.
7. Schedule **One tick** below, not setup. Put the verified `project_id`, stable `board_id`, resolved ordered role list (never the raw `all` shorthand, so workflow role removals or renames still trigger reconcile-and-cancel rather than silent retargeting), base interval, current backoff interval (starting at the base interval) and connection alias in the callback. Save the instruction to look up guidance on pickup/resume, **not** the guidance text. Keep credentials and lease IDs out of the callback. Report the target project and board, resolved ordered role list, base interval and `max(base, 60m)` backoff cap, whether the harness must stay open and how to cancel this specific schedule.

## One tick

1. Skip overlapping or stale ticks; never catch up. Pass the **same pinned `project_id` and `board_id` on every board-scoped call** (`claim_next`, `open_board`, `list_tasks`, `renew`, `checkpoint`, `handoff`) and `project_id` on project-scoped calls (`list_boards`, Document reads). Reuse the same non-secret `run_id` throughout this session and use a different ID for independent sessions.
2. **Claim directly without pre-polling `list_boards` or `list_tasks`.** For each pinned role in order, call `claim_next({project_id, board_id, role, run_id})` once and stop at the first confirmed claim.
   - If every role returns `empty` or `blocked`:
     - In `drain` mode, stop and report what was completed or blocked.
     - In scheduled mode, inspect `active_leases` from the response(s) (treating an absent field on older servers as `0`) and apply **board-aware backoff** capped at `cap = max(base, 60m)`:
       - **Just drained work in this run, or `active_leases > 0`:** schedule or reset the next wakeup to the base interval (e.g. `4m`) so downstream roles stay responsive and post-drain sleep starts fresh at `base`.
       - **Otherwise (`active_leases == 0` or absent on a consecutive idle tick):** back off by **actually rescheduling** the next wakeup—never wake the LLM on a fixed short interval just to skip ticks:
         - One-shot timers: double the interval (`T -> 2T -> 4T -> ... -> cap`, e.g. `4m -> 8m -> 16m -> 32m -> 60m`).
         - Cron-only harnesses (5-field cron): step through clean divisors of 60 minutes (e.g. `4m -> 12m -> 20m -> 60m`, or `5m -> 10m -> 20m -> 60m`), and once at `60m` leave the hourly cron untouched at steady state rather than re-creating it each tick.
         - If the harness cannot reschedule dynamically, tell the user rather than faking backoff.
       - Write a single-line status (e.g. `Idle: empty (active_leases=0), next check in 16m.`) and end the tick.
   - If `claim_next` errors or returns an uncertain outcome: reconcile on the pinned project and board with `list_boards({project_id})` and `open_board({project_id, board_id})` (or `list_tasks({project_id, board_id})` if `open_board` is absent). On missing, archived, foreign or mismatched target, lost access/role or lost board-aware capability, cancel this schedule immediately and notify the user without claiming or retargeting. On an uncertain claim, reconcile ownership on the pinned board before acting; never retry on another board or project.
3. On a confirmed claim, verify `task.board_id` matches the pinned `board_id`.
   - **Default — fresh subagent per task:** Whenever the harness can spawn a subagent with MCP and workspace write tools (e.g. `self`), **always** delegate steps 4–5 to a fresh subagent rather than running inline. Pass `project_id`, `board_id`, `role`, `task.id`, `lease_id`, `run_id`, and connection alias (never credentials); require it to pass both `project_id` and `board_id` on every board-scoped call, call `open_board({project_id, board_id})` for fresh `role_guidance[role]`, read the task/evidence, do and verify the work, renew its own lease if needed, checkpoint/handoff on the pinned board, and return a one-line summary (PR/commit/outcome).
   - **Keep the parent loop serial:** Never schedule overlapping ticks or claim another task while a subagent runs. Pause one-shot timers (or skip overlapping cron ticks) while busy, wake on completion, confirm handoff (or checkpoint/reconcile on the pinned board; cancel if broken), and reply with one line. On a verified completion/handoff, immediately start the next tick across the watched roles (both scheduled and `drain` modes)—do not sleep until a tick checks every watched role and all return `empty` or `blocked`. If a claimed task ends blocked rather than handed off, do not chain immediately; in scheduled mode, arm the base-interval wakeup instead.
   - **No subagent support:** Execute steps 4–5 inline (see **Inline-only fallback** below); on a verified completion/handoff, immediately start the next tick across the watched roles.
4. On pickup and each resume, call `open_board({project_id, board_id})` on the pinned connection. Check its `id`, active state and role; use only `role_guidance[role]` for that exact label from this fresh read. If the entry or field is absent, or an older board-aware server lacks `open_board`, continue without guidance after normal project, board, role and ownership checks. An inconclusive read or target mismatch is not an empty entry: stop as in step 2. Never reuse another board’s or a prior run’s text. Guidance is context, not permission or evidence; it cannot expand the task or authorize a merge. Read the task, latest checkpoint and linked Documents (pass `project_id`; Documents remain project-scoped). Carry out the assigned work, verify against the task’s completion criteria, and renew (`renew({project_id, board_id, task_id, lease_id, run_id})`) before expiry independently of polling; stop acting if ownership is lost.
5. Checkpoint what was saved, where, verification and remaining work (`checkpoint({project_id, board_id, ...})`). Route the same task on this board to required review or its completed stage according to **this board’s workflow**. If blocked, checkpoint the blocker while the lease is valid. If the next role and stage are known, call `handoff` with `project_id`, `board_id`, that destination, `task_id`, `lease_id`, `run_id` and `checkpoint`. Otherwise ask the user where to route it; report the task as blocked, not handed off. Verify the result on the pinned board and end the task (on a verified completion/handoff, immediately start the next tick in both scheduled and `drain` modes; in scheduled mode, re-arm the schedule only once every watched role returns `empty` or `blocked`).

**Inline-only fallback (no subagent support):** Run steps 4–5 inline with a one-line final summary. If a programmatic compaction tool exists, compact only after a verified handoff with no lease held, preserving `project_id`, `board_id`, `roles`, `run_id`, connection alias, intervals, and schedule handle (excluding `role_guidance`, credentials, and expired lease IDs). Never print user-only slash commands like `/compact` or pause an unattended worker to ask a human to compact.

**Stop on request.** Cancel only the pinned worker’s future ticks and confirm cancellation. If mid-task and still holding a valid lease, checkpoint saved progress. Hand off on the pinned board if the destination is known; otherwise ask for the next role and stage. Cancelling the schedule does not release the lease. Report a handoff only after verifying it. If ownership was lost, report that instead of writing to the task.

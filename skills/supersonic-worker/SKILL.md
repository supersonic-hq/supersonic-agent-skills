---
name: supersonic-worker
description: Run a Supersonic worker for one role at a chosen interval, handling at most one task per tick.
disable-model-invocation: true
---

# Run a scheduled worker

Accept shorthand or plain language, in either order. These all mean the same thing:

- `/supersonic-worker reviewer 10`
- `/supersonic-worker reviewer 10m`
- `/supersonic-worker every 10 minutes, check the reviewer queue`

If the interval is omitted, use 5 minutes: `/supersonic-worker reviewer` is equivalent to `/supersonic-worker reviewer 5m`. A bare number means minutes. Accept explicit durations such as `90s`, `1h` or `half an hour`. If the scheduler cannot represent the requested cadence, offer a supported interval rather than silently rounding.

**Start.** Use the supplied role and interval without asking again. Check the connected project and role queue; ask only if the role is missing or an input is invalid. Check that this harness can wake an agent with project access and run ticks serially. Use its native recurring prompt, or rearm a one-shot wakeup after each tick. Reuse a matching schedule for this worker rather than starting a duplicate. If scheduling is unavailable, explain the limitation and offer a single tick instead.

**Schedule the tick, not the setup.** Give the callback the tick instructions below, the expected project identity and the role. Keep credentials and lease IDs out of scheduled prompts. Report the verified cadence, whether the harness must stay open, and how to cancel this worker’s schedule.

## One tick

1. Check that the authenticated project still matches. Stop the schedule and notify the user if access or scope has changed. Skip this tick if the previous one is still running; never catch up missed ticks in a burst.
2. Use the same non-secret `run_id` throughout this execution and a different ID for independent sessions. Call `claim_next` once for the configured role. If empty or blocked, end the tick and wait for the next scheduled wakeup. If the claim outcome is uncertain, reconcile ownership before doing any work.
3. On a confirmed claim, read the task, latest checkpoint and linked Documents. Carry out the assigned work and verify it against the task’s completion criteria. Renew before lease expiry during long work; the polling interval is not a lease renewal. If ownership is lost, stop acting on the task.
4. Record what was saved, where to find it, what was verified and what remains. Hand off the same task for review if required, or to its completed stage if the criteria are met. If blocked, checkpoint the blocker and use the project’s configured handoff or release path. Verify the result before reporting it. End the tick here, even if more work is ready.

**Stop.** On request, cancel only this worker’s future ticks and confirm cancellation. If mid-task, checkpoint saved progress and release or hand off while the lease is valid.

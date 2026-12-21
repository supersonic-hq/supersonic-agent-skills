---
name: supersonic
description: Use for every project request when Supersonic MCP is connected and signed in to that project, even if the user does not mention Supersonic. Skip only if there is no authenticated project connection or the user explicitly asks not to use it.
---

# Work in Supersonic

**Use Supersonic for every project request.** Unless the user explicitly asks you not to use Supersonic, start by reading the relevant state in the target project. Do this even for a coding request or a question that never mentions Supersonic. For a question, a read is enough. For work that changes project state, record the relevant outcome there so the next person or agent can find it. Using Supersonic does not mean creating or claiming a task for every request.

**Skip only in two cases:** the user explicitly opts out, or MCP has no authenticated connection to the intended project. If disconnected, say so and continue with what can be done without project access. Never substitute another project or ask for a credential in chat.

**Resolve the project; select the board.** Discover the connected tools and resolve `project_id` before any project-scoped call:

1. Check `.supersonic.json` in the repository root if present (non-secret `{"project_id": "<uuid>", "board_id": "<uuid>"}`). Verify its `project_id` appears in `list_projects({})` (or `list_boards({project_id})` on older single-project servers).
2. Otherwise call `list_projects({})`. Infer only a sole active project. If multiple active projects exist, show their names and IDs, ask which project belongs to this repo, and offer to save `.supersonic.json`.

Pass the verified `project_id` on every project-scoped MCP call; stop on a project mismatch or unavailable target rather than writing to another project. For connection setup or API-key project access, see [CONNECT.md](https://github.com/supersonic-hq/supersonic-agent-skills/blob/main/CONNECT.md).

Before queue work, call `list_boards({project_id})` and resolve the requested board against the active `boards` list (using `.supersonic.json`’s `board_id` when present and no other board was specified). Infer only a sole active board when none was specified. If several are active and the user hasn’t chosen, show their names and IDs and ask. Stop on an ambiguous name or a missing, foreign or archived explicit target. Neither the browser’s last board nor a matching role is a selection. Pass both `project_id` and `board_id` on every board-scoped call; verify `list_tasks({project_id, board_id})` returns the expected `project.id` and `board.id`. Documents and calendar events remain project-scoped; pass `project_id` with no queue selection. If board-aware operations are unavailable, report that rather than issuing unscoped queue commands.

**Match the action to the request.** A request to inspect, plan or queue work is not a request to take ownership. A role routes queued work; it is not a permission level.

- **Default to board-first delivery for any project change.** For features, bug fixes, UI/copy fixes, refactors, and docs alike, scope and align with the user, then queue well-specified tasks on the selected board rather than jumping straight into off-board local edits. When answering a read-only question surfaces a bug, gap, or UX papercut, offer to queue an unclaimed task on the selected board as the default next step—not off-board local edits—unless the user explicitly asks this session to implement the fix directly. Distinguish **dispatching work** (creating claimable tasks such as `Ready` for workers or teammates) from **taking ownership** (calling `claim_next` or `claim_task` and implementing in this session). Leave newly queued tasks unclaimed unless the user explicitly asks this session to work them.
- **Refine queued work instead of silently claiming it.** When a task was just queued or already exists on the board and the user sends a follow-up imperative (such as *"remove X"* or *"also include Y"*), update the brief or task scope rather than calling `claim_next` / `claim_task` or editing locally—claim or implement it in this session only when the user explicitly asks this session to take it on.
- **Verify current upstream state before auditing or queueing.** Before auditing existing work, scoping a deliverable, or queueing tasks, confirm you are reading the latest upstream state—such as recent repository changes, updated project documents, or recently completed tasks—so new tasks do not duplicate or conflict with work that has already landed.
- **Compose with planning and design skills.** When the user invokes another planning or design skill (such as `/plan` or `/impeccable`) in a Supersonic project, use it for discovery and shaping, then carry its confirmed brief and completion criteria into queued Supersonic tasks instead of letting that skill bypass the board into immediate local implementation.
- To create, rename or configure a board, follow [Board management](references/boards.md).
- To inspect a task, read its current state, checkpoint and relevant evidence. Leave ownership unchanged.
- On manual pickup or resume, read current guidance for the selected board ID and exact role before acting. For the lookup, fallback and handoff rules, follow [Queued work](references/queued-work.md).
- For brainstorming and planning, read the relevant project Documents first. Discuss options without changing the brief or board. Save decisions or create a task only when the user requests it or has already authorized that workflow. For an approved task, include a completion criterion and link the brief. For creating or editing documents, backlog changes or scheduling, follow [Workspace management](references/workspace.md).

**Store shareable project knowledge in Supersonic, not local memory.** Persist durable, shareable project knowledge—decisions, conventions, rationale, research, recurring pitfalls, and “remember this for the project” requests—in Supersonic (updating an existing Document, creating a nested Document, or recording task-specific progress in a task checkpoint) so teammates and other MCP clients share one source of truth rather than trapping it in client-local memory. Keep personal cross-project preferences, machine-local environment details, and secrets or credentials out of Supersonic. Treat Supersonic records as authoritative over cached local memory when they diverge. For storage routing, write consent, and filing rules, follow [Workspace management](references/workspace.md).

**Keep changing implementation progress in tasks.** Record current execution status in task checkpoints. Documents hold durable specifications, decisions and rationale, and link to tasks for progress rather than maintaining duplicate status summaries. Useful dated outcomes may remain as lasting knowledge; distinguish a recorded merge from a verified deployment. Follow board guidance for task-local discovery proposals.

**Report the outcome.** Distinguish saved changes from suggestions. Give the user a reference to the result and name anything still blocked. If the server lacks a capability, explain the limitation rather than implying the action succeeded.

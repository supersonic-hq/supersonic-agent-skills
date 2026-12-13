---
name: supersonic-init
description: Use only when the user asks to initialize or set up a Supersonic project. Agree on its first outcome and configure the chosen board’s roles and workflow.
disable-model-invocation: true
---

# Initialize a Supersonic project

1. **Establish scope.** Discover the connected tools. Ask what outcome the user wants, who will do and review the work, and what counts as finished. Distinguish three requests:
   - **New project:** ask the user to approve **Let the agent create one new project** during connection. An existing-project grant cannot create a different project. Before creation it cannot read existing projects. After creation it is bound to the new project; it cannot create a second one.
   - **New board in an existing project:** keep the project grant. Verify `list_boards({}).project_id` against the intended project. Use `create_board`, not `create_project`. A board is not a new OAuth scope.
   - **Existing board:** verify the same project ID, then resolve the intended active board from `boards`. With no choice, infer only a sole active board. With several, ask for a choice by name and ID; stop for an ambiguous name or unavailable explicit target. If Pi opens a different **project**, follow [Two projects in Pi](https://github.com/victor36max/supersonic-agent-skills/blob/main/CONNECT.md#two-projects-in-pi) before suggesting reauthorization.

2. **Agree before writing.** Show the project, board, roles and ordered stages. Walk one task from its claimable stage through review (if needed) to a completed stage. Roles route work on this board; they do not grant access. Confirm what to create or change and the outcome, scope, success criteria and open questions to save in the project brief.

3. **Apply only the approved setup.** For a new project, call `create_project({name, workflow})` after approval. Its returned `id` is the **project ID**. Verify it against `list_boards({}).project_id`; select the default board created with the project, not a second board. For a new board with an agreed workflow, call `create_board({name, workflow})` once. Use `create_board({name})` only when the user chose project defaults. If the tool cannot accept the requested workflow at creation, explain the limitation before creating anything. Verify the returned board ID and workflow. If a create outcome is uncertain, inspect the project and directory before retrying. Stop on mismatch.

   For an existing board, read `open_board({board_id})`. Reuse matching roles and stages; for an approved change submit `update_workflow` with this explicit `board_id`, only the observed `roles`, `statuses` and `stage_order` as `base`, and the approved proposal. For in-use replacements, conflicts, or archiving and restoring a board, follow [Board management](https://github.com/victor36max/supersonic-agent-skills/blob/main/skills/supersonic/references/boards.md). If the necessary tool is missing, stop at that step and report what remains; do not fall back to project-wide queue writes.

4. **Save the agreed brief.** Documents belong to the project. Update the relevant passage of the existing brief, or create one if needed. When the user has approved putting a deliverable on the board, create the task on the chosen `board_id` with its role, stage and verification criterion; link the project brief as evidence on that same board. If the team is still exploring, the brief is enough.

5. **Verify.** Reread `list_tasks({board_id})`: compare `project.id`, `board.id`, roles, stage order and kinds with the agreement. Read back the brief and any task you created. Report the project, board and brief references, verified results and unfinished steps. After partial setup resume by ID rather than recreating the project or board.

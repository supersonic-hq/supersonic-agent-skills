---
name: supersonic-init
description: Use only when the user asks to initialize or set up a Supersonic project. Interview them, create the approved project, and configure its roles and workflow.
disable-model-invocation: true
---

# Initialize a Supersonic project

The deliverable is a real project with an agreed workflow and roles, not a setup document. Discover what the connected MCP server supports and what the current identity is authorized to do. For a new project, ask the user to authorize creation of one project during connection. An existing-project grant works only on its board; a one-new-project grant binds to the board it creates. If Pi already opens another board or the expected grant is missing, consult [Two projects in Pi](https://github.com/victor36max/supersonic-agent-skills/blob/main/CONNECT.md#two-projects-in-pi) before suggesting logout or reauthorization. Do not ask the user to build the project first.

1. **Interview for the first outcome.** Ask what the project is called and what it should deliver first. Then ask who does the work, who reviews it (if anyone), and how they know it is finished. Ask only for decisions not already clear. If a project with that name is visible, confirm whether to use it or create a distinct project.
2. **Agree on a small workflow.** Show the project name, roles, and stages in order. Walk one example task through them: who can take it, where it goes for review if needed, and when it is complete. Roles route queued work; they do not grant access. Choose roles for delivering or reviewing outcomes. When the interview produces a brief, show what you will save in the project's Documents: the agreed outcome, scope, success criteria and any open questions. Confirm the workflow and brief before writing.
3. **Create and configure.** Create the approved project unless the user chose an existing one. Before configuring the workflow or saving the brief, call `list_tasks` on the intended connection. Its `project.id` must match the ID returned by creation, or the user's board ID for an existing project. Stop on mismatch. Reuse matching defaults; preserve existing work. If setup stops partway through, identify what was saved and resume against that same project rather than creating a duplicate.
4. **Save the agreed brief in Documents.** Look for an existing project brief and update the relevant passage, or create a document if none exists. Keep proposals, decisions and open questions in the brief. When the user agrees a deliverable is ready for the board, create a task that names the result, states how to verify it and links to the brief. If the team is still exploring, the brief is enough.
5. **Verify the result.** Read back the project, roles, ordered stages and any brief you saved. Give the user the project and brief references, explain how the first task would move through the workflow, and distinguish verified changes from anything outstanding.

If MCP lacks an authorized setup capability, ask the user to perform only the missing step in Supersonic and connect the resulting project if needed. Resume verification from there. A written plan, a role name in a document, or a change to an unrelated connected project is not a substitute for setup.

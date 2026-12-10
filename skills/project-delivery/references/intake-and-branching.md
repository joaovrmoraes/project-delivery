# Intake, branches and merges

## Where the work comes from

- An issue tracker item (GitHub Issues, Jira, Linear, Plane...) when the
  project uses one. Read it, and ask before writing anything back to it.
- A direct request from the user.

## Where it goes: always ask

Never assume. Typical cases:

- A bug fix straight to production.
- A small feature straight to production.
- Built on dev but pointing at production resources.
- Built on dev, promoted to production later.

The answer decides the base branch (dev, qa, main/master...) and which
resources the local run may touch.

## Branches

Two shapes. The plan proposes one by size and the user approves it.

| Level | Normal delivery | Large delivery (big story or epic) |
|---|---|---|
| 0 | Epic branch, from the chosen base | Epic branch, from the chosen base |
| 1 | One branch per lane, from the epic | One branch per story, from the epic |
| 2 | — | One branch per task, from its story |

- The epic holds the delivery; everything integrates into it.
- Several level-1 branches run in parallel, and several level-2 tasks run in
  parallel inside each story.
- Merges go up one level at a time: task → story → epic.
- One orchestrator, at level 0, plans and dispatches every level. It writes a
  handoff file at the end of each phase so a long run never depends on one
  growing context. The next orchestrator knows only what is in it, so it
  holds: the run folder and `run.json`; the phase reached and the next step;
  what the user approved and decided, with dates; open questions; and every
  standing instruction the user gave in the conversation (what never to
  publish, what to ask before, what not to touch), word for word. It is the
  run's working memory: keep it as `handoff.md` in the run folder, update it
  at each phase, and delete it at close, once the report and the memory offers
  have kept what is worth keeping.
- **Naming**: follow the project's pattern (check `git branch -a` and recent
  merges). With no pattern, propose one, for example
  `<task-id>/<type>/<short-summary>`, and ask.

## Pull requests

Follow the project's PR template and commit semantics. With none, ask which
convention the user's other projects follow, and use it. Open a PR only when
the user asks.

## Who merges

| Merge | Who |
|---|---|
| Task → story (level 2 → 1) | The orchestrator, after the task's tests pass (and both reviews, for a risky task: see `review.md`) |
| Lane or story → epic (level 1 → 0) | The orchestrator, after its tests and both reviews pass |
| Epic branch → dev, qa or production | The user |

Every merge is followed by local CI on the receiving branch, and the
orchestrator resolves conflicts. The orchestrator never merges into an environment branch, never pushes and
never deploys unless the user asks in this conversation.

## After merging

- If the merge needed a non-trivial conflict resolution, send that resolution
  to both reviewers before going on. Ask the user about conflicts you cannot
  resolve with confidence.
- Re-run local CI on the receiving branch, and the simulation when it is the
  epic.
- Remove the merged worktree and close its terminals.

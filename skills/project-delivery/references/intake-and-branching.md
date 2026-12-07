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

- **Epic branch**: derived from the chosen base. It holds the delivery; stories
  and tasks integrate into it.
- **Lane branches**: one per worktree, branched from the epic branch.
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
| Lane branch → epic branch | The orchestrator, after the lane's tests and both reviews pass, handling conflicts and re-running local CI after each merge |
| Epic branch → dev, qa or production | The user |

The orchestrator never merges into an environment branch, never pushes and
never deploys unless the user asks in this conversation.

## After merging

- If the merge needed a non-trivial conflict resolution, send that resolution
  to both reviewers before going on. Ask the user about conflicts you cannot
  resolve with confidence.
- Re-run local CI and the simulation on the epic branch.
- Remove the lane's worktree and close its terminals once it is merged.

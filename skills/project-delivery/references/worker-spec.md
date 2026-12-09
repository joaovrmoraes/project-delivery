# Worker spec

Every worker gets a written spec. Review it before dispatching: a worker may
rightly refuse a wrong spec, so reviewing it is not a formality.

## Template

```markdown
# <id> <title>

Goal: <one or two sentences>
Branch: <lane branch>, worktree <path or selector>, based on <epic branch>
Agent: <agent / model / effort, from the personal layer (frontend_developer for front-end units, when set) or chosen for this unit>

## In scope
- ...

## Out of scope
- ...

## Acceptance
- <observable result 1>
- ...

## Test commands
- <exact commands: typecheck, lint, unit, e2e>

## Report
Write your report to <path>: what changed, commands run with their output
summary, open questions, deferred decisions taken.

## Constraints
- Follow the project's conventions, libraries and architecture (baseline: <link>).
- Write tests first for new logic; run the test commands before reporting done.
- Critical decision (schema, API contract, auth, data, infra, big dependency,
  recurring cost): stop and ask the orchestrator.
- Packages: add or upgrade only these: <approved packages>. Need another one?
  Stop and ask the orchestrator; the lane's gate fails on any other.
- Install nothing outside this worktree (no global installs, no `curl | sh`).
- Do not write to any memory store, notes app or knowledge base.
- Do not push, open PRs, or merge into any environment branch.
- Never print secrets; filter the output of tools that may echo credentials.
- Supporting skills you may use: <enabled kit skills relevant to this unit>.
```

## Notes

- Parallel workers never own overlapping paths.
- Pass long specs through a file or a quoted heredoc, and check their size
  before dispatching.
- Fill `<approved packages>` from `run.json`; write "none" when the lane adds
  none.
- If the agent is sandboxed and cannot commit or run the full suite, the
  orchestrator does it after the worker finishes.

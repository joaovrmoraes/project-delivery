# What counts as tested

Tests run before any integration. A lane is tested when all of these hold, in
this order:

1. **Local CI.** Type-check, lint, build, tests and every other verification
   step of the project's CI, run locally. Read the CI configuration and
   reproduce those steps, so an error never reaches the repository for the
   cloud CI to send back. Never run publish, release, upload, deploy or
   migration-on-shared-resources steps: they are not verification.
2. **TDD.** New logic gets its tests first. Bug fixes get a test that fails
   before the fix and passes after.
3. **End to end.** The e2e suite, plus new e2e cases for the delivered flows.
4. **Evidence.** Each command and a summary of its output go in the report.
   "Passed" without the command is not evidence.
5. **Simulation.** Run the system with everything pointing at local resources
   and use it like a user or a client system would: open screens, click
   through the flows, call the endpoints, try the edge cases, watch logs and
   console for errors. Use the IDE's browser when there is one.

The `developer` runs 1 to 4 in its lane; the `tester` writes the new e2e
cases; the `simulator` runs step 5.

## Rules

- The run's definition of done (phase 0) decides which checks apply. A check
  that does not apply to a lane (for example e2e for a documentation-only
  change) is marked "N/A" in the report with the reason, never silently
  skipped.
- Parallel lanes must not clash: give each worktree its own ports, database
  or schema name and container project name, or run the simulation one lane
  at a time and once more on the integrated epic.
- Never point a local run at production resources unless the user decided so
  at intake.
- Tool output folders (for example `.playwright-mcp/`, screenshots, traces)
  go in `.git/info/exclude` or the project's ignore file, never in a commit.
- Before closing, follow the README from a clean checkout: install, seed or
  sample data, run, sign in with the demo account if there is one. A step the
  README misses is a finding.
- When a test passed against a fake or a mock, validate the design against
  real data in read-only mode before closing it, when that is possible and
  allowed.
- If something cannot be tested locally, say so plainly and say what would be
  needed. Never report it as tested.
- A failing test becomes a fix task for the owning lane. A simulation problem
  goes back to the orchestrator, which dispatches a worker to fix it.

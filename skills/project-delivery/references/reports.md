# Reports and dashboards

Use the agent's report and dashboard skills whenever a result is better read
as a page than as chat: the plan, the baseline, test evidence, the closing
report.

- **Visual context:** match the project's own theme, colors and typography.
  If the project has none, use a neutral dark base.
- **Numbers:** check them against the expected totals before showing them.
  Compare honestly, and put the action next to the problem.
- **Delivery:** a local file by default. Publish or share only when the user
  wants it.

## Closing report (phase 7)

- What was delivered, and on which epic branch.
- Evidence: tests and simulation, with commands.
- Review findings and how each was resolved.
- Deferred decisions taken, for the user to confirm or overturn.
- Open issues and follow-ups.
- Estimate vs actual time.
- Token usage from `scripts/usage.py <project> --since <run date>`: rows are
  per worktree and model; map them to roles with the plan, and name the
  largest consumer and why. When other sessions share the checkout, add
  `--session <first characters of your session id>` so the orchestrator row
  is yours alone. Add `--wakes` to show what woke the orchestrator (person,
  IDE notices, background tasks) and its cache use. A wake's share counts all
  work done until the next wake, so the IDE notice share is a ceiling on
  heartbeat cost, not a measure of waste; it should still be small. Add the agents' own cost counters and usage limits
  when they show them.
- Next step: the epic branch is ready for the user to merge into the chosen
  environment branch.

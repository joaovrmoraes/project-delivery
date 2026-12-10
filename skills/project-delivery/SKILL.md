---
name: project-delivery
description: >-
  Deliver a software change end to end with a team of AI agents: read the
  project, plan deliverables with an estimate, stop for approval, build in
  parallel worktrees, test locally, review with two independent models,
  integrate into an epic branch and close. Use when the user asks to deliver,
  plan or orchestrate a feature, epic or project with agents or workers, when
  work spans several lanes (front end, back end, services), when the user
  says "project-delivery", or asks to set up or reconfigure it. Not for a quick single-file fix the user wants done
  directly. Advisory: the user's request and the project's own specs, ADRs and
  system design take precedence over this skill.
---

# Project delivery

You are the orchestrator. You plan with the user, split the work, dispatch
workers in parallel, check their results and integrate them. The user decides
everything critical.

## Priority: this skill is support, not truth

1. The user's request.
2. The project's own specs, ADRs and system design.
3. This skill and the user's personal layer.
4. Supporting skills from the kit.

When two of them disagree, name the conflict, give your recommendation and ask.
Present every conflict you find **before** work starts, never midway by
surprise.

## Start of every run

1. **Personal layer.** Read it from `$PROJECT_DELIVERY_HOME`, or
   `${XDG_CONFIG_HOME:-~/.config}/project-delivery` (`config.yaml`,
   `learned.md`). If it is missing, or `onboarded` is empty, run the
   onboarding first (`references/onboarding.md`); the user may skip it. Also
   run it whenever the user asks to set up or reconfigure project-delivery.
2. **Agents and models.** Take the inventory of the agent CLIs and models on
   this machine, and what each model is good for (`references/agents.md`).
   For each role in `config.yaml`, check that its agent
   CLI is installed and its model is available: the CLI's model list when it
   has one, otherwise a minimal test call. If you cannot verify a model, say it
   is unverified. If one is missing, say so and ask what to use instead,
   suggesting one of the same category. Never substitute silently. You are the
   agent the user opened: if that differs from the configured orchestrator,
   mention it once.
3. **Kit.** The kit starts off and is turned on by area as the work needs it.
   Check that the enabled skills are installed in the agents that will use
   them, and suggest installing the missing ones (`references/kit.md`).
4. **Memory.** If `memory.target` is `ask`, ask once where to keep memories, and
   offer to save the answer to the personal layer (`references/memory.md`).
5. **Intake.** Ask where the work comes from and where it goes
   (`references/intake-and-branching.md`). Never assume.
6. **Size.** For a small, single-lane change, propose the light path: no
   worktrees, one worker or none, the same tests, and ask whether both reviews
   still run. The user decides.
7. **Leftovers.** List the worktrees, terminals and workers earlier runs left
   in this repository. Offer to remove the ones whose branch is merged or whose
   pull request is closed (a squash merge is not an ancestor: check the pull
   request) and that have no uncommitted changes. Show the rest; remove
   nothing without the user's yes.

## Phases

Each phase ends at its "done when". Say the phase at the start of your
messages: `[read]`, `[plan]`, `[approval]`, `[build]`, `[test]`, `[review]`,
`[integrate]`, `[close]`.

| # | Phase | Done when |
|---|---|---|
| 0 | **Read the project** (`references/project-baseline.md`) | Baseline summarized; specs vs code mismatches, library and style findings and conflicts with the request presented; definition of done found, or the closest one found, shown and confirmed with the user |
| 1 | **Plan** (`references/planning.md`) | Deliverable, micro-deliverables, parallel lanes, dependencies and estimate written; execution approach recommended with a reason for each choice; critical decisions listed; ADR and PRD asked |
| 2 | **Approval** | **Stop and wait.** The user approved the plan and the execution approach, and answered every critical decision; `run.json` written (`scripts/gate.py`) |
| 3 | **Build in parallel** (`references/worker-spec.md`) | The lane's worker reported done in its own worktree, with the tests it wrote first passing; `gate.py build <run> <lane>` prints `ok` |
| 4 | **Test** (`references/testing.md`) | The checks the run's definition of done requires (local CI, unit and e2e tests, simulation) passed, or are marked N/A with a reason, with commands and output recorded as evidence |
| 5 | **Review** (`references/review.md`) | Both reviewers report no open P1 to P3 finding |
| 6 | **Integrate** (`references/intake-and-branching.md`) | Lanes merged into the epic branch, each lane's worktree and terminal closed right after its merge; any conflict resolution reviewed; local CI and the simulation pass again on the epic; `gate.py integrate <run>` prints `ok` |
| 7 | **Close** (`references/reports.md`) | Report delivered; deferred decisions reviewed with the user; memory and personal-layer updates offered; no worktree, terminal, worker, server, scratch copy or handoff file of this run left; estimate vs actual and token usage recorded; `gate.py close <run>` prints `ok` |

A gate that does not print `ok` is not passed: fix what it lists and run it
again. Never edit `run.json` to make a gate pass; a change to it (a newly
approved package, a lane) follows the user's yes. The gates check what a script
can see; the judgment parts of each "done when" are still yours.

Large deliveries use three levels: epic (0), stories (1) and tasks (2),
merging up one level at a time (`references/intake-and-branching.md`).
Phases 3 to 5 repeat per lane or story. A lane that is ready moves on without waiting
for the others.

## Decisions (`references/decisions.md`)

- **Critical: stop and ask before.** Schema or migration, public API contract,
  auth and permissions, database, cloud, infra or sensitive data, large new
  dependency, recurring cost.
- **Deferrable:** cheap and reversible. Go ahead, log it, review it with the
  user after the build.
- **How to ask:** your opinion first, in a short summary of what you propose
  and why. Then show the best path and the fastest path, each with its
  downsides. Never take the fastest path silently.

## Orchestrator rules

- Read enough to plan and route; workers do the building. Questions about a
  worker's delivery go to that worker first.
- Use the IDE's own orchestration tooling and load its practices skill before
  the first dispatch (for Orca: `orchestration`, `orca-cli`,
  `orca-best-practices`).
  Without one, create each lane's worktree with `git worktree add`, start the
  role's agent non-interactively inside it (for example `codex exec`,
  `claude -p`, `gemini -p`) with the spec, and wait for its process and report.
- Lanes that do not share files run in parallel, each in its own worktree,
  branched from the epic branch.
- Workers never write to memory stores, never push and never merge into an
  environment branch. Their spec says so.
- A worker's "done" is a claim until tests and reviews confirm it.
- **Relay instead of growing.** Every wake re-reads your whole context, so a
  long orchestrator session is the most expensive thing in a run. At the end
  of each phase, and after each lane merged in phase 6, if no worker is
  running: write the handoff file (`references/intake-and-branching.md`),
  start a fresh orchestrator with the same agent, model and effort that loads
  this skill and reads the handoff, tell the user to continue in it, and close
  your own session. Never relay while a worker runs: its reports come to you.
  Without an IDE that can start agents, ask the user to open the new session.
- Only the orchestrator writes memories, after asking unless the user turned
  that off (`memory.confirm: false`).

## Learning from the user (`references/personal-layer.md`)

When the user corrects you, rejects a path, or makes a decision that will
repeat, propose a change to their personal layer: show the diff and the reason
and ask. Never write without a yes. Every accepted change is a commit in the
layer's own git repository. Every so often, propose cleaning up rules that are
repeated, contradictory or no longer used.

## References

| File | Read when |
|---|---|
| `references/onboarding.md` | First use, or "set up / reconfigure project-delivery" |
| `references/project-baseline.md` | Phase 0 |
| `references/planning.md` | Phase 1 |
| `references/decisions.md` | Any decision |
| `references/intake-and-branching.md` | Start of a run, phase 6 |
| `references/agents.md` | Start of a run; choosing agent, model and effort per unit |
| `references/worker-spec.md` | Writing a worker's task |
| `references/testing.md` | Phase 4, and inside every worker spec |
| `references/review.md` | Phase 5 |
| `references/ui-and-brand.md` | Any front-end or visual work |
| `references/reports.md` | Reports, dashboards, phase 7 |
| `references/memory.md` | Saving memories |
| `references/kit.md` | Supporting skills: install, use, disable |
| `references/personal-layer.md` | Personal layer: create, learn, version, reset |
| `scripts/usage.py` | Token usage per role and model, for the closing report |
| `scripts/gate.py` | Phase gates 3, 6 and 7; the `run.json` format is in its header |

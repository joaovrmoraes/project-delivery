# Phase 1: plan

## The plan contains

1. **Deliverable**: what the user gets, in one or two sentences.
2. **Micro-deliverables**: small units, each with its own acceptance criteria
   and verify commands.
3. **Lanes**: front end, back end, services, tests, docs. Work that does not
   share files runs in parallel, each lane in its own worktree.
4. **Dependencies**: which unit waits for which. Show them as a flow:

   ```
   now:          A back end    B front end    C tests (e2e)
   after A,B:    D review A    E review B
   after C,D,E:  F integrate + simulation on the epic branch
   ```

5. **Execution approach**: you have read the project and know more about the
   work than a default does, so recommend how to run it and ask whether the
   user agrees. Cover the lane split and how many workers run at once, the
   agent and model per unit, the review depth per unit (by risk), worktrees or
   one checkout, and the tools. Give one line of reason for each choice. The
   personal layer's roles are the defaults (`developer` builds, `tester`
   writes e2e tests, `simulator` runs the simulation, `reviewer_a` and
   `reviewer_b` review, `research` investigates; front-end units use
   `frontend_developer` when it is set). Pick a cheaper or stronger one when
   the unit justifies it, and name every departure from the defaults or from
   a learned rule, so the user can accept or overturn it.
6. **Estimate**: give your own estimate and its basis, counting agent build
   time, test runs, review rounds and orchestration overhead. When you have no
   basis, say so and give your best guess anyway. At close, record estimate vs
   actual so future estimates improve.
7. **Packages**: every new or upgraded package the work needs, each with its
   due-diligence result (`kit.md`), small ones included. Once approved they go
   into `run.json`'s `approved_packages`; `gate.py` fails a lane that adds
   anything else.
8. **Critical decisions** that must be answered before the build
   (`decisions.md`).
9. **Deferrable decisions** you expect to take during the build.

## At approval

Write `run.json` in the run's state folder,
`${XDG_STATE_HOME:-~/.local/state}/project-delivery/<project>/<run>/`, even
when the plan itself lives in the project: the gates and the compaction
reminder look for it there. Its format is in the header of `scripts/gate.py`.
Record every server you start in `pids` and every scratch copy in `scratch`
as you go.

## Ask, together with the plan

- Write an **ADR** for <the decision you name>? Recommend yes only when there is
  a real architectural choice with alternatives.
- Write a **PRD**? Recommend yes for user-facing features with open product
  questions.

If the user already answered in this conversation, do not ask again.

## Understanding before planning

Interview the user until nothing material is ambiguous: scope, users, edge
cases, constraints. One question per message, unless questions are tightly
linked, each with 2 to 4 options and your recommendation. An interviewing
skill from the kit (for example `grill-me`) can support this; without it, ask
the questions yourself.

## Where plans, specs and reports live

Follow what the project already uses. If it has no convention, ask the user,
or recommend one and explain why. Never commit orchestration files into a
project that does not want them.

Without a convention or a preference, keep run files (plan, worker specs and
reports, deferred decisions, evidence) outside the repository, in
`${XDG_STATE_HOME:-~/.local/state}/project-delivery/<project>/<run>/`, and tell
workers that path for their reports.

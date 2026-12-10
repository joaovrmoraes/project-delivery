---
name: orca-best-practices
description: >-
  Operating practices for coordinating supervised AI workers in the Orca IDE:
  resolving the CLI, dispatching specs, watching workers, process hygiene,
  sandbox limits, secrets and cleanup. Use alongside project-delivery, or
  whenever you dispatch, watch or clean up Orca workers, worktrees or
  terminals. Complements Orca's own orchestration guide; it does not replace it.
---

# Orca best practices

Lessons from running supervised workers in Orca. The same principles apply to
other IDEs; a skill like this one exists per IDE, named after it.

Orca's own guide is the authority on commands: load it once per session with
`<orca> skills get orchestration` before the first orchestration command.

## The CLI

- Use `$ORCA_CLI_COMMAND` when set, `orca` inside Orca terminals, and
  `orca-ide` on Linux outside them. A bare `orca` there can start the GNOME
  screen reader.
- If the chosen executable fails, report its error and stop. Do not fall
  through to another one.

## Worktree placement

Orca shows worktrees as levels 0, 1 and 2. The orchestrator runs in the
**epic** worktree (level 0) and dispatches every level itself. Every worker
starts with `orchestration worker-start`, so Orca tracks it in the run.

| Level | Worktree | How to create it |
|---|---|---|
| 0 | Epic | The orchestrator's own worktree |
| 1 | Lane (normal) or story (large), child of the epic | `worker-start --worktree new-child --name <lane-or-story> --base-branch <epic-branch>` |
| 2 | Task, child of its story (large only) | `worktree create --name <task> --parent-worktree id:<story's full id> --base-branch <story-branch> --json`, then `worker-start --worktree id:<task's full id>` |

`new-child` makes a child of the orchestrator's worktree, so a level-2 task is
created first with an explicit `--parent-worktree`, then given its worker.

| Who | Placement |
|---|---|
| Reviewers | `--worktree id:<full id of the lane, story or risky task under review>`, read-only spec |
| Story integration check (task merges, local CI) | The orchestrator, in the story's worktree |
| Simulator on the integrated result | `--worktree current` (the epic worktree) |
| Research | `--worktree current`; it edits nothing |

- Always pass `--base-branch`. In Orca, lineage (child of) and the Git base
  are separate decisions: being a child does not make the epic the base.
- A fresh worker does not need a new worktree. Create one only for work that
  edits files in parallel; reviewers and research reuse an existing one.
- Copy worktree ids whole (`<repo-id>::<path>`) from `worktree list --json`;
  a bare repo id is not a worktree id.
- Pick the model per role with `--model` and `--effort` on `worker-start`,
  from the personal layer's roles.
- New child worktrees run the repo's setup by default (`--setup`); keep the
  repository's policy unless the user says otherwise.
- After a task is merged into its story, or a lane or story into the epic,
  remove its worktree (`worktree rm`) and close its terminals. Remove a story's
  worktree only after all its tasks are merged and removed.

## Dispatching

- Pass specs through a file or a quoted heredoc (`<<'EOF'`), so the shell does
  not expand anything inside, and check the spec's size before dispatching.
- If starting a worker fails, read the failure, then fall back to creating a
  terminal and running the agent's non-interactive command in it.
- Advance the author's branch to its final commit before dispatching a
  reviewer, or the reviewer reads the wrong base.
- A worker may refuse a wrong spec. Review specs before dispatching; it is not
  a formality.

## Watching

- Keep a background watcher until the worker's log shows its exit marker
  (for example `exit=`). Wait on messages; read a worker's full output only
  when it has gone silent.
- Wake only for work: wait with
  `check --wait --types "worker_done,escalation,question"`, so heartbeats do
  not end the wait. Heartbeats are liveness checks: look at them only when a
  worker has been silent past the expected time.
- If the IDE still notifies you of a heartbeat, ack it in one command, with no
  commentary and no file reads. Orca sends heartbeats on its own cadence, so
  the ack is the only lever; every wake re-reads the whole context, and in
  measured runs heartbeat wakes were a large share of the orchestrator's cost.
- After a usage limit or a credit reset, check each worker's actual model
  before trusting its output: an agent can fall back to a smaller model
  without saying so.
- Keep the orchestrator's context lean: state lives in the run files, workers
  and subagents do the reading, and you compact or clear between phases when
  the agent supports it. Context size multiplies the cost of every wake.
- Relay to a fresh orchestrator at a quiet point, never with a worker active:
  1. `orca orchestration worker-list --terminal-state active` is empty;
  2. the handoff file is written;
  3. `orca agent launch --agent <agent> --model <id> --effort <level>
     --prompt "Load the project-delivery skill and continue the run from
     <run folder>/handoff.md"`;
  4. read the new terminal until it has loaded the skill and the handoff;
  5. tell the user which tab to continue in, then
     `orca terminal close --terminal "$ORCA_TERMINAL_HANDLE" --tab`.

## Processes and terminals

- Do not open terminals with focus-stealing flags.
- Do not kill by pattern (`pkill -f`): it can hit unrelated processes. Kill and
  wait by PID.
- Close tabs, terminals and worktrees right after their branch is merged.
  They pile up fast. Closing is not done until a listing shows it:
  `orca worktree list` has no child of the run's worktree and
  `orca orchestration worker-list --terminal-state reclaimable` is empty.
- Before closing a run, stop by PID every local server and watcher it started
  (for example a static server used to check an HTML report).
- Scratch copies (a reviewer's checkout with its install, test output) go on
  disk next to the project's worktrees, never in `/tmp`: it is often a small
  in-memory filesystem, and a few parallel installs fill it and stop every
  agent on the machine. The worker that made a copy deletes it when its
  report is written; at close, remove any copy the run left behind.

## Sandbox limits

- Sandboxed agents (for example Codex in its default sandbox) may not be able
  to commit or run the full test suite. The orchestrator commits and runs the
  suite after the worker reports.
- Workers that need network or cloud access need it granted in their launch
  arguments. Ask the user before widening a sandbox.

## Data and secrets

- Never print secrets. Filter the output of CLIs that may echo credentials,
  such as database and migration tools showing a connection string.
- Workers may write to memory stores or notes tools on their own when those
  are connected. Say "do not write to any memory store" in every spec.
- A test that passed against a fake can still fail against the real service.
  Validate against real data in read-only mode before closing a design, when
  allowed.

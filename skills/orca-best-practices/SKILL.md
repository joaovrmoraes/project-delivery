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

## Processes and terminals

- Do not open terminals with focus-stealing flags.
- Do not kill by pattern (`pkill -f`): it can hit unrelated processes. Kill and
  wait by PID.
- Close tabs, terminals and worktrees right after their branch is merged.
  They pile up fast.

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

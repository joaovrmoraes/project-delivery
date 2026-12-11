# Agents and models: what is on this machine, and who does what

The orchestrator picks the agent, model and effort of every unit. It picks
from what is really installed and working, not from memory.

## Inventory (start of a run)

1. **Agent CLIs on the PATH.** Check the common ones (`claude`, `codex`,
   `gemini`, `opencode`, `cursor-agent`, `copilot`, `pi`, `grok`) and any the
   user named.
2. **Models of each CLI.** Use the CLI's own list when it has one; otherwise
   use its documented aliases and confirm them with a minimal test call.

   | CLI | Where the models are |
   |---|---|
   | Claude Code | aliases such as `haiku`, `sonnet`, `opus`, or a full id in `--model`; confirm with `claude -p --model <id> "ok"` |
   | Codex | `~/.codex/models_cache.json`: `slug`, `description`, supported reasoning levels; skip entries whose `visibility` is `hide` |
   | OpenCode | `opencode models` |
   | Cursor | `cursor-agent --list-models` |
   | Gemini CLI, Copilot, others | their `--help`, then a test call with `-m`/`--model` |

3. **What each model is for.** Write one line per model:
   - its tier: light, standard or strong;
   - what it is good at;
   - the effort levels it accepts;
   - which subscription or limit it draws from, and how full that limit is
     when the IDE or CLI shows it.

   Take the strengths from the provider's own description (for example
   "fast and affordable, for easier tasks") and from what earlier runs
   recorded. Mark anything that comes from your own memory as a guess.
4. If the personal layer has a `palette`, choose only from it. An empty
   palette allows everything you found working.

Keep the inventory in the run folder, so later phases and a relayed
orchestrator do not redo it.

## Choosing per unit

- Use the lightest model and effort that will do the unit well. Keep the
  strongest for hard or risky units: schema, auth, data, infra, public
  contracts, or code that is subtle to get right.
- Reviewers run on a different model family from whoever built the unit, and
  never review their own code.
- Reviewers follow the same rule as builders: a trivial change (a rename,
  tests only, docs only) gets a light pair, still from two families. Keep the
  strong pair for risky units.
- Watch the limits. When one subscription is close to its limit, move
  standard work to the other one and say so.
- Name every choice and its reason in the plan's execution approach. The
  user can overturn any of them.
- At close, record which choices worked and which did not (a light model that
  missed things, a strong one that was not needed). Propose that record to
  the personal layer, so the next choices start from evidence.

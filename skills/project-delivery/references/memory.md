# Memory

Whether to keep memories, and where, is the user's choice.

## First run

If `memory.target` in the personal layer is `ask`, ask:

```
Do you want me to save memories of our work (decisions, progress, blockers, ideas, outcomes)?
(a) yes, in <a notes app or knowledge base you use: name it>
(b) yes, as Markdown files in a folder: <path>
(c) no
```

Offer to save the answer to the personal layer, so you do not ask again.

| `memory.target` | Meaning |
|---|---|
| `ask` | Ask on the next run |
| `none` | Keep no memories |
| `markdown` | Markdown files under `memory.path` |
| `<tool name>` | That tool, through its MCP server, CLI or API (`memory.path` = folder or space inside it) |

## What to record

- Project definitions.
- What we are working on.
- Blockers.
- Ideas.
- Outcome: done, cancelled, or waiting on something.

## How

- Only the orchestrator writes. Worker specs forbid it.
- Batch the items and offer them once at the end of a phase, not after every
  step. Write only after the user says yes, unless `memory.confirm` is `false`.
- Search the target first and update an existing note instead of duplicating
  it.
- Never record secrets, credentials, or personal or customer data.

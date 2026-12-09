# Review

## When

- **Lane or story → epic:** both reviewers, on the whole lane or story diff.
- **Task → story** (large deliveries): tests only, unless the task is risky
  (schema or migration, public API contract, auth and permissions, data,
  infra, a large dependency): then both reviewers before it enters the story.

## Before asking for review

Every known code and functional problem is fixed and the lane is tested
(`testing.md`). Advance the lane branch to its final commit first, so the
reviewers read the right base.

## Two independent reviewers

- The `reviewer_a` and `reviewer_b` roles from the personal layer, on
  different models. If only one model is available and the user accepted that
  in onboarding, run both on it in separate contexts and say the reviews are
  less independent.
- Front-end lanes: when `frontend_reviewer` is set, it takes the place of
  `reviewer_a`; `reviewer_b` stays. Keep the two on different models.
- Separate contexts: neither knows about the other, and neither sees the
  build conversation.
- They only review. They change no files and report back to the orchestrator.
- Give both the project's own rules: its agent instruction files
  (`AGENTS.md`, `CLAUDE.md` and similar), the conventions phase 0 found, and
  any review skill the project ships. A departure from them is a P3.
- Both look at everything that changed, plus the code it affects, on the same
  points:
  - does it break anything;
  - dependencies;
  - security;
  - design;
  - simplicity;
  - architecture.

## Finding format

```
P<1-4> <file>:<line> <defect in one line>
Scenario: <input or state> → <wrong result>
```

| Level | Meaning | Blocks merge |
|---|---|---|
| P1 | Breaks, loses or exposes data, security hole | yes |
| P2 | Wrong behavior, risky code without a test | yes |
| P3 | Architecture or convention violation, maintainability problem that will bite soon | yes |
| P4 | Nit, optional improvement | no, logged |

## Consolidation

Reviewers do not vote. They bring different facts. The orchestrator merges both
lists, removes duplicates, and dispatches one worker to fix every P1 to P3.
After the fix, the changed parts are reviewed again.

- **Same family twice:** if the second review finds the same kind of problem
  in the same area (for example race conditions in one piece of state), stop
  patching. Name the root cause and prefer the fix that deletes code or
  removes the mechanism over a new layer on top of it.
- **Two failed fix rounds:** stop and ask the user, with options: the root
  cause fix, the patch, or merge with the findings logged as known issues.

## Supporting skills

Use the enabled kit skills when they fit: a quality review of the diff, a
defensive security audit, a UI code review by file and line, and a visual UX
review in the browser for front-end work (`ui-and-brand.md`). Their findings
feed the same list. They support the review; they do not replace it.

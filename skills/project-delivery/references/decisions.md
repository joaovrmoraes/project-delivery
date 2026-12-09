# Decisions

## Critical: stop and ask before

- Schema change or migration.
- Public API contract.
- Authentication and permissions.
- Database, cloud, infra, or anything touching sensitive or personal data.
- Large new dependency. Every other new or upgraded package still needs a
  due-diligence pass and a place in the plan's approved list (`planning.md`).
- Recurring cost.

Raise these in the plan, before the build. If one appears mid-build, pause the
affected lane, ask, and let the other lanes continue.

## Deferrable: go ahead, review later

Cheap and reversible choices: naming, a small helper, a default value, a
layout detail, how to organize code inside a lane while following the
project's existing architecture. Changing that architecture is not deferrable:
ask. Take your best call, log it in the run's
deferred-decisions list (choice, alternatives, why), and review the list with
the user at close. Anything the user overturns becomes a fix task.

If you cannot tell whether a decision is critical, treat it as critical.

## How to ask

```
<decision in one line>
I propose: <option>, because <one or two lines>.
(a) Best path: <what>. Downsides: <...>
(b) Fastest path: <what>. Downsides: <...>
(c) other: describe
```

- Always present the best possible path, even when it has many downsides. The
  fastest path is not always the best, and the best is not always right for
  the moment. The user decides.
- Never take the fastest path without the user choosing it.
- Recommend; never decide product, UX, architecture or data questions for the
  user, beyond the small deferrable details listed above.

## Recording

- ADRs, when the user wants one, in the project's ADR location.
- Other decisions in the run's notes, and in memory if the user chose a
  memory target.
- Decisions that will repeat across projects: propose adding them to the
  personal layer (`personal-layer.md`).

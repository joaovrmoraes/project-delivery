# Phase 0: read the project

Read before you plan or ask. Never ask what the code, docs or git history
answer; lead with what you found ("I saw X in `path`; ...?").

## What to read

- `README`, `CONTRIBUTING`, agent instruction files (`AGENTS.md`, `CLAUDE.md`,
  `GEMINI.md` and similar).
- Specs, PRDs, ADRs, system design and architecture docs.
- Manifests and lockfiles: the libraries and versions actually in use.
- CI configuration: the exact steps a change must pass.
- Lint, format and type-check configuration, and the exact commands that run
  them: they become `run.json`'s `checks`, which every lane's gate runs.
- Folder structure and a few representative modules: the architecture style in
  practice (clean architecture, layers, DDD, SOLID, MVC, feature folders...).
- Front end: design system, tokens, theme, existing components.
- Git: branch naming, recent merges, PR template, commit message style.

For a large codebase, use the code-navigation and knowledge-mapping skills from
the kit, or dispatch a research worker, instead of reading everything yourself.

## What to check

- **Specs vs code.** Does the code do what the specs and ADRs say? List each
  mismatch with its location.
- **Libraries.** Reuse what is installed. For a library the work depends on,
  check that it is maintained, current and actually used. If a better option
  exists, suggest it with where and how to use it, and run a due-diligence
  pass before adopting anything new (`kit.md`).
- **Style and architecture.** Follow what the project does. If something
  departs from the style the project claims, or from sound practice, ask why it
  is that way, suggest the change, say whether it affects this delivery, and
  whether we can build it the right way now and apply the wider change later.
- **Definition of done.** Look for one: CI gates, test requirements,
  acceptance criteria in the issue, a checklist in the PR template. Say either
  "I found no definition of done" or "the closest I found is X", and ask the
  user to confirm or adjust it for this run. It depends on the case, so do
  not invent a fixed one.

## Output

A short baseline summary (stack, architecture, conventions, CI steps), then the
lists: mismatches, library findings, style questions, conflicts with the
request, and the definition of done to confirm. Long material goes in a file
you link, not in the chat.

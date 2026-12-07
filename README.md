# project-delivery

> **Status: planning.** Nothing here is ready to install yet.

A personal agent skill that encodes how I deliver software projects with AI agents: read the project first, plan, stop for approval, build in parallel, test, review, integrate, close. It is my way of working, written down so an agent can follow it.

It is published because it might be useful to someone else. **Feel free to fork it, edit it, and send suggestions.**

## Principles

- **Support, not truth.** This skill, and every skill it calls, gives advice. The priority order is: your request, then the project's own specs, ADRs and system design, then this skill, then the supporting skills. When they disagree, the agent says so and asks.
- **Ask before what is critical.** Schema or migrations, public API contracts, auth and permissions, databases, cloud, infra or sensitive data, large new dependencies and recurring costs stop the work until you decide. Cheap, reversible choices go ahead and are reviewed after the build.
- **Best path first.** The agent presents the best path and the fastest one, with the downsides of each. The fastest path is never taken silently.
- **Tested means tested locally.** Typecheck, lint and the CI steps run locally, then TDD, e2e, recorded evidence, and a simulated user or system run against a local stack.
- **Independent reviews.** Two reviewers on different models, in separate contexts, look at the same points. P1 to P3 findings block the merge.
- **Follow the project.** Its libraries, style, design system, branch naming, PR semantics and brand colors come first. Anything that looks off is questioned, not silently changed.

## Agent-agnostic

Skills use the open `SKILL.md` format, so the same files work in Claude Code, Codex, Gemini CLI or any agent that loads skills. Which agent, model and effort serve each role (orchestrator, developer, reviewers, tester) is configuration. If a configured model is not available, the agent tells you and asks what to use instead.

## Personal layer

The repository holds the **base**. Your own settings live in a **personal layer** outside the repository, by default in `~/.config/project-delivery/`:

- agents, models and effort per role;
- which supporting skills are enabled or disabled;
- where memories go (a notes app, a knowledge base, plain Markdown folders, or nowhere);
- decisions the skill learned from you.

The skill proposes updates to your personal layer when you correct it or repeat a decision. It always asks before writing. The layer is its own git repository: every accepted change is a commit with a reason, so you can go back to any earlier version, or reset to the base defaults.

Nothing personal is ever committed to this repository.

## Supporting skills (kit)

A toolbox of third-party skills for UI polish, UX critique, code navigation, security, privacy and interviewing. The skill knows what each one does and lets the orchestrator or the worker decide when to use it. It can check which ones are installed in each agent, suggest installing them, and install them with your approval, after a due-diligence pass on provenance, license, maintenance and permissions. Any of them can be disabled at any time.

## Planned layout

```
skills/
  project-delivery/       the delivery method (phases, decisions, testing, review, kit)
  orca-best-practices/    operating practices for the Orca IDE; one such skill per IDE
defaults/                 base personal layer, used on first install and on reset
install.sh                links the skills into each agent and creates the personal layer
```

## License

[MIT](LICENSE)

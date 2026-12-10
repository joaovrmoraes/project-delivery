<p align="center">
  <img src="assets/banner.png" alt="project-delivery: an orchestrator sends parallel lanes through checkpoint gates into one finished package" width="100%">
</p>

<p align="center">
  <a href="LICENSE"><img alt="License: MIT" src="https://img.shields.io/badge/license-MIT-teal"></a>
  <img alt="Agents: Claude Code, Codex, Gemini CLI" src="https://img.shields.io/badge/agents-Claude%20Code%20%7C%20Codex%20%7C%20Gemini%20CLI-1f2937">
  <img alt="Format: SKILL.md" src="https://img.shields.io/badge/format-SKILL.md-1f2937">
</p>

<p align="center"><b>Plan with you, build in parallel, pass every gate, close clean.</b></p>

# project-delivery

> **Status: early.** Written and self-checked, not yet battle-tested on real runs.

A personal agent skill that encodes how I deliver software projects with AI agents: read the project first, plan, stop for approval, build in parallel, test, review, integrate, close. It is my way of working, written down so an agent can follow it.

It is published because it might be useful to someone else. **Feel free to fork it, edit it, and send suggestions.**

## How it works

One orchestrator plans with you and coordinates the workers. You approve before anything is built, and every phase ends at a gate: some are your decision, some are checked by `scripts/gate.py`.

```mermaid
flowchart TD
    req([Your request]) --> read[0 · Read the project<br/>specs, conventions, CI, libraries]
    read --> plan[1 · Plan<br/>lanes, estimate, packages,<br/>execution approach]
    plan --> approve{2 · You approve?}
    approve -- adjust --> plan
    approve -- yes --> runjson[(run.json)]
    runjson --> A[Lane A] & B[Lane B] & C[Lane C]
    subgraph lanes [3 · Build in parallel, one worktree per lane]
        A --> gA{{gate build}}
        B --> gB{{gate build}}
        C --> gC{{gate build}}
    end
    gA & gB & gC --> test[4 · Test locally<br/>CI steps, e2e, simulation]
    test --> review[5 · Two independent reviews<br/>different models, separate contexts]
    review -- P1 to P3 found --> fix[Fix] --> review
    review -- clean --> merge[6 · Merge lanes into the epic]
    merge --> gI{{gate integrate}}
    gI --> close[7 · Close<br/>report, cleanup, lessons]
    close --> gK{{gate close}}
    gK --> done([Epic branch ready for you to merge])
    crit[Critical decision<br/>schema, auth, data, infra, cost] -. stop and ask .-> you((You))
```

| Gate | Passes when |
|---|---|
| `gate build` | the lane is committed, the project's own lint and type checks pass, and it adds no package outside the approved list |
| `gate integrate` | every lane is merged into the epic, its worktree is gone, and the epic adds no unapproved package |
| `gate close` | no worktree, worker, server or scratch copy of the run is left, and the closing report exists |

A gate checks what a script can see; the judgment in each phase stays with the orchestrator and with you.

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

**Back up your layer in a private repository** (never a public one), so your settings survive a new machine:

```sh
gh repo create <handle>/project-delivery-layer --private --source ~/.config/project-delivery --push
```

On a new machine, clone it to `~/.config/project-delivery` before running `install.sh`; the installer keeps an existing layer.

Want to change the method itself? Fork this repository. Keep your personal settings in your private layer, so you can still pull updates to the base.

## Supporting skills (kit)

A toolbox of third-party skills for UI polish, UX critique, code navigation, security, privacy and interviewing. The skill knows what each one does and lets the orchestrator or the worker decide when to use it. It can check which ones are installed in each agent, suggest installing them, and install them with your approval, after a due-diligence pass on provenance, license, maintenance and permissions. The kit starts off and is turned on by area as the work needs it, except the bundled due-diligence skill. Any skill can be disabled again at any time.

## Getting started

### 1. Requirements

- `git` and `bash` (Linux or macOS; on Windows, use WSL).
- At least one agent CLI that loads skills: Claude Code, Codex, Gemini CLI or another.
- Optional: an IDE with agent orchestration (the skill has practices for Orca), and the agents you want for each role (for example Claude for orchestration and review, Codex for development).

### 2. Install

```sh
git clone https://github.com/joaovrmoraes/project-delivery.git
cd project-delivery
./install.sh
```

`install.sh`:

- links every skill in `skills/` into each agent it finds (`~/.claude/skills`, `~/.codex/skills`, `~/.gemini/skills`). It skips a skill of the same name that it did not install, and tells you;
- adds a Claude Code `SessionStart` hook (on compaction only) that reminds the session of an open delivery run in its repository, so the skill is reloaded after a compaction. `--uninstall` removes it;
- creates your personal layer in `~/.config/project-delivery` from `skills/project-delivery/defaults/`, as its own git repository. An existing layer is kept. The layer must not live inside another git repository.

Using another agent? Link or copy the folders in `skills/` to wherever it loads skills from.

Want your own name or place for the layer? Set `PROJECT_DELIVERY_HOME` in your shell profile before installing, for example `export PROJECT_DELIVERY_HOME=~/.config/<handle>-project-delivery`.

Open a **new** agent session afterwards: running sessions do not reload skills.

### 3. First run: onboarding

Ask your agent to "set up project-delivery", or just start a delivery. On the first use the skill walks you through a short onboarding, one question at a time:

1. where your personal layer is (it offers to create it if missing);
2. which agent CLIs you have and want to use;
3. which agent, model and effort serve each role (orchestrator, developer, two reviewers, tester, simulator, research), checking that each model exists;
4. whether and where to keep memories (a notes app, Markdown folders, or nowhere);
5. reply language;
6. which supporting-skill areas, if any, start enabled.

It shows the resulting changes and writes nothing until you approve. You can skip it; it asks again next time.

### 4. Everyday use

Ask for a feature, an epic or a project "with project-delivery", or describe work across several lanes and let the skill trigger. It reads the project, plans, and stops for your approval before building.

Change settings any time: "change my project-delivery settings" or "run the project-delivery onboarding".

### Maintenance

| What | How |
|---|---|
| Update the skills | `git pull` in the clone. Your personal layer is not touched |
| See every change to your layer | `git -C ~/.config/project-delivery log` |
| Undo one change | `git -C ~/.config/project-delivery revert <commit>` |
| Reset the layer to the defaults | `./install.sh --reset` (earlier versions stay in its history) |
| Check the installer and scripts | `tests/install-test.sh`, `tests/gate-test.sh`, `tests/usage-test.sh` |
| Uninstall | `./install.sh --uninstall` removes only the links this clone created. Delete `~/.config/project-delivery` yourself only if you also want to drop your layer |

## Layout

```
skills/
  project-delivery/       the delivery method: SKILL.md, references/ loaded on demand,
                          defaults/ (base personal layer: config.yaml, learned.md),
                          scripts/usage.py (token usage per role, from local agent logs),
                          scripts/gate.py (phase gates 3, 6 and 7; compaction reminder)
  orca-best-practices/    operating practices for the Orca IDE; one such skill per IDE
  oss-skill-due-diligence/  vets libraries and third-party skills before adoption
install.sh                links the skills; creates, resets or uninstalls
tests/                    self-checks for install.sh and the scripts
```

## License

[MIT](LICENSE)

The banner was generated with Codex image generation; its file keeps the generator's C2PA provenance.

# Supporting skills (kit)

A toolbox, not a checklist. You and the workers know what each skill does and
decide when to use it. Every one is support, never truth: when it disagrees
with the request or the project, the request and the project win.

The kit and each skill's `enabled` flag live in the personal layer's
`config.yaml`. Installed and enabled are different things: a disabled skill
stays installed but is not used.

## Default kit

| Area | Skill | Source |
|---|---|---|
| Front end | UI polish, motion, gestures, library choice | `emilkowalski/skills` |
| Front end | UX critique and visual review | `pbakaus/impeccable` |
| Front end | UI code review by file and line (`web-design-guidelines`) | `vercel-labs/agent-skills` |
| Front end | Research, UX, design system, handoff | `Owl-Listener/designer-skills` |
| Front end | Dashboards with checked numbers | `abdiraimov-otabek/dashboard-design-skill` |
| Front end | SVG logo motion | `nolangz/pixel2motion` |
| Back end | Calls and change impact | `colbymchenry/codegraph` |
| Back end | Code × docs × schemas map | `Graphify-Labs/graphify` |
| Back end, QA | Minimal code; review, audit, debt ledger | `DietrichGebert/ponytail` |
| Security | Due diligence of libraries and skills | bundled in this repository |
| Security | Defensive security audit | `cloudflare/security-audit-skill` |
| Security | Privacy and data protection | `goul4rt/lgpd-skills` |
| Other | Critical interview (`grill-me` needs `grilling`) | `mattpocock/skills` |
| Other | Spec reviewed by context-free agents | `google/elephant-goldfish-model` |
| Other | Plan → test → build → review cycle | `affaan-m/ECC` |

## On demand

The kit starts off, except the bundled due-diligence skill. Skills are turned
on when the work needs them:

- When the plan reaches an area (front end, back end, security, privacy,
  dashboards, interviewing...), name the kit skills for that area in one short
  list, say what each would add, and offer to turn them on.
- Turning one on: set `enabled: true` in the personal layer (asking first, as
  with every layer change), then install it if needed.

## Start of a run

For each **enabled** skill, check whether it is installed in each agent that
will use it (the orchestrator's agent and the workers' agents). Workers often
run on a different agent than the orchestrator, so a skill installed in one is
not available in the other. Report what is missing in one short list and offer
to install it.

## Installing

1. Run a due-diligence pass first: provenance, license, maintenance,
   advisories, and what its install steps, hooks and scripts do. Read the files
   before enabling them.
   If no due-diligence skill is installed, do the same checks by hand.
2. Pin the version or commit you reviewed.
3. Install with the user's approval, following the skill's own instructions
   for each agent. Some need extra steps (hooks to approve, a runtime such as
   Node).
4. Record it in the skill's entry in the personal layer: add
   `version: <tag or sha>` and `installed: <YYYY-MM-DD>`.

Searching for or recommending a skill does not authorize installing it.

## Disabling

"Stop using X" means: set `enabled: false` for X in the personal layer (ask
first, as with every layer change) and stop calling it. The flag does not stop
hooks or plugins that X registered in an agent: list them and offer to disable
them in that agent's own settings, asking first. Uninstalling is a separate
step, done only if the user asks.

## Adding

The user can add any skill to the kit. Same steps: due diligence, pin, install,
record.

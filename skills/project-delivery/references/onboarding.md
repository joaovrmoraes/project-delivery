# Onboarding

Runs on the first use (no personal layer, or `onboarded` empty in
`config.yaml`) and whenever the user asks to set up or reconfigure
project-delivery. It turns the defaults into the user's own layer.

Ask in the user's language. Use the agent's structured question tool when it
has one; independent steps can share one form. For every step, show the
current value and offer "keep" as the first option, so a user who already has
a layer only confirms. Write nothing until the summary is approved.

Put everything the user needs to answer **inside the question** (its text,
option descriptions or preview): the roles table, the current values, the
diff. Text you write before a question tool can be collapsed or hidden in the
agent's interface, so never say "see the table above".

Speak about the layer as the user's ("your personal layer"), never as yours.

## 0. Welcome

Always, also when a layer already exists. In three or four lines: what the
skill does (plans, builds with parallel agents, tests, reviews, integrates),
that it is advice and the user's request and the project come first, that it
stops before anything critical, and that it never changes the personal layer
without asking. Say the onboarding takes about five questions and can be
skipped (defaults stay; ask again next run).

## 1. Personal layer

Find it (`$PROJECT_DELIVERY_HOME`, else `${XDG_CONFIG_HOME:-~/.config}/project-delivery`).

- Found: say where, and go on.
- Missing: find the repository through the skill's own folder (it is usually
  a link into the clone) and offer to run its `install.sh`. If the user prefers
  not to, or the skill was copied without its repository, offer to create the
  folder with `config.yaml` and `learned.md` copied from this skill's own
  `defaults/` folder, and `git init` it.
- Ask whether they want a custom name or place for the layer (for example
  `~/.config/<handle>-project-delivery`). If yes, tell them to set
  `PROJECT_DELIVERY_HOME` in their shell profile; you do not edit shell
  profiles.

## 2. Agents

Detect which agent CLIs are installed (`command -v claude codex gemini`, and
any other the user names). Show what you found and ask which ones they want
to use for this kind of work.

## 3. Roles, models and effort

Show the roles as a table (orchestrator, developer, reviewer_a, reviewer_b,
tester, simulator, research) with agent, model and effort, adjusted to the
agents chosen in step 2. Then offer the optional front-end roles
(`frontend_developer`, `frontend_reviewer`), which default to the general
ones when empty. Verify each model (see SKILL.md, start of every run)
and mark the unverified ones.

- With a single agent, every role uses it. The two reviewers should then use
  two different models when the agent offers them. If it offers only one, say
  that the reviews will still run in separate contexts but are less
  independent, and record the user's choice; `review.md` accepts it.
- The orchestrator is the agent the user opens. Its entry records their
  preference; it does not switch the running session.

Ask: keep, or change which roles?

## 4. Memory

Ask the question in `memory.md` (where to keep memories, or not at all) and
whether to confirm before every write (`memory.confirm`).

## 5. Language

Ask the reply language (`language`), or leave it empty to follow the language
the user writes in. If `learned.md` already states a language, offer it as the
"keep" option instead of deciding silently. Project files always follow the
project's own language.

## 6. Kit

Explain in two lines: supporting skills start off and are suggested by area
when the work needs them; the bundled due-diligence skill vets each one before
installing. Ask whether any area should be on from the start (front end, back
end, security, privacy, interviewing, dashboards), or none.

## 7. Summary and write

Show the resulting `config.yaml` changes as a diff. On approval, write them,
set `onboarded: <YYYY-MM-DD>`, and commit in the layer
(`personal-layer.md`) with the message "onboarding".

If the layer has no remote, recommend backing it up to a private repository
(`personal-layer.md`, "Backup and other machines") and offer to create it.
Never a public one.

## 8. How to change things later

Tell the user, in a few lines:

- "change my project-delivery settings" or "run the project-delivery
  onboarding" reopens any step;
- the skill proposes rules as it learns, always asking first;
- `git -C <layer> log` shows every change, `git -C <layer> revert <commit>`
  undoes one, and `install.sh --reset` goes back to the defaults.

Then continue with the request that started the run, if there was one.

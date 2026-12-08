# Personal layer

The repository holds the base. Each user's own settings live outside it:

- `$PROJECT_DELIVERY_HOME` when set, so each person can name and place their
  own layer (for example `~/.config/<handle>-project-delivery`);
- otherwise `${XDG_CONFIG_HOME:-~/.config}/project-delivery`.

It stays outside the skill folder because the same skill is linked into several
agents (all of them share one layer and learn together), because updating the
base must never overwrite it, and because the base repository is public.

## Files

| File | Holds |
|---|---|
| `config.yaml` | Agent, model and effort per role (with optional front-end roles); kit and enabled flags; memory target |
| `learned.md` | Rules learned from the user, each with date and reason |

## Creating it

Run `install.sh` from the repository. It copies this skill's `defaults/` into
the layer and starts its git history. Without the repository (the skill was
copied on its own), create the folder by hand from this skill's `defaults/`
and `git init` it. The layer must be its own repository, never a folder inside
another repository.

## Learning

When the user corrects you, rejects a path, or makes a decision that will
repeat across runs:

1. Propose the change: the exact lines for `learned.md` or `config.yaml`, and
   the reason in one line.
2. Wait for a yes. Never write without one.
3. Write it and commit only the layer's files, with the layer's own identity
   and without signing or hooks (the same way `install.sh` does):

   ```sh
   git -C <layer> add -- config.yaml learned.md
   git -C <layer> -c user.name=project-delivery -c user.email=project-delivery@localhost \
     -c commit.gpgsign=false -c core.hooksPath=/dev/null \
     commit -m "<what> — <why>" -- config.yaml learned.md
   ```

4. If the layer has a remote, push after the commit (`git -C <layer> push`).
   The layer is not the project: a "never push" about the project does not
   stop the layer's push, and the layer's push never touches the project. If
   the user's words could mean both, ask once and remember the answer.

A rule that the user thinks applies to everyone becomes a suggestion for the
base repository, not a silent change.

## Backup and other machines

Recommend keeping the layer in a **private** remote repository, never a public
one: it holds the user's rules, tools and preferences.

- Create it: `gh repo create <handle>/project-delivery-layer --private --source <layer> --push`
  (or any private Git host).
- New machine: clone it to the layer path **before** running `install.sh`,
  which keeps an existing layer:
  `git clone <private-url> ~/.config/project-delivery`.

The base and the layer are separate on purpose: fork the base repository to
change the method itself; keep personal settings in the private layer.

## Cleaning up

Every few runs, or when `learned.md` grows long, propose a cleanup: merge
repeated rules, flag contradictory ones, drop rules that no longer apply. Show
the diff and ask, like any other change.

## Versions and reset

- History: `git -C <layer> log --oneline`.
- Undo one change: `git -C <layer> revert <commit>`.
- Go back to an earlier version: `git -C <layer> checkout <commit> -- . && git -C <layer> commit -m "back to <commit>"`.
- Reset to the base defaults: `install.sh --reset`. The previous state stays
  in the history.

#!/usr/bin/env bash
# Links the skills into each agent found in $HOME and creates the personal layer.
# Usage: ./install.sh              install (keeps an existing personal layer)
#        ./install.sh --reset      reset the personal layer to the defaults (history kept)
#        ./install.sh --uninstall  remove the links this clone created (the layer is kept)
set -euo pipefail

die() { echo "$1" >&2; exit 1; }
[[ $# -eq 0 || "$*" == "--reset" || "$*" == "--uninstall" ]] || die "usage: $0 [--reset|--uninstall]"
command -v git >/dev/null || die "git is required"

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
defaults="$repo/skills/project-delivery/defaults"
agents=(claude codex gemini)
layer="${PROJECT_DELIVERY_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/project-delivery}"
[[ "$layer" == /* ]] || die "PROJECT_DELIVERY_HOME must be an absolute path: $layer"
layer_files=(config.yaml learned.md)

# Claude Code: after a compaction, remind the session of an open run (gate.py remind).
# The hook is identified by the script path, so a reinstall replaces it and --uninstall removes it.
claude_hook() {  # $1: add or remove
  local settings="$HOME/.claude/settings.json"
  [[ -d "$HOME/.claude" ]] || return 0
  command -v python3 >/dev/null || { echo "python3 not found: compaction reminder not installed" >&2; return 0; }
  python3 -I - "$1" "$settings" "$repo/skills/project-delivery/scripts/gate.py" <<'PY'
import copy, json, os, sys
action, path, script = sys.argv[1:]
d = json.loads((open(path).read() if os.path.exists(path) else "") or "{}")
before = copy.deepcopy(d)
starts = d.setdefault("hooks", {}).setdefault("SessionStart", [])
starts[:] = [e for e in starts if not any(script in h.get("command", "") for h in e.get("hooks", []))]
if action == "add":
    starts.append({"matcher": "compact", "hooks": [{"type": "command", "command": f"python3 -I '{script}' remind"}]})
if not starts:
    del d["hooks"]["SessionStart"]
if not d["hooks"]:
    del d["hooks"]
if d != before:  # rewrite only on a real change, never just to reformat
    open(path, "w").write(json.dumps(d, indent=2, ensure_ascii=False) + "\n")
    print(("added" if action == "add" else "removed") + " the compaction reminder hook in " + path)
PY
}

if [[ "$*" == "--uninstall" ]]; then
  for agent in "${agents[@]}"; do
    for link in "$HOME/.$agent/skills"/*; do
      [[ -L "$link" && "$(readlink "$link")" == "$repo/skills/"* ]] || continue
      rm "$link"; echo "removed $(basename "$link") from $agent"
    done
  done
  claude_hook remove
  echo "personal layer kept at $layer (delete it yourself if you want it gone)"
  exit 0
fi

# The layer must be its own repository: never inside this clone or another repo.
probe="$layer"; while [[ ! -d "$probe" ]]; do probe="$(dirname "$probe")"; done
[[ "$(cd "$probe" && pwd -P)/" != "$repo/"* ]] || die "the personal layer cannot live inside this repository: $layer"
if [[ ! -d "$layer/.git" ]] && top="$(git -C "$probe" rev-parse --show-toplevel 2>/dev/null)"; then
  die "the personal layer would be inside the git repository $top; set PROJECT_DELIVERY_HOME elsewhere"
fi

# Commits only the layer's own files (pathspec), whatever else is staged, with a fixed
# identity and no signing or hooks, so the history never depends on a global git config.
commit() {
  git -C "$layer" add -- "${layer_files[@]}"
  git -C "$layer" diff --cached --quiet -- "${layer_files[@]}" && return 0
  git -C "$layer" -c user.name=project-delivery -c user.email=project-delivery@localhost \
    -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -q -m "$1" -- "${layer_files[@]}"
}

layer_ok() { [[ -d "$layer/.git" && -f "$layer/config.yaml" ]] && git -C "$layer" rev-parse -q --verify HEAD >/dev/null; }

# rm first so a symlinked layer file is replaced, never written through to its target.
copy_default() { rm -f "$layer/$1"; cp "$defaults/$1" "$layer/$1"; }

if [[ "$*" == "--reset" ]]; then
  layer_ok || die "no personal layer at $layer (run ./install.sh first)"
  commit "snapshot before reset"
  for f in "${layer_files[@]}"; do copy_default "$f"; done
  commit "reset to base defaults"
  echo "reset $layer to defaults (previous versions: git -C $layer log)"
  exit 0
fi

for agent in "${agents[@]}"; do
  [[ -d "$HOME/.$agent" ]] || continue
  mkdir -p "$HOME/.$agent/skills"
  for skill in "$repo"/skills/*/; do
    skill="${skill%/}"; name="$(basename "$skill")"
    target="$HOME/.$agent/skills/$name"
    # Replace only our own link or a dead one; never a skill someone else installed under the same name.
    if [[ ! -e "$target" ]] || [[ -L "$target" && "$(readlink "$target")" == "$skill" ]]; then
      ln -sfn "$skill" "$target"
      echo "linked $name into $agent"
    else
      echo "skipped $name in $agent: $target already exists (remove it to link this one)" >&2
    fi
  done
done

claude_hook add

if layer_ok; then
  echo "personal layer kept at $layer"
else
  mkdir -p "$layer"
  for f in "${layer_files[@]}"; do [[ -e "$layer/$f" ]] || copy_default "$f"; done
  [[ -d "$layer/.git" ]] || git -C "$layer" init -q
  commit "personal layer created from base defaults"
  echo "personal layer ready at $layer"
fi

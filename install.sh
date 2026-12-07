#!/usr/bin/env bash
# Links the skills into each agent found in $HOME and creates the personal layer.
# Usage: ./install.sh            install (keeps an existing personal layer)
#        ./install.sh --reset    reset the personal layer to defaults/ (history kept)
set -euo pipefail

die() { echo "$1" >&2; exit 1; }
[[ $# -eq 0 || "$*" == "--reset" ]] || die "usage: $0 [--reset]"
command -v git >/dev/null || die "git is required"

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
layer="${PROJECT_DELIVERY_HOME:-${XDG_CONFIG_HOME:-$HOME/.config}/project-delivery}"
[[ "$layer" == /* ]] || die "PROJECT_DELIVERY_HOME must be an absolute path: $layer"
layer_files=(config.yaml learned.md)

# Stages only the layer's own files, with a fixed identity and no signing or hooks,
# so the history never depends on (or leaks) a global git config.
commit() {
  git -C "$layer" add -- "${layer_files[@]}"
  git -C "$layer" diff --cached --quiet && return 0
  git -C "$layer" -c user.name=project-delivery -c user.email=project-delivery@localhost \
    -c commit.gpgsign=false -c core.hooksPath=/dev/null commit -q -m "$1"
}

layer_ok() { [[ -d "$layer/.git" && -f "$layer/config.yaml" ]] && git -C "$layer" rev-parse -q --verify HEAD >/dev/null; }

if [[ "${1:-}" == "--reset" ]]; then
  layer_ok || die "no personal layer at $layer (run ./install.sh first)"
  commit "snapshot before reset"
  for f in "${layer_files[@]}"; do cp "$repo/defaults/$f" "$layer/$f"; done
  commit "reset to base defaults"
  echo "reset $layer to defaults (previous versions: git -C $layer log)"
  exit 0
fi

for agent in claude codex gemini; do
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

if layer_ok; then
  echo "personal layer kept at $layer"
else
  mkdir -p "$layer"
  for f in "${layer_files[@]}"; do [[ -e "$layer/$f" ]] || cp "$repo/defaults/$f" "$layer/$f"; done
  [[ -d "$layer/.git" ]] || git -C "$layer" init -q
  commit "personal layer created from base defaults"
  echo "personal layer ready at $layer"
fi

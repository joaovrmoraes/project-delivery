#!/usr/bin/env bash
# Self-check for install.sh in a throwaway HOME. Run: tests/install-test.sh
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
home="$(mktemp -d)"; trap 'rm -rf "$home"' EXIT
run() { HOME="$home" XDG_CONFIG_HOME='' PROJECT_DELIVERY_HOME='' "$repo/install.sh" "$@" >/dev/null 2>&1; }
fail() { echo "FAIL: $1" >&2; exit 1; }

mkdir -p "$home/.claude/skills" "$home/.codex/skills/orca-best-practices"  # codex has a foreign skill with our name
ln -s /nonexistent/skills/project-delivery "$home/.claude/skills/project-delivery"  # dead link from a moved clone
echo '{"model":"x","hooks":{"SessionStart":[{"hooks":[{"type":"command","command":"other"}]}]}}' > "$home/.claude/settings.json"
run
run  # a reinstall must not add the hook twice
hooks() { python3 -c 'import json,sys; print(" ".join(h["command"] for e in json.load(open(sys.argv[1]))["hooks"]["SessionStart"] for h in e["hooks"]))' "$home/.claude/settings.json"; }
[[ "$(hooks)" == "other python3 -I '$repo/skills/project-delivery/scripts/gate.py' remind" ]] || fail "compaction hook: $(hooks)"

[[ "$(readlink "$home/.claude/skills/project-delivery")" == "$repo/skills/project-delivery" ]] || fail "dead link not replaced"
[[ -L "$home/.codex/skills/project-delivery" ]] || fail "codex link"
[[ ! -L "$home/.codex/skills/orca-best-practices" ]] || fail "foreign skill was overwritten"
[[ ! -e "$home/.gemini" ]] || fail "created an agent dir that did not exist"

layer="$home/.config/project-delivery"
[[ -f "$layer/config.yaml" && -f "$layer/learned.md" ]] || fail "layer files"
[[ "$(git -C "$layer" rev-list --count HEAD)" == 1 ]] || fail "layer initial commit"

echo "- custom rule — test (2026-01-01)" >> "$layer/learned.md"
echo "TOKEN=x" > "$layer/secret.env"
echo "TOKEN=y" > "$layer/staged.env"; git -C "$layer" add staged.env  # already staged by the user
run
grep -q "custom rule" "$layer/learned.md" || fail "reinstall overwrote the layer"

echo "keep me" > "$home/external.yaml"; rm "$layer/config.yaml"; ln -s "$home/external.yaml" "$layer/config.yaml"
run --reset
grep -q "custom rule" "$layer/learned.md" && fail "reset kept the custom rule"
[[ "$(git -C "$layer" log -p)" == *"custom rule"* ]] || fail "reset lost the history"  # no pipe: grep -q + pipefail = SIGPIPE
[[ -z "$(git -C "$layer" ls-tree -r --name-only HEAD -- secret.env staged.env)" ]] || fail "committed a file that is not part of the layer"
[[ "$(cat "$home/external.yaml")" == "keep me" ]] || fail "reset wrote through a symlink"
[[ ! -L "$layer/config.yaml" ]] || fail "reset kept the symlink"

run --rest && fail "accepted an unknown argument"
PROJECT_DELIVERY_HOME=relative HOME="$home" "$repo/install.sh" >/dev/null 2>&1 && fail "accepted a relative layer path"
PROJECT_DELIVERY_HOME="$repo/layer" HOME="$home" "$repo/install.sh" >/dev/null 2>&1 && fail "accepted a layer inside the clone"
mkdir -p "$home/dotfiles" && git -C "$home/dotfiles" init -q
PROJECT_DELIVERY_HOME="$home/dotfiles/pd" HOME="$home" "$repo/install.sh" >/dev/null 2>&1 && fail "accepted a layer inside another repo"

mkdir -p "$home/.claude/skills/foreign" && ln -s /elsewhere/skills/x "$home/.claude/skills/other-link"
run --uninstall
[[ ! -e "$home/.claude/skills/project-delivery" && ! -L "$home/.codex/skills/project-delivery" ]] || fail "uninstall left our links"
[[ -d "$home/.codex/skills/orca-best-practices" && -L "$home/.claude/skills/other-link" ]] || fail "uninstall removed foreign skills"
[[ -d "$layer/.git" ]] || fail "uninstall removed the layer"
[[ "$(hooks)" == "other" ]] || fail "uninstall left our hook or removed a foreign one: $(hooks)"

echo "ok"

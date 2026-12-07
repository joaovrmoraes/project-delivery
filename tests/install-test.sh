#!/usr/bin/env bash
# Self-check for install.sh in a throwaway HOME. Run: tests/install-test.sh
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
home="$(mktemp -d)"; trap 'rm -rf "$home"' EXIT
run() { HOME="$home" XDG_CONFIG_HOME='' PROJECT_DELIVERY_HOME='' "$repo/install.sh" "$@" >/dev/null 2>&1; }
fail() { echo "FAIL: $1" >&2; exit 1; }

mkdir -p "$home/.claude/skills" "$home/.codex/skills/orca-best-practices"  # codex has a foreign skill with our name
ln -s /nonexistent/skills/project-delivery "$home/.claude/skills/project-delivery"  # dead link from a moved clone
run

[[ "$(readlink "$home/.claude/skills/project-delivery")" == "$repo/skills/project-delivery" ]] || fail "dead link not replaced"
[[ -L "$home/.codex/skills/project-delivery" ]] || fail "codex link"
[[ ! -L "$home/.codex/skills/orca-best-practices" ]] || fail "foreign skill was overwritten"
[[ ! -e "$home/.gemini" ]] || fail "created an agent dir that did not exist"

layer="$home/.config/project-delivery"
[[ -f "$layer/config.yaml" && -f "$layer/learned.md" ]] || fail "layer files"
[[ "$(git -C "$layer" rev-list --count HEAD)" == 1 ]] || fail "layer initial commit"

echo "- custom rule — test (2026-01-01)" >> "$layer/learned.md"
echo "TOKEN=x" > "$layer/secret.env"
run
grep -q "custom rule" "$layer/learned.md" || fail "reinstall overwrote the layer"

run --reset
grep -q "custom rule" "$layer/learned.md" && fail "reset kept the custom rule"
[[ "$(git -C "$layer" log -p)" == *"custom rule"* ]] || fail "reset lost the history"  # no pipe: grep -q + pipefail = SIGPIPE
[[ -z "$(git -C "$layer" ls-files secret.env)" ]] || fail "committed a file that is not part of the layer"

run --rest && fail "accepted an unknown argument"
PROJECT_DELIVERY_HOME=relative HOME="$home" "$repo/install.sh" >/dev/null 2>&1 && fail "accepted a relative layer path"

echo "ok"

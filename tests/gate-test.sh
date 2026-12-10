#!/usr/bin/env bash
# Self-check for scripts/gate.py on a throwaway repository. Run: tests/gate-test.sh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd -P)"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
gate() { ORCA_CLI_COMMAND=/nonexistent XDG_STATE_HOME="$T/state" python3 -I "$ROOT/skills/project-delivery/scripts/gate.py" "$@"; }
fail() { echo "FAIL: $1" >&2; echo "$2" >&2; exit 1; }
g() { git -C "$T/repo" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }

mkdir -p "$T/repo"; git -C "$T/repo" init -q -b main
echo '{"dependencies":{"react":"^18.0.0"}}' > "$T/repo/package.json"
printf 'requests==2.0\n' > "$T/repo/requirements.txt"
g add -A; g commit -qm base; g branch epic
g worktree add -q -b lane/a "$T/wt-a" epic
echo '{"dependencies":{"react":"^19.0.0","left-pad":"1.0.0"}}' > "$T/wt-a/package.json"
printf 'requests==2.0\nFlask[async]>=3  # web\n' > "$T/wt-a/requirements.txt"
echo dirty > "$T/wt-a/x.txt"

run="$T/state/project-delivery/demo/r1"; mkdir -p "$run"
cat > "$run/run.json" <<J
{"repo": "$T/repo", "base": "main", "epic": "epic", "checks": ["test -f package.json", "exit 3"],
 "approved_packages": ["react"], "lanes": [{"branch": "lane/a", "worktree": "$T/wt-a"}],
 "pids": [$$], "scratch": ["$T/wt-a"], "report": "report.html"}
J

out="$(gate build "$run" lane/a || true)"
grep -q 'uncommitted changes' <<<"$out" || fail "dirty worktree not caught" "$out"
grep -q 'no commit ahead' <<<"$out" || fail "empty lane not caught" "$out"
grep -q 'check failed: exit 3' <<<"$out" || fail "failing check not caught" "$out"
grep -q 'check failed: test -f' <<<"$out" && fail "passing check reported" "$out"

git -C "$T/wt-a" -c user.name=t -c user.email=t@t -c commit.gpgsign=false add -A
git -C "$T/wt-a" -c user.name=t -c user.email=t@t -c commit.gpgsign=false commit -qm lane
out="$(gate build "$run" lane/a || true)"
grep -q 'left-pad 1.0.0 added' <<<"$out" || fail "new npm package not caught" "$out"
grep -q 'flask >=3 added' <<<"$out" || fail "new pip package not caught" "$out"
grep -q 'react' <<<"$out" && fail "approved upgrade reported" "$out"
sed -i 's/"exit 3"/"true"/; s/\["react"\]/["react","left-pad","Flask"]/' "$run/run.json"
out="$(gate build "$run" lane/a)" || fail "clean lane should pass" "$out"
[[ "$out" == ok ]] || fail "expected ok" "$out"

out="$(gate integrate "$run" || true)"
grep -q 'not merged into epic' <<<"$out" || fail "unmerged lane not caught" "$out"
grep -q 'worktree still open' <<<"$out" || fail "open worktree not caught" "$out"

out="$(cd "$T/wt-a" && gate remind)"
grep -q 'run open in this repository' <<<"$out" || fail "remind silent on an open run" "$out"

echo next > "$run/handoff.md"
out="$(gate close "$run" || true)"
grep -q 'handoff.md still there' <<<"$out" || fail "leftover handoff not caught" "$out"
grep -q "process still running: $$" <<<"$out" || fail "live pid not caught" "$out"
grep -q 'scratch copy still there' <<<"$out" || fail "scratch copy not caught" "$out"
grep -q 'no closing report' <<<"$out" || fail "missing report not caught" "$out"

g checkout -q epic; g merge -q --no-edit lane/a; g worktree remove "$T/wt-a"
sed -i "s/\"pids\": \[$$\]/\"pids\": []/" "$run/run.json"; echo done > "$run/report.html"; rm "$run/handoff.md"
out="$(gate integrate "$run")" || fail "integrated run should pass" "$out"
out="$(gate close "$run" 2>&1)" || fail "closed run should pass" "$out"
grep -q '^ok$' <<<"$out" || fail "expected ok on close" "$out"
out="$(cd "$T/repo" && gate remind)"
[[ -z "$out" ]] || fail "remind should be silent after close" "$out"
echo ok

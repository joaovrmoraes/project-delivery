#!/usr/bin/env bash
# Self-check for scripts/usage.py against fake Claude Code and Codex logs in a throwaway HOME.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
H="$(mktemp -d)"; trap 'rm -rf "$H"' EXIT
mkdir -p "$H/.claude/projects/-work-demo-app" "$H/.codex/sessions/2026/01/02"
# Claude: same message id logged twice (last wins), one null line, one call before --since
cat > "$H/.claude/projects/-work-demo-app/s.jsonl" <<'J'
{"timestamp":"2026-01-02T10:00:00Z","message":{"id":"m1","model":"opus","usage":{"input_tokens":1,"output_tokens":1000000}}}
{"timestamp":"2026-01-02T10:00:01Z","message":{"id":"m1","model":"opus","usage":{"input_tokens":1,"output_tokens":2000000}}}
null
{"timestamp":"2026-01-01T09:00:00Z","message":{"id":"m0","model":"opus","usage":{"input_tokens":5,"output_tokens":5000000}}}
J
# Codex: resumed session, model switch, cumulative totals
cat > "$H/.codex/sessions/2026/01/02/rollout-2026-01-01T09-00-00-x.jsonl" <<'J'
{"timestamp":"2026-01-01T09:00:00Z","payload":{"cwd":"/work/demo.app","model":"sol"}}
{"timestamp":"2026-01-01T09:01:00Z","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":1000000,"output_tokens":0}}}}
[]
{"timestamp":"2026-01-02T09:00:00Z","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":3000000,"output_tokens":0}}}}
{"timestamp":"2026-01-02T09:05:00Z","payload":{"model":"astra"}}
{"timestamp":"2026-01-02T09:06:00Z","payload":{"type":"token_count","info":{"total_token_usage":{"input_tokens":7000000,"output_tokens":0}}}}
J
out="$(HOME="$H" python3 -I "$ROOT/skills/project-delivery/scripts/usage.py" demo.app --since 2026-01-02)"
grep -q -E 'opus +1 +0\.00M +0\.00M +0\.00M +2\.00M$' <<<"$out" || { echo "claude row wrong:"; echo "$out"; exit 1; }
grep -q -E 'demo\.app +sol +1 +2\.00M' <<<"$out" || { echo "codex sol row wrong:"; echo "$out"; exit 1; }
grep -q -E 'demo\.app +astra +1 +4\.00M' <<<"$out" || { echo "codex astra row wrong:"; echo "$out"; exit 1; }
echo ok

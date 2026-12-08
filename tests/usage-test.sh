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
# Orchestrator wakes: a person, then an IDE notice, then a tool result that continues the notice's wake
cat > "$H/.claude/projects/-work-demo-app/w.jsonl" <<'J'
{"timestamp":"2026-01-02T11:00:00Z","type":"user","message":{"content":"build the thing"}}
{"timestamp":"2026-01-02T11:00:05Z","type":"assistant","message":{"id":"w1","model":"opus","usage":{"cache_read_input_tokens":1000000,"cache_creation_input_tokens":0}}}
{"timestamp":"2026-01-02T11:10:00Z","type":"user","message":{"content":"You have 1 orchestration message."}}
{"timestamp":"2026-01-02T11:10:05Z","type":"assistant","message":{"id":"w2","model":"opus","usage":{"cache_read_input_tokens":3000000,"cache_creation_input_tokens":0,"cache_creation":{"ephemeral_1h_input_tokens":0}}}}
{"timestamp":"2026-01-02T11:10:06Z","type":"user","message":{"content":[{"type":"tool_result","content":"ok"}]}}
{"timestamp":"2026-01-02T11:10:09Z","type":"assistant","message":{"id":"w3","model":"opus","usage":{"cache_read_input_tokens":3000000,"cache_creation_input_tokens":0}}}
J
out="$(HOME="$H" python3 -I "$ROOT/skills/project-delivery/scripts/usage.py" demo.app --since 2026-01-02 --wakes)"
grep -q -E 'IDE notice +1 +2 +6\.00M +86%' <<<"$out" || { echo "IDE wake row wrong:"; echo "$out"; exit 1; }
grep -q -E 'person +1 +1 +1\.00M' <<<"$out" || { echo "person wake row wrong:"; echo "$out"; exit 1; }
grep -q 'over 5 min: 1, over 1 h: 0' <<<"$out" || { echo "gap count wrong:"; echo "$out"; exit 1; }
out="$(HOME="$H" python3 -I "$ROOT/skills/project-delivery/scripts/usage.py" demo.app --session w --wakes)"
grep -q -E '\(main checkout\) +opus +3 ' <<<"$out" || { echo "--session filter wrong:"; echo "$out"; exit 1; }
echo ok

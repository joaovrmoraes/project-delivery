#!/usr/bin/env python3
"""Token usage of a delivery run, per agent, worktree and model.

Reads the local session logs of Claude Code (~/.claude/projects) and Codex
(~/.codex/sessions). Prints tokens only: prices change, so cost is left to the
agent's own counters. Gemini CLI logs are not read yet.

Usage: usage.py <project-name> [--since YYYY-MM-DD] [--session ID] [--wakes]
  <project-name>  a substring of the project's and its worktrees' paths
  --session ID    only Claude Code sessions whose id starts with ID (a repo
                  used by several sessions keeps them all in one folder)
  --wakes         also show what woke the orchestrator (Claude Code in the
                  main checkout): wakes, calls and cache tokens per cause

Rows are per worktree and model. Map them to roles with the run's plan: two
roles that share a worktree and a model (for example developer and simulator)
show up as one row.
"""
import argparse, collections, datetime, glob, json, os, re, sys

def fmt(n):
    return f"{n / 1e6:7.2f}M"

def slug(project):
    # Claude Code names project folders after the path with every non-alphanumeric character as "-"
    return re.sub(r"[^A-Za-z0-9]", "-", project)

def claude(project, since, session=None):
    rows = collections.defaultdict(collections.Counter)
    for d in glob.glob(os.path.expanduser("~/.claude/projects/*")):
        name = os.path.basename(d)
        if slug(project) not in name:
            continue
        where = name.split(slug(project), 1)[1].strip("-") or "(main checkout)"
        calls = {}  # message id -> (model, usage); a call is logged once per content block, last one wins
        for f in glob.glob(f"{d}/**/*.jsonl", recursive=True):
            if session and not os.path.relpath(f, d).startswith(session):
                continue
            for line in open(f, errors="ignore"):
                if '"usage"' not in line:
                    continue
                try:
                    rec = json.loads(line)
                    msg = rec["message"]
                    usage = msg["usage"]
                except (ValueError, KeyError, TypeError):
                    continue
                if not isinstance(usage, dict) or (since and str(rec.get("timestamp", ""))[:10] < since):
                    continue
                if msg.get("model") == "<synthetic>":  # local error notices, not API calls
                    continue
                calls[msg.get("id") or id(usage)] = (msg.get("model", "?"), usage)
        for model, usage in calls.values():
            c = rows[(where, model)]
            c["calls"] += 1
            c["input"] += usage.get("input_tokens") or 0
            c["cache_write"] += usage.get("cache_creation_input_tokens") or 0
            c["cache_read"] += usage.get("cache_read_input_tokens") or 0
            c["output"] += usage.get("output_tokens") or 0
    return rows

CODEX_KEYS = ("input_tokens", "cached_input_tokens", "output_tokens", "reasoning_output_tokens")

def codex(project, since):
    rows = collections.defaultdict(collections.Counter)
    limit = None
    for f in glob.glob(os.path.expanduser("~/.codex/sessions/**/rollout-*.jsonl"), recursive=True):
        model, cwd, prev = "?", None, None
        deltas = collections.defaultdict(collections.Counter)  # model -> tokens used on or after --since
        for line in open(f, errors="ignore"):
            try:
                rec = json.loads(line)
            except ValueError:
                continue
            p = rec.get("payload") if isinstance(rec, dict) else None
            if not isinstance(p, dict):
                continue
            ts = str(rec.get("timestamp", ""))
            if p.get("cwd") and cwd is None:
                cwd = p["cwd"]
            if p.get("model"):
                model = p["model"]  # follows model switches inside a session
            if p.get("type") != "token_count":
                continue
            if isinstance(p.get("rate_limits"), dict) and (limit is None or ts > limit[0]):
                limit = (ts, p["rate_limits"].get("primary"))
            info = p.get("info")
            if not isinstance(info, dict) or not isinstance(info.get("total_token_usage"), dict):
                continue
            total = info["total_token_usage"]
            # totals are cumulative: count the growth since the previous event, so resumed sessions and --since work
            if not since or ts[:10] >= since:
                for k in CODEX_KEYS:
                    deltas[model][k] += max(0, (total.get(k) or 0) - ((prev or {}).get(k) or 0))
            prev = total
        if not cwd or project not in cwd:
            continue
        for m, c in deltas.items():
            if any(c.values()):
                r = rows[(os.path.basename(cwd), m)]
                r["sessions"] += 1
                r.update(c)
    return rows, limit

WAKE_CAUSES = (  # first match wins; anything else typed into the session is a person
    ("background task", re.compile(r"<task-notification>|Background command", re.I)),
    ("IDE notice", re.compile(r"orchestration message|heartbeat", re.I)),
)

def text_of(content):
    if isinstance(content, str):
        return content
    if isinstance(content, list):  # only text blocks; a list of tool results continues the current wake
        return " ".join(b.get("text", "") for b in content if isinstance(b, dict) and b.get("type") == "text")
    return ""

def wakes(project, since, session=None):
    """What woke the orchestrator, from Claude Code logs of the main checkout."""
    rows = collections.defaultdict(collections.Counter)
    ttl = collections.Counter()
    for d in glob.glob(os.path.expanduser("~/.claude/projects/*")):
        if not os.path.basename(d).endswith(slug(project)):
            continue
        for f in glob.glob(f"{d}/*.jsonl"):
            if session and not os.path.basename(f).startswith(session):
                continue
            cause, calls, last = None, {}, None
            for line in open(f, errors="ignore"):
                try:
                    rec = json.loads(line)
                except ValueError:
                    continue
                if not isinstance(rec, dict) or (since and str(rec.get("timestamp", ""))[:10] < since):
                    continue
                msg = rec.get("message") if isinstance(rec.get("message"), dict) else {}
                if rec.get("type") == "user":
                    text = text_of(msg.get("content"))
                    if text.strip():
                        cause = next((n for n, rx in WAKE_CAUSES if rx.search(text)), "person")
                        rows[cause]["wakes"] += 1
                elif rec.get("type") == "assistant" and isinstance(msg.get("usage"), dict) and cause:
                    calls[msg.get("id") or id(msg)] = (str(rec.get("timestamp", "")), cause, msg["usage"])
            for ts, c, u in sorted(calls.values(), key=lambda x: x[0]):
                r = rows[c]
                r["calls"] += 1
                r["cache_read"] += u.get("cache_read_input_tokens") or 0
                r["cache_write"] += u.get("cache_creation_input_tokens") or 0
                cc = u.get("cache_creation") if isinstance(u.get("cache_creation"), dict) else {}
                ttl["5m"] += cc.get("ephemeral_5m_input_tokens") or 0
                ttl["1h"] += cc.get("ephemeral_1h_input_tokens") or 0
                if last and ts[:19] > last[:19]:
                    gap = (_ts(ts) - _ts(last)).total_seconds()
                    ttl["gaps_over_5m"] += gap > 300
                    ttl["gaps_over_1h"] += gap > 3600
                last = ts
    return rows, ttl

def _ts(s):
    return datetime.datetime.fromisoformat(s[:19])

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("project")
    ap.add_argument("--since", help="YYYY-MM-DD in UTC, inclusive")
    ap.add_argument("--session", help="Claude Code session id or its prefix")
    ap.add_argument("--wakes", action="store_true", help="also show what woke the orchestrator")
    a = ap.parse_args()

    rows = claude(a.project, a.since, a.session)
    if rows:
        print("Claude Code")
        print(f"  {'where':22} {'model':20} {'calls':>6} {'input':>8} {'cache_w':>8} {'cache_r':>8} {'output':>8}")
        for (where, model), c in sorted(rows.items()):
            print(f"  {where[:22]:22} {model[:20]:20} {c['calls']:6} {fmt(c['input'])} {fmt(c['cache_write'])} "
                  f"{fmt(c['cache_read'])} {fmt(c['output'])}")
    crow, limit = codex(a.project, a.since)
    if crow:
        print("Codex")
        print(f"  {'worktree':22} {'model':20} {'sess':>6} {'input':>8} {'cached':>8} {'output':>8} {'reason':>8}")
        for (where, model), c in sorted(crow.items()):
            print(f"  {where[:22]:22} {model[:20]:20} {c['sessions']:6} {fmt(c['input_tokens'])} "
                  f"{fmt(c['cached_input_tokens'])} {fmt(c['output_tokens'])} {fmt(c['reasoning_output_tokens'])}")
        if limit and limit[1]:
            print(f"  Codex limit: {limit[1].get('used_percent')}% used (window {limit[1].get('window_minutes')} min) at {limit[0]}")
    if a.wakes:
        wrows, ttl = wakes(a.project, a.since, a.session)
        if wrows:
            total = sum(c["cache_read"] for c in wrows.values()) or 1
            print("Orchestrator wakes (Claude Code, main checkout)")
            print(f"  {'woken by':22} {'wakes':>6} {'calls':>6} {'cache_r':>8} {'share':>6} {'cache_w':>8}")
            for cause, c in sorted(wrows.items(), key=lambda x: -x[1]["cache_read"]):
                print(f"  {cause:22} {c['wakes']:6} {c['calls']:6} {fmt(c['cache_read'])} "
                      f"{100 * c['cache_read'] / total:5.0f}% {fmt(c['cache_write'])}")
            print(f"  cache writes: 5 min TTL {fmt(ttl['5m'])}, 1 h TTL {fmt(ttl['1h'])}; "
                  f"gaps between calls over 5 min: {ttl['gaps_over_5m']}, over 1 h: {ttl['gaps_over_1h']}")
    if not rows and not crow:
        sys.exit(f"no Claude Code or Codex sessions found for '{a.project}'")

if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Token usage of a delivery run, per agent, worktree and model.

Reads the local session logs of Claude Code (~/.claude/projects) and Codex
(~/.codex/sessions). Prints tokens only: prices change, so cost is left to the
agent's own counters. Gemini CLI logs are not read yet.

Usage: usage.py <project-name> [--since YYYY-MM-DD]
  <project-name>  a substring of the project's and its worktrees' paths

Rows are per worktree and model. Map them to roles with the run's plan: two
roles that share a worktree and a model (for example developer and simulator)
show up as one row.
"""
import argparse, collections, glob, json, os, re, sys

def fmt(n):
    return f"{n / 1e6:7.2f}M"

def slug(project):
    # Claude Code names project folders after the path with every non-alphanumeric character as "-"
    return re.sub(r"[^A-Za-z0-9]", "-", project)

def claude(project, since):
    rows = collections.defaultdict(collections.Counter)
    for d in glob.glob(os.path.expanduser("~/.claude/projects/*")):
        name = os.path.basename(d)
        if slug(project) not in name:
            continue
        where = name.split(slug(project), 1)[1].strip("-") or "(main checkout)"
        calls = {}  # message id -> (model, usage); a call is logged once per content block, last one wins
        for f in glob.glob(f"{d}/**/*.jsonl", recursive=True):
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

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("project")
    ap.add_argument("--since", help="YYYY-MM-DD in UTC, inclusive")
    a = ap.parse_args()

    rows = claude(a.project, a.since)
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
    if not rows and not crow:
        sys.exit(f"no Claude Code or Codex sessions found for '{a.project}'")

if __name__ == "__main__":
    main()

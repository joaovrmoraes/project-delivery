#!/usr/bin/env python3
"""Phase gates of a delivery run: prints "ok", or what is missing and exits 1.

Usage: gate.py build <run-dir> <lane-branch>   phase 3, one lane
       gate.py integrate <run-dir>             phase 6
       gate.py close <run-dir>                 phase 7; marks the run closed when ok
       gate.py remind                          for a SessionStart hook: names the open run of this repository

<run-dir> holds run.json, written by the orchestrator at approval:
  {"repo": "/abs/path", "base": "origin/main", "epic": "epic/x",
   "checks": ["pnpm lint", "pnpm typecheck"],         # the project's own commands, from phase 0
   "approved_packages": ["zod"],                       # new or upgraded packages that passed due diligence
   "lanes": [{"branch": "lane/a", "worktree": "/abs/path"}],
   "pids": [], "scratch": [], "report": "report.html"} # servers started, scratch copies, closing report
"""
import glob, json, os, re, subprocess, sys, tomllib

STATE = os.path.join(os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state"), "project-delivery")

def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True)

def show(repo, rev, path):
    r = git(repo, "show", f"{rev}:{path}")
    return r.stdout if r.returncode == 0 else ""

def parse(name, text):
    """name -> version spec of the packages a manifest declares; None when the format is not parsed."""
    if not text:
        return {}
    if name == "package.json":
        d = json.loads(text)
        return {k: v for s in ("dependencies", "devDependencies", "optionalDependencies", "peerDependencies") for k, v in d.get(s, {}).items()}
    if re.fullmatch(r"requirements.*\.txt", name):
        out = {}
        for line in text.splitlines():
            m = re.match(r"\s*([A-Za-z0-9][A-Za-z0-9._-]*)(?:\[[^\]]*\])?\s*(.*)", line.split("#")[0])
            if m:
                out[m.group(1).lower()] = m.group(2).strip()
        return out
    if name == "pyproject.toml":
        d = tomllib.loads(text)
        specs = d.get("project", {}).get("dependencies", []) + [s for g in d.get("project", {}).get("optional-dependencies", {}).values() for s in g]
        out = {re.match(r"[A-Za-z0-9._-]+", s).group(0).lower(): s for s in specs}
        out.update({k.lower(): str(v) for k, v in d.get("tool", {}).get("poetry", {}).get("dependencies", {}).items() if k != "python"})
        return out
    if name == "go.mod":
        return dict(re.findall(r"^\s*(?:require\s+)?([a-z0-9.-]+\.[a-z]+/\S+)\s+(v\S+)", text, re.M))
    return None

LOCKS = {"package-lock.json", "pnpm-lock.yaml", "yarn.lock", "bun.lockb", "poetry.lock", "uv.lock", "go.sum",
         "Cargo.lock", "Gemfile.lock", "composer.lock"}
OTHER = {"Cargo.toml", "Gemfile", "composer.json", "build.gradle", "build.gradle.kts", "pom.xml", "Pipfile"}

def packages(repo, old, new, approved):
    """Problems for packages added or changed between two revisions and missing from the approved list."""
    approved = {a.lower() for a in approved}
    problems, manifest_changed, locks = [], False, []
    files = git(repo, "diff", "--name-only", f"{old}...{new}").stdout.split()
    for path in files:
        name = os.path.basename(path)
        if name in LOCKS:
            locks.append(path)
            continue
        try:
            before, after = parse(name, show(repo, old, path)), parse(name, show(repo, new, path))
        except (ValueError, tomllib.TOMLDecodeError) as e:
            problems.append(f"{path}: cannot parse ({e})")
            continue
        if after is None:
            if name in OTHER:
                print(f"warning: {path} changed; this format is not parsed, check its packages by hand")
            continue
        manifest_changed = True
        for pkg, spec in after.items():
            if before.get(pkg) != spec and pkg.lower() not in approved:
                verb = "added" if pkg not in before else f"changed from {before[pkg]}"
                problems.append(f"{path}: {pkg} {spec} {verb}, not in approved_packages (due diligence first)")
    if locks and not manifest_changed:
        print(f"warning: lockfile changed without a manifest change ({', '.join(locks)}): check what moved")
    return problems

def worktrees(repo):
    return {os.path.realpath(l[9:]) for l in git(repo, "worktree", "list", "--porcelain").stdout.splitlines() if l.startswith("worktree ")}

def orca_workers(paths):
    """Reclaimable Orca workers left in this run's worktrees; None when Orca is not reachable."""
    cmd = os.environ.get("ORCA_CLI_COMMAND") or ("orca" if os.environ.get("ORCA_TERMINAL_HANDLE") else "orca-ide")
    try:  # never bare "orca" outside Orca's terminals: on Linux it is often the screen reader
        r = subprocess.run([cmd, "orchestration", "worker-list", "--terminal-state", "reclaimable", "--json"], capture_output=True, text=True, timeout=30)
        workers = json.loads(r.stdout)["result"]["workers"]
    except (OSError, subprocess.TimeoutExpired, ValueError, KeyError, TypeError):
        return None
    return [w["agentTerminalHandle"] for w in workers if os.path.realpath((w.get("resource") or {}).get("worktreeId", "").split("::")[-1]) in paths]

def alive(pid):
    try:
        os.kill(pid, 0)
        return True
    except ProcessLookupError:
        return False
    except PermissionError:
        return True

def build(run, lane):
    repo, problems = run["repo"], []
    wt = next((l["worktree"] for l in run["lanes"] if l["branch"] == lane), None)
    if not wt:
        return [f"{lane} is not a lane in run.json"]
    if git(wt, "status", "--porcelain").stdout.strip():
        problems.append(f"{wt}: uncommitted changes")
    if git(repo, "rev-list", "--count", f"{run['epic']}..{lane}").stdout.strip() in ("", "0"):
        problems.append(f"{lane} has no commit ahead of {run['epic']}")
    for c in run.get("checks", []):
        r = subprocess.run(c, shell=True, cwd=wt, capture_output=True, text=True)
        if r.returncode:
            tail = (r.stdout + r.stderr).strip().splitlines()[-5:]
            problems.append(f"check failed: {c} (exit {r.returncode})\n    " + "\n    ".join(tail))
    return problems + packages(repo, run["epic"], lane, set(run.get("approved_packages", [])))

def integrate(run):
    repo, problems, open_wts = run["repo"], [], worktrees(run["repo"])
    for l in run["lanes"]:
        if git(repo, "merge-base", "--is-ancestor", l["branch"], run["epic"]).returncode:
            problems.append(f"{l['branch']} is not merged into {run['epic']}")
        if os.path.realpath(l["worktree"]) in open_wts:
            problems.append(f"worktree still open: {l['worktree']}")
    return problems + packages(repo, run["base"], run["epic"], set(run.get("approved_packages", [])))

def close(run, run_dir):
    problems, lane_wts = [], {os.path.realpath(l["worktree"]) for l in run["lanes"]}
    problems += [f"worktree still open: {w}" for w in sorted(lane_wts & worktrees(run["repo"]))]
    workers = orca_workers(lane_wts | {os.path.realpath(run["repo"])})
    if workers is None:
        print("warning: Orca not reachable, workers not checked (list them with the IDE)")
    problems += [f"reclaimable worker: {w}" for w in workers or []]
    problems += [f"process still running: {p}" for p in run.get("pids", []) if alive(p)]
    problems += [f"scratch copy still there: {s}" for s in run.get("scratch", []) if os.path.exists(s)]
    if os.path.exists(os.path.join(run_dir, "handoff.md")):
        problems.append("handoff.md still there: keep what matters in the report or memory, then delete it")
    report = os.path.join(run_dir, run.get("report", "report.html"))
    if not os.path.isfile(report) or not os.path.getsize(report):
        problems.append(f"no closing report at {report}")
    return problems

def remind():
    top = git(os.getcwd(), "rev-parse", "--path-format=absolute", "--git-common-dir").stdout.strip()
    for f in glob.glob(f"{STATE}/*/*/run.json"):
        try:
            run = json.load(open(f))
        except (OSError, ValueError):
            continue
        common = git(run.get("repo", "/nonexistent"), "rev-parse", "--path-format=absolute", "--git-common-dir").stdout.strip()
        if top and common == top and not run.get("closed"):
            print(f"project-delivery run open in this repository: {os.path.dirname(f)}. "
                  "Load the project-delivery skill again before going on, read the run's handoff file, "
                  "and pass each phase gate with scripts/gate.py.")

def main(argv):
    if argv[:1] == ["remind"]:
        return remind() or 0
    if len(argv) < 2 or argv[0] not in ("build", "integrate", "close") or (argv[0] == "build") != (len(argv) == 3):
        print(__doc__, file=sys.stderr)
        return 2
    run_dir = os.path.abspath(argv[1])
    path = os.path.join(run_dir, "run.json")
    run = json.load(open(path))
    problems = {"build": lambda: build(run, argv[2]), "integrate": lambda: integrate(run), "close": lambda: close(run, run_dir)}[argv[0]]()
    if problems:
        print("\n".join(problems))
        return 1
    if argv[0] == "close":
        run["closed"] = True
        json.dump(run, open(path, "w"), indent=2)
    print("ok")
    return 0

if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

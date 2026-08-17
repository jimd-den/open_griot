#!/usr/bin/env python3
"""refine — evidence-backed, rollback-safe edits to durable state.

Prime Agent's /refine (https://github.com/PrimeIntellect-ai/prime-agent) reviews
a conversation trajectory, proposes small Create/Update/Delete edits to a
"continual harness" (prompt notes, memories, skills, subagent specs), applies
them, and records the pass so a bad refinement can be rolled back. That
planning step is an LLM call inside Prime Agent's own host — nothing to port,
the model doing the planning is whoever is calling this script.

What *is* worth having standalone is the part that makes persisting anything
safe: every edit gets a paper trail (what changed, why, what it was expected
to fix) and a way back out if it turns out to be wrong. This script is that
paper trail, built on the one rollback mechanism that is already
battle-tested and needs no bespoke format: git.

Two kinds of storage this touches:
  - The project's own memory directory (facts/preferences/project notes) —
    lives outside any project's source tree, so it gets its OWN small git
    repo, initialized on first use.
  - Anything already inside a git-tracked project (CLAUDE.md, .claude/agents/
    subagent specs, project skills) — committed through that project's
    existing repo, never a second one.

A single global log at ~/.claude/refine/refinements.jsonl indexes every
refinement across every project, so history and rollback don't require
remembering which repo a given change actually landed in.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
import uuid
from datetime import datetime, timezone
from pathlib import Path

LOG_DIR = Path.home() / ".claude" / "refine"
LOG_FILE = LOG_DIR / "refinements.jsonl"

VALID_KINDS = ("memory", "prompt", "skill", "subagent")
VALID_SCOPES = ("local", "global")


def _now() -> str:
    return datetime.now(timezone.utc).isoformat()


def memory_dir_for(project_path: Path) -> Path:
    """Same derivation the harness itself uses: the project's absolute path
    with every `/` and `_` turned into `-`, under `~/.claude/projects/`.
    Verified empirically against a real memory directory rather than assumed
    — `open_griot` on disk becomes `open-griot` in the slug, not just the
    path separators. Kept in one place so nothing here can silently drift
    from where memory actually lives."""
    slug = str(project_path.resolve()).replace("/", "-").replace("_", "-")
    return Path.home() / ".claude" / "projects" / slug / "memory"


def _run(args: list[str], cwd: Path) -> subprocess.CompletedProcess:
    return subprocess.run(args, cwd=cwd, capture_output=True, text=True)


def _git_repo_root(path: Path) -> Path | None:
    """Walk upward from `path` looking for a `.git` — same thing `git` itself
    does, done manually so a not-yet-a-repo directory (like a brand new
    memory dir) can be told apart from "not in a project at all"."""
    current = path if path.is_dir() else path.parent
    for candidate in [current, *current.parents]:
        if (candidate / ".git").exists():
            return candidate
    return None


def _ensure_repo(path: Path) -> Path:
    """Return the git repo root for `path`, initializing one in `path` itself
    if nothing owns it yet. Only ever auto-inits directories this tool itself
    is responsible for (the memory store) — it never `git init`s a random
    project directory that simply hasn't been version-controlled yet."""
    root = _git_repo_root(path)
    if root is not None:
        return root

    path.mkdir(parents=True, exist_ok=True)
    _run(["git", "init", "-q"], cwd=path)
    _run(["git", "config", "user.email", "refine@localhost"], cwd=path)
    _run(["git", "config", "user.name", "refine"], cwd=path)
    # Deliberately does NOT `git add -A` here. Anything already sitting in
    # this directory the first time refine touches it (an existing memory
    # file, say) belongs to whichever `record` call names it — sweeping it
    # into an anonymous init commit would strip it of the evidence trail
    # that is the entire point of this tool.
    (path / ".gitkeep").touch(exist_ok=True)
    _run(["git", "add", ".gitkeep"], cwd=path)
    _run(["git", "commit", "-q", "-m", "refine: initialize durable store"], cwd=path)
    return path


def cmd_record(args: argparse.Namespace) -> int:
    if args.kind not in VALID_KINDS:
        print(f"error: --kind must be one of {VALID_KINDS}", file=sys.stderr)
        return 2

    paths = [Path(p).resolve() for p in args.paths]
    if not paths:
        print("error: at least one --path is required — record what actually changed", file=sys.stderr)
        return 2

    # Group changed paths by which repo owns them. A memory-dir path that
    # isn't a repo yet gets one; anything else must already be tracked —
    # this tool commits changes, it doesn't decide a project should start
    # being version-controlled.
    by_repo: dict[Path, list[Path]] = {}
    for p in paths:
        root = _git_repo_root(p)
        if root is None:
            memory_root = memory_dir_for(Path.cwd())
            if memory_root in p.parents or p == memory_root:
                root = _ensure_repo(memory_root)
            else:
                print(f"error: {p} is not inside any git repo and is not the memory store", file=sys.stderr)
                return 2
        by_repo.setdefault(root, []).append(p)

    event_id = uuid.uuid4().hex[:12]
    message = (
        f"refine({args.kind}): {args.summary}\n\n"
        f"Evidence: {args.evidence}\n"
        f"Expected outcome: {args.outcome or '(not stated)'}\n"
        f"Refine-Id: {event_id}"
    )

    commits: dict[str, str] = {}
    for root, repo_paths in by_repo.items():
        rel = [str(p.relative_to(root)) for p in repo_paths]
        _run(["git", "add", *rel], cwd=root)
        status = _run(["git", "status", "--porcelain", *rel], cwd=root)
        if not status.stdout.strip():
            print(f"note: no staged changes under {root} for {rel} — nothing to commit there", file=sys.stderr)
            continue
        _run(["git", "commit", "-q", "-m", message], cwd=root)
        sha = _run(["git", "rev-parse", "HEAD"], cwd=root).stdout.strip()
        commits[str(root)] = sha

    if not commits:
        print("error: nothing was actually changed under any of the given paths", file=sys.stderr)
        return 1

    LOG_DIR.mkdir(parents=True, exist_ok=True)
    event = {
        "id": event_id,
        "created_at": _now(),
        "kind": args.kind,
        "scope": args.scope,
        "summary": args.summary,
        "evidence": args.evidence,
        "outcome": args.outcome or "",
        "paths": [str(p) for p in paths],
        "commits": commits,
    }
    with LOG_FILE.open("a") as f:
        f.write(json.dumps(event) + "\n")

    print(f"recorded refinement {event_id} ({len(commits)} repo(s) committed)")
    return 0


def _load_events() -> list[dict]:
    if not LOG_FILE.exists():
        return []
    events = []
    for line in LOG_FILE.read_text().splitlines():
        line = line.strip()
        if line:
            events.append(json.loads(line))
    return events


def cmd_history(args: argparse.Namespace) -> int:
    events = _load_events()
    if args.kind:
        events = [e for e in events if e["kind"] == args.kind]
    for e in events[-args.limit :]:
        print(f"{e['id']}  {e['created_at']}  [{e['kind']}/{e['scope']}]  {e['summary']}")
    if not events:
        print("(no refinements recorded yet)")
    return 0


def _find_event(event_id: str) -> dict | None:
    for e in _load_events():
        if e["id"] == event_id:
            return e
    return None


def cmd_show(args: argparse.Namespace) -> int:
    event = _find_event(args.id)
    if event is None:
        print(f"error: no refinement with id {args.id}", file=sys.stderr)
        return 1
    print(json.dumps(event, indent=2))
    print()
    for repo, sha in event["commits"].items():
        print(f"--- diff in {repo} ({sha[:8]}) ---")
        diff = _run(["git", "show", "--stat", "-p", sha], cwd=Path(repo))
        print(diff.stdout)
    return 0


def cmd_rollback(args: argparse.Namespace) -> int:
    event = _find_event(args.id)
    if event is None:
        print(f"error: no refinement with id {args.id}", file=sys.stderr)
        return 1

    failures = []
    for repo, sha in event["commits"].items():
        # `revert`, not `reset` — this adds a new commit that undoes the
        # change rather than erasing history, so a rollback is itself
        # visible and can, if it turns out to be wrong, be rolled back too.
        result = _run(["git", "revert", "--no-edit", sha], cwd=Path(repo))
        if result.returncode != 0:
            failures.append((repo, result.stderr.strip()))

    if failures:
        for repo, err in failures:
            print(f"error reverting in {repo}: {err}", file=sys.stderr)
        return 1

    print(f"rolled back refinement {args.id} ({len(event['commits'])} repo(s))")
    return 0


def cmd_brief(args: argparse.Namespace) -> int:
    """Print a SessionStart hook envelope summarizing recent refinements.

    This is what closes the gap a plain `history` command leaves open: nobody
    reads `refine.py history` unprompted at the start of a session, so
    anything recorded here would otherwise only ever surface when it's
    manually asked for. Wired as a SessionStart hook (see the skill's
    SKILL.md), this runs automatically and its stdout — this function's JSON
    — is injected straight into context, the same way memory files already
    are.

    Silence on purpose when there's nothing relevant: printing "no
    refinements yet" every single session would itself be the kind of noise
    this whole tool exists to avoid.
    """
    events = _load_events()
    my_memory = str(memory_dir_for(Path.cwd()))
    relevant = [e for e in events if e["scope"] == "global" or my_memory in e["commits"]]
    relevant = relevant[-args.limit :]

    if not relevant:
        print(json.dumps({}))
        return 0

    lines = [f"- [{e['kind']}/{e['scope']}] {e['summary']} — {e['evidence']}" for e in relevant]
    digest = (
        "Recent `refine` entries for this project (run `refine.py history`/`show <id>` "
        "for the full record and diff):\n" + "\n".join(lines)
    )
    print(
        json.dumps(
            {
                "hookSpecificOutput": {
                    "hookEventName": "SessionStart",
                    "additionalContext": digest,
                }
            }
        )
    )
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)

    record = sub.add_parser("record", help="commit a change as an evidence-backed refinement")
    record.add_argument("--kind", required=True, choices=VALID_KINDS)
    record.add_argument("--scope", default="local", choices=VALID_SCOPES)
    record.add_argument("--summary", required=True, help="one sentence: what changed")
    record.add_argument("--evidence", required=True, help="what in the trajectory justifies this")
    record.add_argument("--outcome", default="", help="what should improve, and how to check")
    record.add_argument("--path", dest="paths", action="append", required=True, help="a changed file; repeatable")
    record.set_defaults(func=cmd_record)

    history = sub.add_parser("history", help="list past refinements")
    history.add_argument("--kind", choices=VALID_KINDS)
    history.add_argument("--limit", type=int, default=20)
    history.set_defaults(func=cmd_history)

    show = sub.add_parser("show", help="show one refinement's full record and diff")
    show.add_argument("id")
    show.set_defaults(func=cmd_show)

    rollback = sub.add_parser("rollback", help="revert a refinement's commit(s)")
    rollback.add_argument("id")
    rollback.set_defaults(func=cmd_rollback)

    brief = sub.add_parser("brief", help="SessionStart hook: print recent refinements as injectable context")
    brief.add_argument("--limit", type=int, default=8)
    brief.set_defaults(func=cmd_brief)

    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())

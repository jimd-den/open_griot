---
name: prime-repl
description: Run a persistent Python namespace as a scratch workspace so large data never has to enter the conversation as text. Use this whenever a task involves reading/filtering/aggregating a large file, log, JSON blob, CSV, API response, or search-result set; whenever you'd otherwise print thousands of lines just to compute one number; or whenever a multi-step computation needs intermediate state (parsed structures, partial results, running totals) to survive across several tool calls without being re-derived or re-pasted each time. Trigger this proactively for "analyze this log", "summarize this dataset", "find the N worst/biggest/slowest rows", "diff these two large outputs", or any data-wrangling task — don't wait to be told to use a REPL by name.
---

# prime-repl

A persistent Python process, reachable from ordinary Bash calls, that keeps
one namespace alive across as many calls as you make to it. Load big things
into variables there; only pull small answers back out.

## Why this exists

Every Bash call you make starts a fresh shell — nothing you assign in one
call is visible in the next. The normal workaround is to `cat`/`print` data
back into your own context so a later step can see it, which is exactly
backwards for anything large: a 50,000-row log, a big JSON API response, a
directory's worth of file contents. Printing it costs tokens proportional to
its size whether or not the task needs to *read* all of it.

This skill is modeled on [Prime Agent](https://github.com/PrimeIntellect-ai/prime-agent)'s
Recursive Language Model idea — *prompt-as-a-variable*: treat large context as
something a program holds and queries, not something that has to be re-stated
in the conversation. Prime Agent implements this with a full Jupyter kernel
wired to its own TypeScript host process; that specific mechanism can't run
outside Prime Agent itself. What's reproduced here is the *effect* — one
Python namespace, alive between calls, computed against instead of read
through — using nothing but the standard library. `scripts/daemon.py` has the
fuller design note on that distinction.

## The discipline

1. **Load once, use many times.** Read a file, fetch a response, or run a
   shell command *inside* the REPL and bind the result to a variable. Don't
   pipe it through your own context first.
2. **Compute, then print small.** Filter, aggregate, index, slice — do the
   reduction in code, and print only the number, row, or short list that is
   the actual answer. `len(x)`, `x[:5]`, `sum(...)`, a boolean-masked count —
   not the full structure.
3. **Never `print(big_thing)`.** If you're not sure something is small,
   check `len()` first, or use `repl vars` to see its size before deciding
   whether to look closer.
4. **Reach for a subagent, not this, when the work is about reasoning.**
   This is for data a program can reduce mechanically. When a subtask needs
   independent judgment — reviewing code, researching a question, drafting
   something — that's what the `Agent` tool's subagents are for; don't try to
   make this REPL do their job. See "What maps to what" below.

## Quick start

All commands run through the wrapper — never call `daemon.py`/`client.py`
directly, and never invent your own socket path:

```bash
REPL=.claude/skills/prime-repl/scripts/repl   # path from a project that has this skill installed

$REPL ensure                    # idempotent: starts the daemon if it isn't already running
$REPL exec 'x = 1 + 1; print(x)'
$REPL exec @path/to/script.py   # code from a file, for anything longer than one line
$REPL vars                      # what's resident right now, with sizes, no values printed
$REPL reset                     # clear the namespace; daemon stays up
$REPL stop                      # shut it down when the task is done
```

One daemon per working directory (the wrapper derives the socket name from
`pwd`), so unrelated projects never share a namespace. Always call `stop`
once you're done with a task that used this — it is a real background
process and won't exit on its own.

## Example: reducing a large log before deciding what matters

```bash
$REPL ensure

$REPL exec '
with open("server.log") as f:
    lines = f.readlines()
print(f"{len(lines)} lines loaded")
'

$REPL exec '
errors = [l for l in lines if " ERROR " in l]
by_minute = {}
for l in errors:
    minute = l[:16]  # "2026-08-16 17:0"
    by_minute[minute] = by_minute.get(minute, 0) + 1
worst_minute = max(by_minute, key=by_minute.get)
print(f"{len(errors)} errors; worst minute: {worst_minute} ({by_minute[worst_minute]})")
'
```

Only two short lines of output ever reach the conversation, regardless of
whether the log was 500 lines or 5 million.

## What maps to what, relative to Prime Agent

Prime Agent's RLM bundles three ideas into one kernel: a programmatic
scratch namespace, `rlm(...)` for spawning child agents, and a durable
"harness" of memories/skills/subagent specs. Only the first is reproduced
here, deliberately:

| Prime Agent concept | What to use here instead | Why not reproduce it |
| --- | --- | --- |
| Persistent kernel, `prompt-as-a-variable` | **This skill** | Fully reproducible without their host. |
| `rlm.run(...)` — spawn a child agent | The **`Agent`** tool | Real subagent spawning is a first-class part of this harness already; reimplementing Prime Agent's cross-process spawn protocol would just be a worse version of a tool that already exists. |
| `rlm.harness` — durable memory/skills/subagent notes | **Memory files** (`~/.claude/projects/*/memory/`) and the **`Skill`** system | Same idea, native mechanism — a separate JSON store would just be a second, unsynchronized copy of the same kind of fact. |
| `/refine` — evidence-backed self-improvement of harness state | The **`refine`** skill (sibling to this one) | Reproducible without their host: git-based commit trail + one-command rollback around edits to memory/CLAUDE.md/subagent specs. See `refine`'s own SKILL.md. |

## Files

- `scripts/daemon.py` — the namespace server. Read its module docstring for
  the full design rationale.
- `scripts/client.py` — one-shot client used by the wrapper; not normally
  called directly.
- `scripts/repl` — the lifecycle wrapper described above. Always use this.

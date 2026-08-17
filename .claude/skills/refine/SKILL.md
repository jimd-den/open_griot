---
name: refine
description: Record small, evidence-backed edits to durable state (memory files, CLAUDE.md prompt notes, subagent specs in .claude/agents/, skills) with a git-based paper trail and one-command rollback. Use this whenever you're about to persist something you learned mid-task — a repeated correction, a reusable tactic, a project fact, a delegation pattern worth turning into a subagent — rather than editing memory/CLAUDE.md/agent files with no record of why. Also use to review past refinements or undo one that turned out wrong. Trigger on: "remember this", "always do X from now on", "make this a skill/subagent", or noticing you're about to make the same correction the user already gave once.
---

# Refine

A discipline plus a safety net for persisting things across sessions.

## Why this exists

[Prime Agent](https://github.com/PrimeIntellect-ai/prime-agent)'s `/refine`
reviews a conversation, proposes small Create/Update/Delete edits to its
"continual harness" (prompt notes, memories, skills, subagent specs), and
keeps a history so a bad edit can be undone. The *planning* half of that —
an LLM reading the trajectory and drafting the edit — isn't a separate
component to build; that's just you, doing the same thing you'd do anyway
when you decide something is worth remembering. What was missing was the
other half: a record of *why*, and a way back out. That's what this skill
adds to editing memory files directly.

## The discipline

Before writing to a memory file, `CLAUDE.md`, or `.claude/agents/*.md`, ask
the same four questions `/refine`'s planner is required to ask:

1. **Is there real evidence for this?** A single unusual event isn't a
   pattern. A correction the user had to give, a failure that would recur,
   an explicit preference — that's evidence.
2. **What's the smallest artifact that captures it?**
   - A durable fact, preference, or project detail → a **memory** file.
   - A narrow behavioral policy for this project → a **CLAUDE.md** addendum
     (never rewrite the whole file for one addendum).
   - A repeated delegation role → a **subagent spec** (`.claude/agents/<name>.md`).
   - A repeated multi-step procedure → a **skill** (use `skill-creator` for
     that; this tool only records the change once it exists).
3. **What should improve, and how would you check?** Write this down before
   you write the edit — it's what makes a later rollback decision informed
   rather than a guess.
4. **Is this local or global?** Local (default) means specific to this
   project. Global means a cross-project lesson about the user or about how
   you should generally operate — rare, and worth a second thought before
   choosing it.

Then make the edit with your normal file tools, and record it:

```bash
REFINE=~/.claude/skills/refine/scripts/refine.py   # once installed globally

python3 "$REFINE" record \
  --kind memory \
  --scope local \
  --summary "One sentence: what changed" \
  --evidence "What in this session justifies it" \
  --outcome "What should improve, and how to check" \
  --path /path/to/the/file/you/just/edited
```

`--path` is repeatable if one refinement touched more than one file.

## Reviewing and undoing

```bash
python3 "$REFINE" history                 # recent refinements, newest last
python3 "$REFINE" history --kind subagent  # filter by kind
python3 "$REFINE" show <id>                # full record + the actual diff
python3 "$REFINE" rollback <id>            # revert it (as a new commit, not history rewriting)
```

Roll back when a persisted memory or policy turns out to be wrong, overly
broad, or based on a misread of what the user actually wanted — the same
judgment call as noticing any other mistake, just with a command to act on
it instead of hand-editing files back to a remembered prior state.

## How storage works

Memory lives outside any project's own repository, so `record` gives it its
own tiny git repo on first use — initialized empty, so the very first real
memory you record is the first real commit, not swallowed into an anonymous
setup commit. Anything already inside a git-tracked project (`CLAUDE.md`,
`.claude/agents/`, project skills) commits through that project's existing
repo; this tool never `git init`s a project directory on your behalf, only
its own memory store.

One global index at `~/.claude/refine/refinements.jsonl` records every
refinement across every project, so `history` and `rollback` work without
having to remember which repo a given change actually landed in.

## What's deliberately not reproduced

Prime Agent's harness also drives `rlm(...)` subagent spawning through this
same store. Don't route subagent *invocation* through here — use the
`Agent` tool directly, the same way you always would. This tool only records
that a reusable subagent role was worth writing down, not the act of
calling one.

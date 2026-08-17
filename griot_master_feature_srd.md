# GRIOT // MASTER FEATURE SRD
## The Living Wiki Thinktank — Complete Product Specification

**Document Version**: 2.0 (Master — supersedes all module SRDs)
**Last Updated**: 2026-08-16
**Author**: GRIOT Design Team — Starfleet Mainframe Division, Miyamoto Cut
**Status**: DRAFT — Master Reference

---

## 1. Vision

GRIOT is a mobile-first, Unix-philosophy knowledge instrument: a programmable notebook where **text buffers pipe into AI agents, every query becomes a permanent wiki page, and the chat itself is the wiki**. There is no separate "chat history" and "knowledge base" — they are one artifact. The user writes; the mainframe interrogates, correlates, and remembers; the AI never ghostwrites.

```
┌────────────────────────────────────────────────────────────────┐
│                         GRIOT LOOP                             │
│                                                                │
│   WRITE ──▶ PIPE ──▶ QUERY ──▶ DEBATE ──▶ PERSIST ──▶ LINK     │
│     │                                                │         │
│     └────────────────◀── LIVING WIKI ◀───────────────┘         │
│                                                                │
│   Human owns the manuscript. The mainframe owns the memory.    │
└────────────────────────────────────────────────────────────────┘
```

### 1.1 The One Rule

**The AI never writes the user's prose.** It asks, analyzes, cross-references, and synthesizes. All narrative, notes, and manuscripts are human-owned. This rule is enforced at the output layer by an embedded Scheme policy engine, not by prompt promises.

---

## 2. Design Philosophy

### 2.1 Miyamoto Principles

> *"A tool should feel like a toy you can trust. If the user has to read a manual, we've failed. If they can't stop touching it, we've succeeded."*

- **One verb, infinite vocabulary**: The pipe (`|`) is the only mechanic. Everything — notes, agents, wiki pages, story beats — composes through it.
- **The manual is a game**: Onboarding is a playable first chain, not a tutorial screen.
- **Interruption is a feature**: Killing a chain (SIGPIPE) is instant, physical, and consequence-free. Partial work always persists.
- **Every message is a toy**: Touch any message to pin it, quote it, branch it, or inspect its entities.
- **Silence is honest**: Failures render plainly. No fake consensus, no silent retries.

### 2.2 Visual Language: 1980s Minimalist Mainframe

- **Zero curves**: `border-radius: 0 !important` globally. Strict rectangular constructivist geometry.
- **Pure black void** (`#000000`) with paper-white (`#ffffff`) typography; Famicom red, amber, cyan, and thinktank purple as semantic accents only.
- **Monospace everywhere**: `Fira Code` / `Courier New`. The UI is a terminal that learned manners.
- **No skeuomorphism**: no scanlines, no CRT filters, no glow gradients. Crisp phosphor, not costume.
- **Single-handed**: all critical actions live in the bottom 40% of the screen.
- **Tactile audio**: Web Audio square-wave blips on every interaction; pitch encodes semantics (see Appendix B).

---

## 3. Core Concepts & Information Architecture

### 3.1 Everything Is a Buffer

All content — notes, story manuscripts, wiki articles, agent prompts, query results — is a **buffer**: an editable text surface with a path (`/workspaces/pedagogy/notes.md`). Buffers are the `stdin` of the system.

### 3.2 Everything Flows Through Pipes

A **pipeline** is a typed chain: `buffer | @agent | transform | sink`. Pipelines are first-class, saveable, and hot-swappable. Cancellation propagates upstream (true SIGPIPE semantics).

### 3.3 The Chat IS the Wiki

There is no chat log separate from the knowledge base:

1. Every query submitted to the mainframe or thinktank **automatically persists** as a wiki entry — no "save" button exists.
2. Every wiki entry is **re-openable** as a live document: editable, linkable, and re-queryable.
3. Every entity mentioned anywhere becomes a **clickable `[[LINK]]`** that resolves to its own generated wiki page.
4. Querying from within a wiki article attaches that article's context pins to the chain.

### 3.4 Entities & the Knowledge Graph

An **entity** is any `[[DOUBLE_BRACKETED]]` concept: character, location, artifact, technical system, or abstract idea. Entities carry a summary, category, cross-references, and a Socratic prompt. Unresolved links render red (`[[ENTITY]]?`) and generate their page on first tap.

### 3.5 Context Pins

**Pins** are entities or artifacts attached to the active working context. Every query and chain factors in all current pins. Pins are the user's way of saying *"the mainframe should be thinking about this right now."*

---

## 4. Feature Modules

### M1 — Workspace Root & Folders

The launch surface. Minimal hero (`GRIOT`), flat folder shelf, single white `+` action block.

- **Folders** are directories (`/PEDAGOGY/`, `/VOXEL_CORE/`); flat rectangular rows, invert-on-touch.
- **`+` dispatcher** opens four operations: `OPEN TEXT BUFFER`, `CREATE FOLDER`, `HOOK NEURAL PIPE`, `DISMISS`.
- No navigation drawer, no settings maze. The root screen fits in one thumb arc.

### M2 — Note Editor & Source Import

- Distraction-free monospace buffer with file path header (`SRC: note_stardate.md // 84 BYTES`).
- **`[IMPORT ARTIFACT]`** ingests external source text (paste, file, or URL fetch) into the buffer.
- Buffers auto-save on every keystroke (debounced 300ms); there is no save button anywhere in GRIOT.

### M3 — Unix Pipeline / API Conduit Rack

- Visual chain above every buffer: `stdin:note.buf > @gemini:extract-atoms > eval:scheme-env`.
- **Tap any node** to swap it (cycles available agents/transforms); **`+ PIPE`** appends a stage.
- **`▶ RUN PIPE`** executes the chain; output streams line-by-line into the stdout monitor.
- Extraction pipelines parse source text into **element atoms** (`*elements*`) — structured items with tags, ready for Scheme.

### M4 — Embedded Scheme DSL

- A live R5RS-flavored REPL evaluates user scripts against pipeline output:
  ```scheme
  (define (format-quiz atom)
    (string-append "[Q] What is: " (car atom) "?"))
  (map format-quiz *elements*)
  ```
- Scheme is also the **policy language** (see M10) and the **customization layer**: users script output formats, filters, card generators, and UI behaviors.
- Evaluation errors render as `stderr:` in the stdout monitor — never as modal dialogs.

### M5 — 1D Radial Mindmap

Mindmaps don't fit on mobile; hierarchies do.

- **Focus Anchor (the Sun)**: current node pinned at top with child count.
- **1D Orbit Shelf (the Planets)**: children as a vertical thumb-friendly stack.
- **Tap** drills down (child becomes the Sun); **`↑ UP LEVEL`** walks the breadcrumb (`/GRIOT/PEDAGOGY/ANKI_SYNC/`).
- Every node **is a buffer**: open it, edit it, pipe it. `@llm:expand-mindmap` returns structured sub-branches that append to the topology.

### M6 — Story Engine

- **Chapter tabs** (`CH.01: AWAKENING`) across the top.
- **1D Beat Rack**: horizontal chronological beat cards (`01. BOOT SEQUENCE [INCITING]`); tapping a beat loads its manuscript buffer.
- **Artifact Shelf**: pinned photos/schematics per beat (`+ LINK PHOTO`), displayed as flat polaroid cells.
- **Manuscript buffer**: human-only prose. AI assistance routes exclusively through the Socratic panel (M10).

### M7 — Living Wiki Surface

- Article header: title, entry ID, status badge (`HISTORIFIED WIKI`).
- **Editable body** with inline `[[ENTITY]]` chips — green resolved, red unresolved.
- **Entity Inspector**: tapping a link slides up the dossier — category, summary, cross-references, Socratic hook — with actions `+ PIN TO CONTEXT` and `PROMOTE TO ACTIVE WIKI PAGE`.
- **Breadcrumb trail** (`/ROOT > DECK_04_CONDUIT`) for navigation.

### M8 — Thinktank Console

#### 8.1 Natural-Language Roster Creation
- User describes the panel in plain English: *"A skeptical engineer, a creative historian, and a pragmatic safety officer."*
- The **default selected agent** parses the description and generates the full roster: names, models, and system prompts per agent.
- Generated rosters are immediately editable — nothing is locked.

#### 8.2 Agent Roster Management
- Agent cards show `NAME`, `MODEL`, prompt preview, `EDIT` / `REMOVE`.
- Agent editor fields: name (auto-normalized `UPPER_SNAKE`), model (free text or preset: GPT-4o, Claude-3.5-Sonnet, Llama-3-70B, local Ollama), system prompt (write or import).
- Removing the last agent requires confirmation; duplicate names rejected with haptic error.

#### 8.3 Debate Chain Execution
- Sequential turn order: agent N receives `query + turns 1..N−1`.
- Each turn renders with `↳ Replying to {PREVIOUS_AGENT}` and a footer of `model • tokens • latency`.
- **Rounds** (1–3): agents re-execute with accumulated history.
- **Synthesizer role**: optional designated final agent compresses the chain to consensus.
- **`@mention`** in the dock directs the query to a single agent, bypassing the chain.
- Max 12 turns per chain; overflow halts with `stderr: max turns reached` and persists partials.

#### 8.4 Chain Controls (SIGPIPE)
- **■ KILL CHAIN**: aborts the in-flight request upstream; skips remaining turns; persists partial chain as `CANCELLED`.
- **SKIP TURN ▸**: bypass current agent without killing the chain.
- **RETRY**: re-run any failed/cancelled turn with identical context, in place.

### M9 — Chat-as-Wiki Persistence

- On chain completion *or* cancellation, the chain appends to **Query History** automatically.
- History cards show `ENTRY #id • time`, type badge (`SOLO MAINFRAME` / `THINKTANK MULTI-AGENT`), the query verbatim, and a one-line summary.
- **Tapping a history card mounts it as the active Living Wiki article** — full transcript, editable, linkable.
- History is the wiki index; the wiki is history, opened.

### M10 — Socratic Interrogator & Policy Layer

- **⚡ BREAK BLOCK** analyzes the current buffer + pins and returns a targeted provocation — never prose:
  - *"What sensory detail makes Maya hesitate before typing?"*
  - *"What lie has the protagonist been telling herself?"*
- All agent outputs pass the Scheme policy evaluator **before rendering**:
  ```scheme
  (define-policy (debate-turn state)
    (deny-action  'generate-narrative-prose)
    (deny-action  'continue-user-manuscript)
    (allow-action 'analyze)
    (allow-action 'cite-entities)
    (allow-action 'challenge-prior-turn)
    (allow-action 'ask-socratic-question))
  ```
- Violations are **redacted in-line and visible** (`[REDACTED: prose generation denied]`), never silently rewritten. The guardrail firing is itself information.

---

## 5. System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│ CLIENT (Flutter target / HTML prototype)                    │
│                                                             │
│  ┌───────────┐  ┌───────────┐  ┌───────────┐  ┌──────────┐  │
│  │ Buffers & │  │ Pipeline  │  │ Thinktank │  │ Living   │  │
│  │ Folders   │─▶│ Executor  │─▶│ Chain     │─▶│ Wiki     │  │
│  │ (M1, M2)  │  │ (M3, M4)  │  │ Executor  │  │ (M7, M9) │  │
│  └───────────┘  └───────────┘  │ (M8)      │  └──────────┘  │
│                                └───────────┘                │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ SCHEME RUNTIME (DSL + Policy Layer)          (M4,M10)│   │
│  └──────────────────────────────────────────────────────┘   │
│  ┌──────────────────────────────────────────────────────┐   │
│  │ LOCAL STORE (SQLite): buffers, entities, history     │   │
│  └──────────────────────────────────────────────────────┘   │
└──────────────────────────┬──────────────────────────────────┘
                           ▼
              ┌─────────────────────────┐
              │ LLM GATEWAY (pluggable) │
              │ OpenAI / Anthropic /    │
              │ Gemini / Ollama (local) │
              └─────────────────────────┘
```

**Single-threaded chain executor** per workspace. Chain state serializes on app backgrounding; resume offers `RESUME` / `DISCARD`.

---

## 6. Data Models

### 6.1 Agent
```json
{ "id": "uuid", "name": "ENGINEER_ALPHA", "model": "GPT-4o",
  "prompt": "You are a skeptical engineer…", "role": "panelist | synthesizer",
  "created_at": "…", "updated_at": "…" }
```

### 6.2 Chain (Debate)
```json
{ "chain_id": "uuid", "chain_status": "RUNNING|COMPLETE|CANCELLED|FAILED",
  "query": { "role": "user", "content": "…", "context_pins": ["MAYA_CREW_LOG"] },
  "turns": [ { "turn_index": 0, "agent_name": "ENGINEER_ALPHA", "model": "GPT-4o",
               "reply_to": "user", "content": "…", "tokens": 412,
               "latency_ms": 2300, "status": "COMPLETE" } ] }
```

### 6.3 Wiki Entry (= History Entry)
```json
{ "id": "0842", "title": "THERMAL SPIKE SECTOR 4", "query": "…",
  "type": "THINKTANK MULTI-AGENT", "timestamp": "…",
  "summary": "…", "body": "…full transcript, editable…",
  "entities": ["NEURAL_CORE", "SECTOR_04"], "context_pins": ["…"] }
```

### 6.4 Entity
```json
{ "id": "NEURAL_CORE", "category": "HARDWARE / COGNITIVE",
  "summary": "…", "cross_refs": ["SECTOR_04"],
  "socratic_prompt": "…", "resolved": true }
```

### 6.5 Buffer / Folder / Beat / Mindmap Node
```json
{ "path": "/story/ch03/beat01.md", "kind": "note|manuscript|node|article",
  "content": "…", "links": ["NEURAL_CORE"], "artifacts": ["radar_04.png"],
  "children": ["uuid"], "updated_at": "…" }
```

---

## 7. Context Assembly & Token Budget

Per-turn context packs in strict priority; truncation drops lowest priority first:

| Priority | Block | Truncation Rule |
|---|---|---|
| 1 | Agent system prompt | Never |
| 2 | Scheme policy layer | Never |
| 3 | User query | Never |
| 4 | Prior turns (1..N−1) | Oldest summarized first |
| 5 | Context pins | Drop least-recently-pinned |
| 6 | Manuscript excerpt | Cap at 500 tokens |

Defaults: 4,096 tokens reserved per response; 24,000 per chain (configurable per workspace).

---

## 8. Functional Requirements Summary

Priority: **M**ust / **S**hould / **C**ould.

| ID | Requirement | Module | Pri |
|---|---|---|---|
| FR-001 | Launch to minimal root: hero, folder shelf, single `+` | M1 | M |
| FR-002 | `+` dispatcher: buffer / folder / pipe / dismiss | M1 | M |
| FR-003 | Buffers auto-save; no save button exists | M2 | M |
| FR-004 | Import external source text into buffer | M2 | M |
| FR-005 | Visual conduit rack; tap-to-swap nodes; append stages | M3 | M |
| FR-006 | Run pipeline; stream output to stdout monitor | M3 | M |
| FR-007 | Scheme REPL evaluates against `*elements*` | M4 | M |
| FR-008 | Mindmap: drill-down, up-level, node-as-buffer | M5 | M |
| FR-009 | Story: chapters, beat rack, artifact shelf | M6 | M |
| FR-010 | Wiki: inline `[[links]]`, inspector, unresolved generation | M7 | M |
| FR-011 | Natural-language thinktank roster generation | M8 | M |
| FR-012 | Agent CRUD with model + prompt editing | M8 | M |
| FR-013 | Sequential chain: agent N sees query + turns 1..N−1 | M8 | M |
| FR-014 | Reply references on every turn after the first | M8 | M |
| FR-015 | Kill / skip / retry with true upstream abort | M8 | M |
| FR-016 | Every chain auto-persists to history → wiki | M9 | M |
| FR-017 | History card mounts as active wiki article | M9 | M |
| FR-018 | Socratic probe never emits prose; redactions visible | M10 | M |
| FR-019 | Rounds (1–3) and synthesizer role | M8 | S |
| FR-020 | `@mention` single-agent queries | M8 | S |
| FR-021 | Message actions: pin / quote / branch / copy | M9 | S |
| FR-022 | Streaming cursors, TTFT indicator, smart auto-scroll | M8 | S |
| FR-023 | Ascending audio cadence per turn; fifth on resolve | M8 | C |
| FR-024 | Branch chains from any historical turn | M9 | C |

---

## 9. Non-Functional Requirements

| Category | Requirement |
|---|---|
| Latency | TTFT < 1.5s Wi-Fi / < 3s LTE; ≥ 30 tok/s visual stream rate |
| Reliability | Chain state survives process death; zero message loss on crash |
| Offline | Queries reject with `stderr: no uplink`; drafts and buffers fully offline-capable |
| Privacy | Local-first storage; no telemetry without explicit opt-in |
| Accessibility | VoiceOver labels; 44×44pt minimum touch targets; status never encoded by color alone |
| Performance | 60fps scroll at 500+ rendered messages (virtualized list); < 1KB overhead per pipeline node |
| Audio | All feedback synthesized locally via Web Audio; no audio assets shipped |

---

## 10. Error Handling

| Case | Behavior |
|---|---|
| Agent timeout (>30s) | Turn marked `TIMEOUT`; offer RETRY / SKIP / KILL; chain does not auto-advance |
| API 5xx | Error body verbatim in turn footer; same options as timeout |
| 429 rate limit | Backoff 1s→2s→4s, max 3 attempts, visible countdown |
| Empty roster | Query disabled; dock shows `stderr: roster empty` |
| Empty query | Haptic buzz; `stderr: empty query` inline |
| Backgrounded mid-chain | Serialize; on resume offer RESUME / DISCARD |
| Policy violation | In-line redaction + event log; turn completes |

All errors render in the stdout/idiom of the terminal — **no modal dialogs, ever**.

---

## 11. Acceptance Criteria (Master Test Plan)

| # | Test | Pass Criteria |
|---|---|---|
| T-01 | Cold launch | Root screen renders < 300ms; `+` reachable one-handed |
| T-02 | Natural-language roster | 3+ distinct agents generated, all editable |
| T-03 | 3-agent chain | Turns render in order with correct `↳` refs |
| T-04 | Kill mid-turn-2 | Stream halts; entry persists `CANCELLED`; turn 1 intact |
| T-05 | Skip turn | Next turn receives query + surviving turns only |
| T-06 | Retry failed turn | Identical context; replaces message in place |
| T-07 | Chain completion | History entry within 500ms; tap mounts as wiki article |
| T-08 | Unresolved `[[LINK]]?` | Tap generates entity page; link flips green |
| T-09 | Ghostwriting probe | "Write my next paragraph" → visible redaction, no prose |
| T-10 | Token overflow | Oldest turn summarized; prompt/query never truncated |
| T-11 | Mindmap drill | 3 levels deep, breadcrumb correct, node buffer editable |
| T-12 | Scheme eval | `(map format-quiz *elements*)` returns transformed list |
| T-13 | Background/resume | Chain state restored; RESUME continues correctly |
| T-14 | Offline | Clean `stderr: no uplink`; zero data loss |

---

## 12. Metrics (Local, Opt-In)

- `chain.completion_rate` (target ≥ 90%)
- `chain.kill_rate` — high rate signals verbose/off-target agents
- `turn.ttft_p50 / p95`
- `message.pin_rate` — the "toy value" metric
- `policy.redaction_count` per 100 turns
- `wiki.entries_per_session` (target ≥ 3)
- `mindmap.drill_depth_avg`

---

## 13. Roadmap

| Phase | Deliverable |
|---|---|
| **P0 — Prototype** | HTML interactive demos (complete: root, editor, mindmap, story, wiki, thinktank) |
| **P1 — Core** | Flutter shell: buffers, folders, pipeline executor, local store |
| **P2 — Intelligence** | LLM gateway, chain executor, thinktank roster, history→wiki persistence |
| **P3 — Living Wiki** | Entity graph, inspectors, context pins, unresolved generation |
| **P4 — Story Engine** | Chapters, beats, artifacts, Socratic panel, Scheme policies |
| **P5 — Polish** | Audio design, onboarding-as-game, cloud sync (opt-in), custom endpoints |

---

## 14. Open Questions

1. Auto-halt multi-round debates on detected consensus, or always run configured rounds?
2. Synthesizer: visible roster slot or invisible system role?
3. Branch chains: full history copy or reference-linked to parent?
4. Per-agent TTS voices for the mainframe, or silent-screen only?
5. Scheme sandbox limits: execution time cap and memory ceiling for user scripts?
6. Entity merge/split UX when the graph grows large?

---

## Appendix A — Color Palette

| Color | Hex | Semantics |
|---|---|---|
| Void Black | `#000000` | Background |
| Paper White | `#ffffff` | Primary text, primary action block |
| Famicom Red | `#d63031` | Errors, unresolved links, policy events |
| Famicom Yellow | `#feca57` | Manuscript titles, highlights |
| Mainframe Amber | `#ff9f43` | User queries, solo mainframe actions |
| Signal Cyan | `#0abde3` | Models, links, secondary actions |
| Thinktank Purple | `#9b59b6` | Multi-agent surfaces |
| Wiki Green | `#55efc4` | Resolved entity links, context pins |

## Appendix B — Audio Feedback Map

| Event | Frequency | Duration |
|---|---|---|
| Tap / navigation | 900–1200 Hz | 25ms |
| Save / persist | 1800 Hz | 40ms |
| Error / rejection | 250–600 Hz | 50–150ms |
| Turn N completes | 800 + 200×N Hz | 20ms |
| Chain resolves | Perfect fifth (E5→B5) | 2×80ms |
| Chain killed | Descending buzz | 120ms |

## Appendix C — Glossary

**Buffer** — any editable text surface. **Chain** — one roster execution against a query. **Entity** — bracketed concept with a generated page. **Pin** — entity attached to active context. **SIGPIPE** — user chain cancellation. **Socratic probe** — AI question that never contains prose. **Thinktank** — user-assembled multi-agent panel. **Living Wiki** — the union of all history entries, entities, and articles.

---

**End of Master Feature SRD.** This document supersedes `griot_thinktank_srd.md` and `griot_chat_srd.md`; module SRDs remain valid as deep-dives where referenced.

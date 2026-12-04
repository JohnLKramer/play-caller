---
name: writing-a-playbook
description: Use when drafting or revising a roadmap of epics and work items for agents to execute, when a play's dependencies or shared files are unclear, or when a status table for a drive needs creating or updating.
---

# Writing a Playbook

## Overview
The playbook holds **intent**: what each play is, what it needs, what it depends on. The status file holds **state**, derived from sessions and PRs. Never mix them. Plays link to the open question or decision they settle; they do not restate it.

## Gather weight before writing plays
Ask the human (one structured prompt, recommended default filled in) before drafting:
- **Weight per play:** `light` (small, mechanical, well-specified), `standard`, or `heavy` (large, ambiguous, or high-stakes).
- **Cost preference:** `save tokens` (mid model wherever it can work) or `best quality` (strongest model where taste or judgment is the deliverable).

Record both in the playbook-level rules. The human's cost preference decides the model: `save tokens` means the mid model for every play, craft and visual plays included, and the strongest-model rows in `skills/play-caller/reference/models-and-modes.md` apply only on `best quality`.

## Play format (slim; add fields only when the QB needs them)
```
## B-04 Choosing a bet on touch
Type:       audit | build | brainstorm | craft | external
Outcome:    one sentence: what exists when done
Needs you:  nothing | the specific question, with a recommended default
Depends:    hard: B-01b   soft: B-05 (shares game-ui.js)
Touches:    files a player may edit; small additive edits elsewhere are fine if recorded
Weight:     light | standard | heavy   (from the human; sets the model)
Mode:       batch | interactive   (craft plays only)
```
- **audit:** read-only; report. **build:** requirements settled; tests alongside logic. **brainstorm:** any open look-and-feel or rule decision; candidates built in the real product behind a flag, human picks, then build. **craft:** taste with no measurable check (see `skills/play-caller/reference/models-and-modes.md`). **external:** work in another repo; never given to a player, the human takes it there.
- Hard = cannot start. Soft = can start in parallel, rebases and finishes after.
- Anything with an open look decision is a brainstorm, never an unattended build.

## Playbook-level rules (write once at the top)
The cost preference, settled decisions, the judgment dial (see `running-a-play`), screen shapes or other verification targets, PR conventions, and **owners of shared hot-spot files per wave** (not only Touches).

## Status file (machine-readable, strict)
One table; the QB and any dispatch loop read it, so no prose in cells.

| Item | Status | Hard deps | Needs you | Session | PR |
|---|---|---|---|---|---|

`Status` is one of `ready`, `running`, `blocked`, `done`, `parked`. `done` = PR merged. `running` = a session exists. `blocked` = a hard dependency is not done. A Mermaid graph above the table is optional; change a node and its row together.

## Workers may add plays
A finding that fits no play becomes a new play: the worker writes it in with Type, Outcome, Depends, Touches, and updates the dependency table. The first drive's biggest find was a missing "table zones" play that unblocked three others.

## Re-measure before starting
A play acting on an audit number re-measures at HEAD first: main moves.

## Common mistakes
- Stale `Touches`: workers check it against the code.
- Two plays sharing a file with no named owner: they collide semantically (both wrote the same prompt).
- Rules that cross plays (money, rounding) live in one cross-item table that any play touching money re-runs.

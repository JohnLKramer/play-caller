---
name: writing-a-playbook
description: Use when drafting or revising a roadmap of epics and work items for agents to execute, when a play's dependencies or shared files are unclear, or when a status table for a drive needs creating or updating.
---

# Writing a Playbook

## Overview
The playbook holds **intent**: what each play is, what it needs, what it depends on. The status file holds **state**, derived from sessions and PRs. Never mix them. Plays link to the open question or decision they settle; they do not restate it.

## Gather weight before writing plays
ASK_HUMAN (one structured prompt, recommended default filled in) before drafting:
- **Weight per play:** `light` (small, mechanical, well-specified), `standard`, or `heavy` (large, ambiguous, or high-stakes).
- **Cost preference for Claude:** `save tokens` or `best quality`.

Record these in the playbook-level rules. Apply the provider's model and effort policy in the `play-caller` skill's `reference/models-and-modes.md`.

## Play format (slim; add fields only when a player needs them)
```
## B-04 Choosing a bet on touch
Type:       audit | build | brainstorm | craft | interactive | external
Outcome:    one sentence: what exists when done
Needs you:  nothing | the specific question, with a recommended default
Depends:    hard: B-01b   soft: B-05 (shares game-ui.js)
Touches:    files a player may edit; small additive edits elsewhere are fine if recorded
Weight:     light | standard | heavy   (from the human)
Model:      (optional) a model choice within the provider policy in models-and-modes
Mode:       batch | interactive   (craft plays only)
```
- **audit:** read-only; report. **build:** requirements settled; tests alongside logic. **brainstorm:** any open look-and-feel or rule decision; candidates built in the real product behind a flag, human picks, then build. **craft:** taste with no measurable check (see the `play-caller` skill's `reference/models-and-modes.md`). **interactive:** the human decides live in chat; the player opens with a link to what exists, takes detailed feedback and works through it; never started without asking. **external:** work in another repo; never given to a player, the human takes it there.
- A card's heading is `## <ID> <name>`, or `###` under a `##` section whose intro applies to its cards. The ID has a digit; each field starts its own line.
- Hard = cannot start. Soft = can start in parallel, rebases and finishes after.
- Anything with an open look decision is a brainstorm, never an unattended build.

## Playbook-level rules (write once at the top)
The cost preference, settled decisions, the judgment dial (see `running-a-play`), screen shapes or other verification targets, PR conventions, and **owners of shared hot-spot files per wave** (not only Touches). To change the cap on running chats, add a line `Cap: N` above the first card.

## Status file (machine-readable, strict)
One file per playbook, linked from the playbook. A new playbook names it `<playbook-name>-status.md` and keeps it next to the playbook. An existing status file keeps its name, location and columns: read it as it is and do not rewrite it. There is one table per drive under a heading, all with this header row, which `drive` reads (`play-caller`):

| Item | Status | Hard deps | Needs you | Session | PR |
|---|---|---|---|---|---|
| C-05 | done | C-03, C-04 | none | <session-id> | #42 (magnifier panel, A) |

Each cell starts with its value. Anything after the value, such as a parenthetical note, is for people; machine reads stop at the value.
- **Item:** the play ID as written in the playbook (`C-05`, `C-06c`, `D2b`).
- **Hard deps:** comma-separated play IDs, or `none`.
- **Needs you:** `none`, or a short phrase for what the human must do (`pick a look (images)`). A cell that starts with `none` or is empty means nothing is needed; anything else means the human is needed. The full question lives in the playbook's `Needs you` field. The cell says what blocks the play now; a step the human takes after the play finishes is a note: `none (read the report after)`.
- **Session:** the session id, `claiming` (written by `drive claim`), or `none` before a snap. An empty cell also means no session.
- **PR:** the PR number (`#42`) or URL, or `none` before one exists.

`Status` is one of:
- `ready`: not started, and every hard dependency is `done`.
- `running`: a session exists and is working.
- `paused`: a session exists but stopped on a usage limit and left a handoff file (see `watching-usage`). The head coach resumes it, never respawns it.
- `blocked`: a hard dependency is not `done`.
- `done`: the PR is merged. An `audit` play with no PR is `done` once its report is written and the human has read and answered it. An `external` play is `done` when the human says so.
- `held`: waiting for the human to say go. Nothing starts it unasked.
- `outlined`: described in the playbook but not yet tasked. Nothing starts it unasked.
- `parked`: set aside on purpose, with a note saying why. Nothing starts it unasked.

Only `ready` plays are started. A Mermaid graph above the table is optional; change a node and its row together.

**Check and page:** regenerate the status page after a status write (`play-caller`); it lists every break in this format. A blank line inside a table is one.

## Brainstorm plays and shared logs
- Build candidates on one shared core and switch them only by CSS selectors plus one JS flag, so the pick is a deletion. Commit the candidates (a WIP commit) before the huddle, so git holds the history.
- A log that parallel plays append to (a decisions file) conflicts at rebase when everyone appends at the end. Give each play its own `### <play ID>` subheading, or append above a marker.
- When a rule is stated in more than one doc, name the one that wins; a play that settles it updates all of them.

## Players may add plays
A finding that fits no play becomes a new play. The player asks the human one question proposing its Weight, Depends and Needs you, keeps working on its own play while waiting, then adds the card (every field) and status row (`running-a-play`).

## Re-measure before starting
A play acting on an audit number re-measures at HEAD first: main moves.

## Common mistakes
- Stale `Touches`: workers check it against the code.
- Two plays sharing a file with no named owner: they collide semantically (both wrote the same prompt).
- Rules that cross plays (money, rounding) live in one cross-item table that any play touching money re-runs.

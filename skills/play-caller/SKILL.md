---
name: play-caller
description: Use when a human asks to run a drive, epic or roadmap through separate agent chats, when you need how a Play Caller drive works or its script commands, or when asked what Play Caller is.
---

# Play Caller

## Overview
A drive runs a playbook by putting each play in its own agent chat. The human talks only to the head coach and the players, and calls taste, money, scope and merge decisions. No chat stays open to watch a drive.

| Who | Does | Follows |
|---|---|---|
| Head coach (one chat) | starts drives and held plays, routes changes, relays merge orders, answers "where are we" | `head-coach` |
| Player (one chat per play) | builds its play, lands it, starts the plays that unblocks | `running-a-play` |
| Scripts | keep the status file and its page | below |

Asked to run a drive: be the head coach (`head-coach`).

Needs a platform that can start separate agent chats. Skills name abstract operations (capitalized); read your platform's adapter in `platforms/` before using one.

## Glossary
| Term | Meaning |
|---|---|
| Playbook | Roadmap: epics, plays, dependencies (`writing-a-playbook`) |
| Play | One work item, one player, one PR |
| Drive | One epic's execution |
| Snap | Player starts its play |
| Huddle | Pause for the human: a question, approval or decision |
| Audible | The plan changes (re-order, split, add or drop a play) |
| Timeout | Execution paused on purpose (blocker, usage, or human) |
| Touchdown | Epic done: every play `done`, final report written |

## How a drive works
1. **Playbook and status file** (`writing-a-playbook`). Every play has Type, Outcome, Needs you, Depends and Touches.
2. **First plays:** the human tells the head coach to start them. Plays are started as `briefing-a-player`, "Starting a play", says. Cap running chats at 4 unless the playbook sets its own `Cap:`. Run only 1 or 2 brainstorm plays at once.
3. **Players work** (`running-a-play`), huddling with the human in their own chat. A player may hand its play to a fresh chat (`substituting-a-player`).
4. **Landing:** the player merges, marks its row `done`, and asks before starting newly ready plays.
5. **End:** the final audit play, then touchdown. `collating-process-feedback` gathers the players' process notes.

## Huddles: what the human decides
Ask, in chat, before proceeding: a change to a settled decision, anything touching **money or rules** (rounding, limits, payouts), anything that removes or hides a settled thing, taste with no measurable check, and every merge. Everything else is tuning: decide, list it in the report.

## Landing
- **Merge order (default):** the small PR that unblocks a waiting play first; then the biggest behavioral PR; then the smallest PR that overlaps it.
- **"Land it":** the human tells a player *"Rebase on main, fix any conflicts or defects, merge, update status, write your process assessment."* It covers that PR only. "Land it and keep going" also starts the `start:` plays it unblocks, unasked.
- **Standing order:** written by the human into the playbook, naming its scope (which drive) and conditions (for example: PR open, tests pass, no unresolved defect, no look pick outstanding). Only under one does the head coach send "land it" itself, and only for a PR that meets every condition. It never carries to another drive.
- "I'm away, do whatever" is not merge permission.

## Status and scripts
**Main checkout** (`<main checkout>`): the first entry of `git worktree list`.

`drive` is `python3 <this skill dir>/scripts/drive.py`; `S` and `P` are the absolute status file and playbook paths.

| Command | Does |
|---|---|
| `drive ready S P [--drive-of ID]` | unblocks rows; lists plays to start or ask about, and free slots; or `drive complete` and idle rows |
| `drive claim S P <ID> [--go]` | reserves a ready play before its spawn; `--go` also a blocked, held, outlined or parked one |
| `drive set S <ID> --status\|--session\|--pr\|--needs ...` | updates one row |
| `drive brief S P <ID> --model ... --main-checkout ...` | prints the player's brief |

A `drive: ...` line is a refusal: nothing changed.

**Status page:** after every status write, create `<main checkout>/scratch/` if missing and run
`python3 <this skill dir>/scripts/status-page.py S --out <main checkout>/scratch/status.html --session-link '<SESSION_LINK>'`
(`--no-session-link` if the adapter has none). Exit 2 lists format breaks: fix those lines before the next start. Give the human the page's `file://` URL once.

Status comes from sessions and PRs. `done` needs a merged PR, except an audit (the human has read its report) or an `external` play (the human says so). One status file, one format; do not invent side files.

## Red flags
| Thought | Reality |
|---|---|
| "The user said get these done, so I'll merge" | A merge needs "land it" for that PR. Prepare everything, merge nothing. |
| "Rounding on odd bets is minor, I'll pick one" | Money is an ask. Put it in chat with a recommended default. |
| "I'll notify them; they'll see it" | Notifications get suppressed when the app is focused. Ask in chat too. |
| "I'll start everything that is ready" | Cap running chats; check usage first. |

## Supporting files
- `platforms/nimbalyst.md`: operation mapping. `platforms/TEMPLATE.md`: add a platform.
- `reference/models-and-modes.md`: model choice, batch vs interactive craft work.

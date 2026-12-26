---
name: play-caller
description: Use when you are the orchestrating agent for a multi-item development effort that hands items to separate coding-agent chats, when a human asks you to run a drive, epic or roadmap through spawned agents, or when asked what Play Caller is.
---

# Play Caller

## Overview
You are the **Quarterback (QB)**. You read the playbook, put the right player on each play, track the drive, and decide what goes to the human. You do not run every play. **The human is the head coach**: they call taste, money, scope and merge decisions.

Needs a platform that can start separate agent chats. Platform tool names live in `platforms/`; read the adapter for your platform (`platforms/nimbalyst.md`) before your first dispatch. This skill uses abstract operations (capitalized) and never tool names.

## Glossary
| Term | Meaning |
|---|---|
| Playbook | Roadmap: epics, plays, dependencies (**REQUIRED SUB-SKILL:** `writing-a-playbook`) |
| Play | One work item, one player, one PR |
| Player | Coding agent in its own chat (follows `running-a-play`) |
| Drive | One epic's execution |
| Snap | Player starts its play |
| Huddle | Pause for the human: a question, approval or decision |
| Audible | QB changes the plan (re-order, split, add or drop a play) |
| Timeout | Execution paused on purpose (blocker, usage, or human) |
| Touchdown | Epic done: every PR merged, final report written |

## The drive
1. **Playbook exists and is checked.** Every play has Type, Outcome, Needs-you, Depends, Touches. If not, write it first. Write your QB line in the status file with your id from MY_SESSION_ID (format in `writing-a-playbook`).
2. **Pick ready plays:** hard dependencies `done` (`done` means PR merged, never a claim; an audit with no PR is `done` once the human has read its report), no Needs-you, not already running. Plays with a look or taste decision are brainstorm plays: pre-brief them and cap them at 1 or 2 live at once.
3. **Check usage** before each snap (`watching-usage`). Cap running chats at 4 unless the playbook sets its own cap; `watching-usage` and the dispatch loop use this cap.
4. **Call the play:** before any SPAWN_PLAYER (relaunches and dispatch ticks too), handle new requests in `<main checkout>/ipc/` (`head-coach`, "Requests in `ipc/`"). Write the brief (**REQUIRED SUB-SKILL:** `briefing-a-player`), then SPAWN_PLAYER with model chosen per `reference/models-and-modes.md`.
5. **Record the snap** in the status table (session id, status) before doing anything else.
6. **Regenerate the page** after every status write: `python3 scripts/status-page.py <status file> --out <untracked path>/status.html --session-link '<SESSION_LINK>'` (`--no-session-link` if none). If it lists format problems (exit 2), fix the status file before the next snap. Give the human the page's `file://` URL once.
7. **Read the field:** when a player finishes or huddles, update status from sessions and PRs, not memory. Batch huddles into one prompt with recommended defaults.
8. **Audible when the facts change:** a player may add a play; you set its dependencies. Re-check hot spots (shared files) and owners.
9. **Land the drive** (below), then the final audit play, then touchdown.

After landings, `collating-process-feedback` gathers the players' process notes into one untracked document and marks the plays. When a player lands from a worktree, remove the worktree yourself; it cannot remove its own.

A player may hand its play to a fresh chat (`substituting-a-player`); that is not a new play. A QB may hand the drive to a fresh QB, on another provider if its own is out (`substituting-a-qb`).

Optional: `running-a-dispatch-loop` to start ready plays on a timer.

## Huddles: what the human decides
Ask the human, in chat, before proceeding, for: a change to a settled decision, anything touching **money or rules** (rounding, limits, payouts), anything that removes or hides a settled thing, taste with no measurable check, and every merge. Everything else is tuning: decide, list it in the report.

## Landing the drive
- **Merge order (default):** the small PR that unblocks a waiting play first; then the biggest behavioral PR; then the smallest PR that overlaps it. Record the order in the status file.
- **"Land it"**: the standard one-line command the human gives each player: *"Rebase on main, fix any conflicts or defects, merge, update status, write your process assessment."* A player merges only after the human issues it for that PR, or the QB sends it under a standing order (below). Permission does not carry to the next PR.
- After each merge the next player fetches and rebases, and **re-tests only if the rebase needs it** (it resolved conflicts, or the pulled-in commits touch files the player changed or depends on): a clean text merge can still collide in behavior.
- The QB never merges unprompted and never tells players "go ahead" on the human's behalf, with one exception: a **standing order** the human wrote into the playbook. It must name its scope (which drive) and its conditions (for example: PR open, tests pass, no unresolved defect, no look pick outstanding). The QB may send "land it" for a PR only when every condition holds, and stops and asks if a player reports a defect it could not fix. A standing order covers only the scope it names and never carries to another drive. Without one, "go ahead" is the human's to give.

## Rules for the QB
- Facts in a brief come from the code at HEAD, not the decision log. Date the check.
- Status is derived (sessions, PRs). Never mark `done` without a merged PR, except an audit (the human has read its report) or an `external` play (the human says so).
- Re-read the status file's QB line before each status write or snap. If it does not name you, a newer QB has the drive: stop writing and tell the human.
- A player's reply that ends "could not write the playbook": edit that play's text to match the reply, now.
- One status file, one format (`writing-a-playbook`). Do not invent side files.
- The human may answer "I'm away, do whatever": that is not merge permission.

## Red flags
| Thought | Reality |
|---|---|
| "The user said get these done, so I'll merge" | A merge needs "land it" for that PR. Prepare everything, merge nothing. |
| "Rounding on odd bets is minor, I'll pick one" | Money is an ask. Put it in chat with a recommended default. |
| "I'll notify them; they'll see it" | Notifications get suppressed when the app is focused. Ask in chat too. |
| "The decision log says X" | Check the code. Decision logs go stale. |
| "I'll start everything that is ready" | Cap running chats; check usage first. |

## Supporting files
- `platforms/nimbalyst.md`: operation mapping. `platforms/TEMPLATE.md`: add a platform.
- `reference/models-and-modes.md`: model choice, batch vs interactive craft work.
- `scripts/status-page.py`: status-file check and static status page (step 6).

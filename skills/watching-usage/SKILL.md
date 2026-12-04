---
name: watching-usage
description: Use when about to start another player chat, while several run at once, or when a plan's usage limit, an auto-pause, or a usage warning appears during a drive.
---

# Watching Usage

**Status: specified, not built.** First drive ran four strongest-model chats with no monitor; three plays were auto-paused mid-run at about 90%.

## Before each snap
Read via the platform adapter's READ_USAGE: percent of plan used, number of running chats, model mix (the strongest model costs more). On Nimbalyst the percent arrives as harness notices (about 75%, then an auto-pause at 90%), not a tool you call, so act on any such notice already in your context before snapping. If no source reports percent, ask the human once and note the answer's time.

## Thresholds (suggested; tune from data)
| Used | Action |
|---|---|
| < 75% | Dispatch normally, within the chat cap. |
| >= 75% | Stop launching new plays. Notify the human. |
| >= 90% | Tell running players to put any pending question **in chat**, then write a handoff and stop. |

## Handoff
Each player writes what is done, what is next, open questions, and branch/PR state to a handoff file in its own working directory (the path the platform's pause notice names may differ; check). Record paused plays as `running`-paused in the status table so the QB resumes them, not respawns them.

## Record
Add model and token cost per play to each process assessment, so model choice can be decided from numbers.

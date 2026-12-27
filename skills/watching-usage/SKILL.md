---
name: watching-usage
description: Use when about to start another player chat, while several run at once, or when a plan's usage limit, an auto-pause, or a usage warning appears during a drive.
---

# Watching Usage

**Status: specified, not built.** Unwatched strongest-model chats get auto-paused mid-run at about 90%.

## Before each start
Read via the platform adapter's READ_USAGE: percent of plan used, number of running chats, model mix (the strongest model costs more). On Nimbalyst the percent arrives as harness notices (about 75%, then an auto-pause at 90%), not a tool you call, so act on any such notice already in your context. No usage notice there means you are below the threshold: start, and do not stop to ask.

## Thresholds (suggested; tune from data)
| Used | Action |
|---|---|
| < 75% | Start normally, within the running-chat cap in `play-caller`. |
| >= 75% | Stop starting new plays. NOTIFY_HUMAN. |
| >= 90% | The platform auto-pauses running players at about this point; the skill adds no stop of its own. A player that gets the pause notice puts any pending question **in chat** and writes the handoff below. |

## Handoff
Each player writes its handoff as `substituting-a-player` says. If the platform's pause notice names a different path, write there and record that path in the brief's `Previous run` slot on any relaunch.

Usage is per provider: read each provider you use separately. The head coach resumes paused plays. When CHECK_PLAYER shows a play was paused, it sets the row to `paused`. Resume it, never respawn it, once its provider is below 75% or the human says go: MESSAGE_PLAYER the paused session and point it at its handoff file, then set the status back to `running`. If the human names another provider instead, start a new chat on it from the handoff (`substituting-a-player`, "Cannot spawn").

## Record
Add model and token cost per play to each process assessment, so model choice can be decided from numbers.

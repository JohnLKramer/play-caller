---
name: running-a-dispatch-loop
description: Use when the human wants ready plays started automatically on a timer while they are away, or asks whether the quarterback can poll the roadmap to launch items. Opt-in; untested.
---

# Running a Dispatch Loop

**Status: untested.** Try first on a drive with several plays that can run side by side. It pays off only when a dependency finishes and nobody is there to say so; when the chain is mostly serial and the human is the gate (merging), the loop saves only the "tell the QB" step.

## Each tick
1. Read the status table (strict format; see `writing-a-playbook`). For each `running` play, CHECK_PLAYER for status only; read a session's summary only when its status shows it stopped. A session that ended in an error, or stopped with no PR and no handoff file, is a **failed player** (see Never).
2. A play is **dispatchable** only if: status `ready`, every hard dependency `done` (an open PR does not count; an audit with no PR is `done` once the human has read its report), `Needs you` starts with `none` or is empty, Session is `none` or empty (not claimed).
3. Free slots = cap minus running. Dispatch in ID order; prefer the play others wait on.
4. **Claim before you spawn.** Write `claiming` in the play's Session cell, then SPAWN_PLAYER, then replace `claiming` with the session id before the next tick. A restart or slow tick then cannot launch it twice. A `claiming` cell left over from an earlier tick means a crash between spawn and write: do not dispatch it; look for a session for that play with CHECK_PLAYER, record its id if you find one, otherwise NOTIFY_HUMAN.
5. NOTIFY_HUMAN on each dispatch; append one line to the tick log.
6. Reschedule with WAKE_LATER only if something is running, queued or waiting on the human.

## State
Keep loop state in the playbook's status file (path in the playbook-level rules), not in memory, so a restart can pick it up: a `Loop started: <time>` line above the table (the timeout counts from it) and a `## Loop log` section below it for the tick log. The running count is the number of `running` rows. Do not create other files.

## Settings
- Interval **10 to 15 minutes** (a hand merge needs no faster response; empty ticks still cost a turn and grow context). Use a long fallback (20+ minutes) when a player's completion will wake you anyway.
- Cap on running chats: the one in `play-caller`. Check usage first (`watching-usage`); at the stop-spawning threshold, dispatch nothing and notify once, but keep ticking until the timeout so finished plays and merges are still noticed. Dispatch again when usage drops below the threshold.
- Timeout about 2 hours, then notify and stop.

## Never
- Auto-start brainstorm, taste, craft or interactive plays, or anything with "Needs you".
- Merge. Merges need "land it" from the human, and nothing announces them, so polling is how you notice them.
- Retry a failed player in a loop: log it, set the play to `parked`, notify once. A parked play is not dispatchable, so only the human can send it again.

## Stop when
Timeout; nothing left to dispatch; only human-gated plays remain (notify once, stop re-waking); the human says so.

**Human-gated** means a play with "Needs you", or a brainstorm, taste or craft play. A play that is only waiting on a dependency whose PR is open for the human to merge is not human-gated: keep ticking until the timeout so you notice the merge. A usage threshold does not stop the loop; it only pauses dispatching (see Settings).

## Open questions
Whether the human can open and talk to nested players as easily as top-level ones.

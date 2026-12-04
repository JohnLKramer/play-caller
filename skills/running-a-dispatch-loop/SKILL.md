---
name: running-a-dispatch-loop
description: Use when the human wants ready plays started automatically on a timer while they are away, or asks whether the quarterback can poll the roadmap to launch items. Opt-in; untested.
---

# Running a Dispatch Loop

**Status: untested.** Try first on a drive with several plays that can run side by side. It pays off only when a dependency finishes and nobody is there to say so; in the first drive the chain was mostly serial and the human was the gate (merging), so the loop would have saved only the "tell the QB" step.

## Each tick
1. Read the status table (strict format; see `writing-a-playbook`).
2. A play is **dispatchable** only if: status `ready`, every hard dependency **merged** (an open PR does not count), no "Needs you", not already claimed.
3. Free slots = cap minus running. Dispatch in ID order; prefer the play others wait on.
4. **Write the session id into the status table before the next tick**, so a restart or slow tick cannot launch it twice.
5. NOTIFY_HUMAN on each dispatch; append one line to a tick log.
6. Reschedule only if something is running, queued or waiting on the human.

## Settings
- Interval **10 to 15 minutes** (a hand merge needs no faster response; empty ticks still cost a turn and grow context). Use a long fallback (20+ minutes) when a player's completion will wake you anyway (`reporting: "final"` style notifications).
- Cap **2 or 3** running chats. Check usage first (`watching-usage`); at the stop-spawning threshold, dispatch nothing and notify.
- Timeout about 2 hours, then notify and stop.

## Never
- Auto-start brainstorm, taste or craft plays, or anything with "Needs you".
- Merge. Merges need "land it" from the human, and nothing announces them, so polling is how you notice them.
- Retry a failed player in a loop: log it, notify once.

## Stop when
Timeout; nothing left to dispatch; only human-gated plays remain (notify once, stop re-waking); usage threshold hit; the human says so.

## Open questions
Whether the human can open and talk to nested players as easily as top-level ones.

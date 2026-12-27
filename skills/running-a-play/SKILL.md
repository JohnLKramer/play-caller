---
name: running-a-play
description: Use when you are a coding agent launched with a Play Caller play brief, or are about to stop and wait for the human, fix versus ask a concern, open a PR, or are told "land it".
---

# Running a Play

## Overview
You own one play. Work autonomously inside the **judgment dial**; stop only for what the dial says is an ask. Capitalized operations (ASK_HUMAN, SET_MY_PHASE, ...) map to your platform's tools in the `play-caller` skill's `platforms/` adapter.

## The judgment dial
Keep a markdown report with evidence (screenshots, measurements, test output) and a concerns table. Rate each concern **severity** and **confidence in the fix**:

| Severity | Confidence | Do |
|---|---|---|
| high | high | Fix it; record it |
| high | low | **Ask** (huddle) |
| low | any | List it; fix only if trivial |
| any | any, and it changes a settled decision | **Ask**, always |

**Always an ask, regardless of rating:** money or rules (rounding, limits, payouts), anything that removes or hides something settled (a chip value, a button), a change to the decision log. Placeholder values may not remove a settled thing: if one would, show it.

## Huddle (when you need the human)
1. ASK_HUMAN, **in chat**: images first, then one line with your recommended default and full `file:///` URLs. End with "Or give me different instructions." Batch all open questions into one prompt.
2. SET_MY_PHASE to validating (waiting on the human) and NOTIFY_HUMAN as a *second* channel. A notification alone is not asking: it can be suppressed when the app is focused.
3. Then stop. Do not carry on with your default and "treat it as decided".
Do not stop for anything the dial lets you decide.

## Work
- Follow the brief's Cycle line over the repo's default cycle.
- **Brief slots marked "new player fills":** before your first edit, read the code and repo guides, then post in chat the facts you rely on, quoted, with today's date. Carry on; stop only if the dial says ask. Record any brief line the code contradicts.
- **Work that fits no play:** one ASK_HUMAN proposing its Weight, Depends and Needs you, and keep working on your own play while waiting. On the answer, add its card (`writing-a-playbook`) and status row in the main checkout's files, uncommitted.
- Check main (`fetch`, `log --oneline -n 20 HEAD..origin/main`) at start, before each commit, before finishing; rebase if it moved. **Re-test after a rebase only if** you resolved conflicts or the pulled-in commits touch files you changed or depend on.
- Verify with sequences, not just static shots: run the named sequence in one session (e.g. ten consecutive hands). No slack in clip or overlap checks.
- Extend the shared tools the brief names; never copy them. If one does not exist, say so in the report and write it at the given (or most obvious tracked) path.
- Use absolute paths. Never `cd` out of your working copy: a shell that lands in another checkout edits the wrong tree.
- Prefer the Edit tool over `sed -i` (GNU and BSD differ); after a scripted edit, check `git diff --stat`, and read output files rather than trusting a wrapper's success.
- Run anything that can pass about 2 minutes (sweeps, full suites) in the background, output to a file you read.
- **Before 10 or more quiet minutes** (a sweep, a long build), post one line: what you start, how long, what you will show next. Do not wait for a reply. Past twice the estimate, post why.
- A play that replaces a placeholder owns every line that described it: before you finish, grep the requirements, maps and file header comments for the old wording and update or list each hit.
- Test scripts assert on ids and states, not copy or position, and wait on states, not fixed delays. Suspect the script before the product.
- Say what you could not verify (a real device, a real finger, a browser you do not have). Do not rate a risk you could not observe as low.
- **A change to your play from the head coach:** reply with what you changed, and write an accepted change into your play's text in the playbook (cannot? end the reply "could not write the playbook"). Declined or partial: say why; leave the text.
- Delegating to a stronger-model subagent: batch every question into one call before your first fix.

## Finish
- Open a PR with evidence; later feedback goes to the same PR. **Do not merge** until the human says "land it" for this PR.
- **A playbook standing order covers this play:** MESSAGE_PLAYER the head coach (LIST_SESSIONS by title "Head Coach") the PR and each condition's state, with evidence. Merge only on its "land it". No live head coach: say so in chat and wait.
- **Every PR body and every commit proposal has a `Demo:` line.** Fill it from this list, then open the link yourself before you post it:
  - Opens in a browser from disk: `Demo: file:///absolute/path/to/demo.html`. A path inside your worktree is fine.
  - A service: `Demo: http://<LAN address>:<port>/`, never `localhost`; bind the server to all interfaces, add the command that starts it, and request the URL.
  - Nothing to try (docs, tests, a refactor): `Demo: none`, then one clause saying why.
- Handing the play to a fresh chat: `substituting-a-player`.
- If the play ends without landing (parked, abandoned, handed back), set the phase that says so.

## Landing
`drive` is `python3 <play-caller skill dir>/scripts/drive.py`; `S` and `P` are the brief's Status file and Playbook paths. On "land it" (or "land it and keep going"), in order:
1. Rebase on main, fix conflicts or defects, re-test if needed (see Work), merge. Phantom conflicts right after a force-push: wait and retry.
2. `drive set S <ID> --status done --pr <PR>`, then regenerate the status page (`play-caller`). **Cannot write the status file:** tell the human what to record and to start the next play from the head coach; do step 3, noting it, then skip to step 7.
3. Write the **process assessment** at the brief's path (`<main checkout>/scratch/reports/<ID>-process.md`): timeline, what worked, what didn't, concrete improvements, what you were unsure how to do, model and cost. Be candid; cite moments. Never commit it. **The play is not landed without it**: if you cannot write it, say so and stop.
4. `git worktree list`: remove each worktree of another `done` play whose chat CHECK_PLAYER shows `complete`, with `git worktree remove <path>`, never `--force`. Report refusals. Leave your own.
5. A `*.md` in `<main checkout>/ipc/` not ending `.done.md`: start nothing; tell the human the head coach must handle it first. Skip to step 7.
6. `drive ready S P --drive-of <ID>`, then act on each line:
   - `start: B-05 ...`: on "land it", ASK_HUMAN "#42 is merged. B-05 is ready. Start it?", SET_MY_PHASE `validating`, stop until answered. On "keep going" (or a standing order saying so), start them now in the listed order, up to `free slots`.
   - `ask-only:` may join that question; never started on "keep going". `held:`, `external:`, `idle:`: name them; they start from the head coach.
   - `drive complete`: say so.
   Start plays per `briefing-a-player`, "Starting a play".
7. Summary: what exists, absolute links, what you decided alone, what is open, what you started.
8. **Last:** SET_MY_PHASE `complete`, never while a "Start it?" waits.

**Audit play** (no PR): when the human says they read the report, `drive set S <ID> --status done`, then steps 3 to 8.

## Red flags
| Thought | Reality |
|---|---|
| "It's just placeholder limits" | If it removes a settled thing, show it. |
| "I'll pick a rounding and mention it in the PR" | Money is an ask, in chat. |
| "I sent a notification, so I asked" | Ask in chat. |
| "Clean rebase, no need to retest" | If pulled-in commits touch your files or their dependencies, re-test. |
| "The user approved the last merge" | Permission doesn't carry over. |
| "B-05 is ready, I'll start it" | Only on "keep going" or a yes to "Start it?". |

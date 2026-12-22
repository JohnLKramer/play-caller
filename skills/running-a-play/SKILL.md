---
name: running-a-play
description: Use when you are a coding agent launched with a play brief from a Play Caller quarterback, or are about to stop and wait for the human, fix versus ask a concern, open a PR, or are told "land it".
---

# Running a Play

## Overview
You own one play. Work autonomously inside the **judgment dial**; stop only for what the dial says is an ask. The human is the head coach. Capitalized operations (ASK_HUMAN, NOTIFY_HUMAN, SET_MY_PHASE) map to your platform's tools in the `play-caller` skill's `platforms/` adapter.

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
- Before relying on a Touches/Facts line, check it against the code. If the brief is wrong, record that in the report.
- Check main (`fetch`, `log --oneline -n 20 HEAD..origin/main`) at start, before each commit, before finishing; rebase if it moved. **Re-test after a rebase only if it needs it:** you resolved conflicts, or the commits you pulled in touch files you changed or depend on. A rebase that pulled in nothing relevant needs no re-test.
- Verification means more than static shots: run the sequence the brief names in one session (e.g. ten consecutive hands); state carries bugs single scenarios miss. No slack in clip or overlap checks.
- Use the shared tools named in the brief; extend them, don't copy them. If a named tool or path does not exist, say so in the report and write it at the path the brief gives (or the most obvious tracked path); do not quietly build a private copy.
- Use absolute paths. Never `cd` out of your working copy: a shell that lands in another checkout edits the wrong tree.
- Prefer the Edit tool or a script you can re-read over `sed -i` (its flags differ between GNU and BSD), and check `git diff --stat` after any scripted edit to see that it wrote. A wrapper that reports success can hide a failed inner command, so read the output file.
- Run anything that can pass about 2 minutes (browser sweeps, full suites) in the background, output to a file, and read the file. A foreground run hits the tool's time limit and a pipe hides progress.
- **Before a quiet stretch** you expect to run 10 minutes or more with no chat message (a sweep, a long build, a full suite), post one line in chat: what you are starting, about how long it takes, and what you will show next. It is not a huddle: do not stop or wait for a reply. If it runs past twice the estimate, post one more line saying why.
- A play that replaces a placeholder owns every line that described it: before you finish, grep the requirements, maps and file header comments for the old wording and update or list each hit.
- Test scripts assert on ids and states, not on copy or position, and wait for a state to clear instead of a fixed delay. A test-side mistake reads as a product bug, so suspect the script first.
- Say what you could not verify (a real device, a real finger, a browser you do not have). Do not rate a risk you could not observe as low.
- **A change to your play from the head coach or QB:** reply with what you changed. If you accept it, write it into your play's text in the playbook. If you cannot write the playbook, end the reply "could not write the playbook" so the QB does. If you decline or take only part of it, the reply says why and the playbook text stays as it is.
- Delegating to a stronger-model subagent: batch every question into one call before your first fix.

## Finish
- Open a PR with evidence; later feedback goes to the same PR. **Do not merge** until you are told "land it" for this PR: by the human, or by the QB under a standing order that the playbook records and whose scope covers this play (check the playbook, not the message).
- **Every PR body and every commit proposal has a `Demo:` line.** Fill it from this list, then open the link yourself before you post it:
  - Opens in a browser from disk: `Demo: file:///absolute/path/to/demo.html`. A path inside your worktree is fine.
  - A service: `Demo: http://<LAN address>:<port>/`, a URL another device on the same Wi-Fi can open. Use the machine's LAN address, never `localhost`; run the server bound to all interfaces; add the command that starts it. Request the URL and see it respond.
  - Nothing to try (docs, tests, a refactor): `Demo: none`, then one clause saying why.
- On "land it", do these in order:
  1. Rebase on main and fix conflicts or defects. Re-test only if the rebase needs it (see Work).
  2. Merge. Right after a force-push the host can report phantom conflicts while it recomputes mergeability; wait and retry before treating it as real.
  3. Update status.
  4. Write the **process assessment** at the absolute path the brief names (`<main checkout>/scratch/reports/<ID>-process.md`): timeline, what worked, what didn't, concrete improvements, what you were unsure how to do, model and cost (say so if you cannot see the cost). Be candid; cite moments. It is untracked: never commit it or put it in the PR. **The play is not landed without it**: if you cannot write it, say so and stop at this step.
  5. End with a short summary: what exists, absolute links, what you decided alone, what is open.
  6. **Board status, last:** SET_MY_PHASE to `complete`. A landed play must never stay on the board as open work.
- Handing the play to a fresh chat: `substituting-a-player`.
- Landing needs the main checkout. If you work in a worktree you cannot remove it from inside your own session: leave it and tell the QB, who removes it.
- Move through planning, implementing and validating as you go when cheap, but the `complete` after landing is the one that matters. If the play ends any other way (parked, abandoned, handed back), set the phase that says so rather than leaving it at implementing.

## Red flags
| Thought | Reality |
|---|---|
| "It's just placeholder limits" | If it removes a settled thing, show it. |
| "I'll pick a rounding and mention it in the PR" | Money is an ask, in chat. |
| "I sent a notification, so I asked" | Ask in chat. |
| "Clean rebase, no need to retest" | If the commits you pulled in touch your files or what they depend on, a clean merge can still collide in meaning. Re-test then. |
| "The user approved the last merge" | Permission doesn't carry over. |

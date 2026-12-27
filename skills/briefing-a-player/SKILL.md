---
name: briefing-a-player
description: Use when you are about to start a player on a Play Caller play, relaunch a paused one on another provider, or need what a brief slot means.
---

# Briefing a Player

`drive` is `python3 <play-caller skill dir>/scripts/drive.py`; `S` and `P` are the absolute status file and playbook paths. Capitalized operations map to tools in the `play-caller` skill's `platforms/` adapter.

## Starting a play
The head coach and a landing player both start plays this way. Do not read product code to improve the brief: the new player fills its slots.
1. Check usage (`watching-usage`). At its stop threshold, start nothing and tell the human.
2. Pick the provider, model and effort from the card's Weight and Model and the `play-caller` skill's `reference/models-and-modes.md`.
3. `drive brief S P <ID> --model "<provider model, effort>" --main-checkout <main checkout>`, then `drive claim S P <ID>` (`--go` on the human's go). A `drive: ...` refusal from either: start nothing; tell the human that line.
4. SPAWN_PLAYER with the brief as the prompt, unchanged: isolated chat, its own worktree, that model, title `<ID> <name>`.
5. `drive set S <ID> --status running --session <new id>`, then regenerate the status page (`play-caller`).
6. Spawn failed or returned no id: leave the row `claiming`, stop, and tell the human the play, the error, and that its row shows `claiming`.

## The brief
`drive brief` prints these slots in this order, then `Status file` and `Playbook` (absolute paths). Each line says what fills it; "card" is the play's fields in the playbook.
```
Your play:       the card's heading: ID and name
Previous run:    none; on a relaunch, the earlier session, why it stopped, what is pushed or merged, the handoff path
Type:            the card
Outcome:         the card
Depends:         the card, or the status row's hard deps
Touches:         the card
Hot spots:       running, paused or claimed plays whose Touches overlap
Settled:         the playbook's text above the first card and the play's section intro, verbatim
Open for you:    tuning the player may pick; rules and money are asks
Facts at HEAD:   new player: quoted lines from the code, dated
Verification:    new player: shared tools by path, targets, how many runs
Cycle:           by Type (below)
Branch/PR:       Previous run none: `git fetch origin`, branch from `origin/main` per repo guides; the absolute process assessment path
Environment:     the main checkout; new player checks shell quirks
Model:           the --model text
Land it:         only on the human's "land it", or the head coach's under a standing order
```
**Cycle by Type:** a build writes tests and skips brainstorm, spec and plan; an audit is read-only, writes a report and skips brainstorm, spec and plan; a look brainstorm builds candidates behind a query flag, the human picks, then it builds; a craft play skips spec and plan, makes a cheap first pass, then shows thumbnails of three directions for one reaction before polishing; an interactive play works with the human live (`reference/models-and-modes.md` in the `play-caller` skill).

## Relaunching on another provider
The head coach does this for a paused play whose provider is out. In-progress work matters more than a clean tree; some context will be lost, and the brief says so.
1. CHECK_PLAYER: the old session has stopped.
2. In the play's worktree, read `git status`. If dirty, stage the files by name (anything that looks like a secret or junk stays out), commit `wip: <ID> unreviewed edits from paused player`, and push to the play's branch. Never force-push; if the push or a hook fails, tell the human and stop.
3. If the newest handoff predates those edits or none exists, write the next `<ID>-handoff-<n>.md` (`substituting-a-player` for `n`) with State: the worktree is retired and the successor works where its chat starts; branch, PR, WIP commit; `git show --stat` of what changed since; the intent of the WIP edits is unknown.
4. Copy each untracked file you left out of the commit to `<main checkout>/scratch/reports/<ID>-left-behind/` (untracked) and list them in the handoff's State. Then `git worktree remove --force <old worktree>`. The branch stays. If the copy or the remove fails, tell the human and stop.
5. `drive brief` with the target provider's model, and replace its Previous run with: the old session id, why it stopped, the handoff path, the WIP commit, "run `git fetch` and `git switch <branch>`; do not create a branch". SPAWN_PLAYER with the target provider's policy, title `<ID> <name> (cont. <n>)`.
6. `drive set S <ID> --status running --session <new id> --expect-session <old id>`. Tell the human: context was lost and the WIP is unverified.

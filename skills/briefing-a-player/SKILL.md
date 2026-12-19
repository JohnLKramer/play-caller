---
name: briefing-a-player
description: Use when you, as the orchestrating agent, are about to start a coding agent on a roadmap item or relaunch one, and must write the self-contained brief it will receive.
---

# Briefing a Player

## Overview
The brief's quality decides the run. Fill every slot below; an empty slot is a defect, write "none" or "check". Spawn with SPAWN_PLAYER through the platform adapter (`platforms/` in the `play-caller` skill), never by hand-typing tool names from memory.

## The brief (fill all slots, in this order)
```
You are working one play of <project>. Load the `running-a-play` skill (rules for how to work, ask, and finish). Read <AGENTS.md / repo guides> first. This chat is interactive: the human can open it and reply.

Your play:       <ID and name>
Previous run:    <none, or for a relaunch: the earlier session id, why it stopped, what is already pushed or merged (branch, PR, last commit), and the handoff file path if one exists. Continue from there; do not redo it.>
Type:            <audit | build | brainstorm | craft | interactive>
Outcome:         <what exists when done>
Depends:         <hard and soft; if a hard one is not merged, stop and say so>
Touches:         <files>. Small additive edits elsewhere are fine if recorded.
Hot spots:       <shared files, who owns what, who else is in flight>
Settled:         <decisions that apply; do not reopen>
Open for you:    <tuning you may pick and list; rules and money are asks>
Facts at HEAD:   <2-3 quoted lines per fact the play relies on, with the date checked. Unsure? write "check".>
Verification:    <shared tools by path ("extend, don't copy"), shapes/targets, how many runs>
Cycle:           <which of brainstorm/spec/plan this type skips>
Branch/PR:       <branch name pattern, where the PR goes, report path, and the absolute path for the process assessment (untracked, in the main checkout)>
Environment:     <shell quirks the player will hit (sed flavor, missing `timeout`), and the absolute path of the working copy>
Model:           <set explicitly on spawn: session model, any subagent delegation, and the trigger (see the play-caller skill's reference/models-and-modes.md)>
Land it:         Follow running-a-play. Nothing merges until the human says "land it" for this PR.
```

## Rules for writing it
- **Resolve every "check" before you spawn:** open the code, repo guides and branch conventions yourself; reading is cheap and a player starting with a pile of "check" slots wastes its first turns. Leave "check" only for what you truly cannot see (a model not yet chosen counts: choose it).
- **Facts at HEAD** are quoted from the code, not copied from a decision log; if two log rows disagree, say which supersedes and verify in code.
- **Cycle line is mandatory:** a build writes tests and skips brainstorm, spec and plan; an audit is read-only, writes a report and skips brainstorm, spec and plan; a look brainstorm builds candidates behind a query flag, the human picks, then it builds; a craft play skips spec and plan, makes a cheap first pass, then shows thumbnails of three directions for one reaction before polishing (see the `play-caller` skill's `reference/models-and-modes.md`). Without this line players follow the repo's default cycle and ignore the brief.
- **Verify every named tool or path exists** (`ls` it) at write time. If it does not, the brief says "write one at <path>" instead of naming it as present.
- **Every control, limit or rule in the brief cites the decision that asks for it**, and two lines that could conflict say which wins. A line with no source is dropped or marked unsure.
- **Name what a test author needs:** the sign convention, the exact lines or ids to edit, the hook point where two plays touch one file and who owns it, and what a size word ("very large") means in numbers.
- **Definition of done includes stale wording:** when the play replaces a placeholder or changes a rule, say to grep docs and header comments for the old wording. A one-line stale hit outside Touches is fixed and recorded, not just listed, when it describes what this play changed.
- **Tuning vs asks:** sizes, breakpoints and copy are tuning. Anything touching money, rules, settled decisions, or that removes or hides a settled thing (a chip, a button) is an ask.
- **Pre-brief brainstorm plays:** read the repo, pull the open questions, draft 2 or 3 approaches with a recommendation, so the human reacts to a draft.
- Name screen shapes (phone portrait, tablet landscape), not pixel widths.
- Spawn with an isolated chat, its own working copy, an explicit model, and a short title `<ID> <name>`.

## Relaunching on another provider
For a paused play whose provider is out. In-progress work matters more than a clean tree; some context will be lost, and the brief says so.
1. CHECK_PLAYER: the old session has stopped.
2. In the play's worktree, read `git status`. If dirty, stage the files by name (anything that looks like a secret or junk stays out), commit `wip: <ID> unreviewed edits from paused player`, and push to the play's branch. Never force-push; if the push or a hook fails, tell the human and stop.
3. If the newest handoff predates those edits or none exists, write the next `<ID>-handoff-<n>.md` (`substituting-a-player` for `n`) with State: the worktree is retired and the successor works where its chat starts; branch, PR, WIP commit; `git show --stat` of what changed since; the intent of the WIP edits is unknown.
4. Copy each untracked file you left out of the commit to `<main checkout>/scratch/reports/<ID>-left-behind/` (untracked) and list them in the handoff's State. Then `git worktree remove --force <old worktree>`. The branch stays. If the copy or the remove fails, tell the human and stop.
5. SPAWN_PLAYER on the other provider (model at the dead player's tier), title `<ID> <name> (cont. <n>)`. Previous run: the old session id, why it stopped, the handoff path, the WIP commit, "run `git fetch` and `git switch <branch>`; do not create a branch". Model: provider and model.
6. Status row: Session becomes the new id, `paused` becomes `running`. Tell the human: context was lost and the WIP is unverified.

## After spawning
Write the session id into the status table immediately, before any other step. If the spawn fails or returns no id, stop, tell the human, and do not mark the play started.

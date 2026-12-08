---
name: briefing-a-player
description: Use when you, as the orchestrating agent, are about to start a coding agent on a roadmap item or relaunch one, and must write the self-contained brief it will receive.
---

# Briefing a Player

## Overview
The brief's quality decided every run in the first drive. Fill every slot below; an empty slot is a defect, write "none" or "check". Spawn with SPAWN_PLAYER through the platform adapter (`platforms/` in the `play-caller` skill), never by hand-typing tool names from memory.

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
Branch/PR:       <branch name pattern, where the PR goes, report path>
Model:           <set explicitly on spawn: session model, any subagent delegation, and the trigger (see the play-caller skill's reference/models-and-modes.md)>
Land it:         Follow running-a-play. Nothing merges until the human says "land it" for this PR.
```

## Rules for writing it
- **Resolve every "check" before you spawn:** open the code, repo guides and branch conventions yourself; reading is cheap and a player starting with a pile of "check" slots wastes its first turns. Leave "check" only for what you truly cannot see (a model not yet chosen counts: choose it).
- **Facts at HEAD** are quoted from the code, not copied from a decision log; if two log rows disagree, say which supersedes and verify in code.
- **Cycle line is mandatory:** a build writes tests and skips brainstorm, spec and plan; an audit is read-only, writes a report and skips brainstorm, spec and plan; a look brainstorm builds candidates behind a query flag, the human picks, then it builds; a craft play skips spec and plan, makes a cheap first pass, then shows thumbnails of three directions for one reaction before polishing (see the `play-caller` skill's `reference/models-and-modes.md`). Without this line players follow the repo's default cycle and ignore the brief.
- **Tuning vs asks:** sizes, breakpoints and copy are tuning. Anything touching money, rules, settled decisions, or that removes or hides a settled thing (a chip, a button) is an ask.
- **Pre-brief brainstorm plays:** read the repo, pull the open questions, draft 2 or 3 approaches with a recommendation, so the human reacts to a draft.
- Name screen shapes (phone portrait, tablet landscape), not pixel widths.
- Spawn with an isolated chat, its own working copy, an explicit model, and a short title `<ID> <name>`.

## After spawning
Write the session id into the status table immediately, before any other step. If the spawn fails or returns no id, stop, tell the human, and do not mark the play started.

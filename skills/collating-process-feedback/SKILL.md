---
name: collating-process-feedback
description: Use when landed plays have left process assessment notes (`<ID>-process.md`) that have not been gathered yet, when the human asks to collate, roll up or review feedback from the plays, or after a drive or a batch of merges.
---

# Collating Process Feedback

## Overview
The head coach spawns a chat for this job. Each landed play leaves a process note. This skill moves their content into one untracked collation, marks the plays so nothing is collected twice, and deletes the notes. The collation is the input for improving the framework: evaluate it, keep what applies to any project, leave project-specific items in it.

## Steps (in this order; a failed step stops the run)
1. **Find open plays:** rows in the status file whose Status starts with `done` and does not contain `feedback collected`. Running, paused and parked plays are left alone, even if a draft note exists.
2. **Locate each note:** `<main checkout>/scratch/reports/<ID>-process.md` first, then `git ls-files '*<ID>-process.md'` (a tracked one lives in the repo). A done play with no note stays unmarked and goes in your final report as "no note". Never invent one.
3. **Write the collation** at `scratch/process-feedback.md` (untracked; confirm `git check-ignore` says so). If one exists, add to it and keep its earlier sections. Shape:
   - Header: sources (note files, dates), plays with no note.
   - `## Top asks`: table of items raised by three or more plays, with the plays and a **Count**.
   - Then sections: briefs and decisions, verification practice, tooling and environment, process and structure, what worked, open questions the plays left.
   - Items are the plays' own words, merged where several said the same, each followed by the play IDs in brackets so they can be cut later.
4. **Check before touching anything else:** every note read has at least one item in the collation, every play ID in it has a note you read.
5. **Mark** each collected play: change the status cell to `done (feedback collected)`. The value stays first so machine reads still see `done`; change nothing else in the row.
6. **Delete the notes you collected.**
   - Untracked: `rm` them.
   - Tracked: remove them on a new branch off main in a dedicated PR containing only those deletions, never inside another PR. Open it; the human merges it.
   Delete a note only after steps 3 to 5 succeeded for its play.
7. **Report:** plays collected, plays skipped and why, the PR if any, and the collation path.

## Common mistakes
- Marking a play whose note you could not read.
- Collecting a `running` play's draft note: it gets rewritten at landing.
- Overwriting an earlier collation instead of adding to it.
- Putting a tracked-note deletion in the current feature branch.

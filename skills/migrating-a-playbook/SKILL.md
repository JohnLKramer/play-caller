---
name: migrating-a-playbook
description: Use when a playbook or status file was written before the current Play Caller format, when plays lack Weight or one-field-per-line cards, when the status table is missing or has other columns, or when the human asks to update, convert or migrate an existing playbook or roadmap.
---

# Migrating a Playbook

## Overview
The head coach spawns a chat for this job. Bring an existing playbook and its status file into the current format (`writing-a-playbook`) without changing what the plays mean. The result is a new pair of files; the originals stay untouched until the human accepts it. Facts come from the old files, sessions and PRs; anything you cannot establish is marked, never guessed.

## Steps
1. **Read both old files and the format.** Read `writing-a-playbook` for the target. Note where the old files differ.
2. **Write the output beside the originals** as `migrated/<same names>` (create `migrated/`). Do not edit the originals.
3. **Playbook, intent only:**
   - Title line says the migration date and "migrated to the current Play Caller format".
   - Every play card is one field per line: Type, Mode (craft only), Outcome, Needs you, Depends, Touches, Weight, Model (only if already chosen). Fields written inline on one line are split, not reworded.
   - A play with no Weight gets `standard`, and the human is asked once, in one prompt, to confirm the weights. A play with no Outcome or Depends is rebuilt from the status file and the old state lines, and carries `TODO(human): rebuilt from <source>; confirm the wording.`
   - **Move state out:** "landed", "status 2026-...", PR numbers and "not started" lines belong in the status file. Keep a result or a settled decision as intent only when it constrains later plays.
   - Playbook-level rules: record the cost preference (ask if absent, with a recommended default) in the form `writing-a-playbook` gives. Name each hot-spot file's owner. Write any standing order the human gave as its own heading with date, scope and conditions; a standing order found only in chat or a brief is listed for the human, not written in.
   - Keep every rule, decision and open question the old file holds. Cut nothing; move the stale parts only.
4. **Status file:** one table per drive with the strict header row, each cell starting with its value, mark the rows as of a date.
   - Rebuild rows from sessions and PRs (CHECK_PLAYER, `gh pr list --state all --limit 100 --json number,title,state,headRefName`), not from the old file's claims. `done` needs a merged PR (an audit: the human read its report). Where the old file and the evidence disagree, use the evidence and list the row in the report.
   - Keep the old file's session ids and PR numbers when they check out; a row you could not check says `check` in its note.
   - An existing graph is kept; update a node with its row.
5. **Report to the human:** plays whose Weight, Outcome or status you set or rebuilt, the `TODO(human)` list, rows where evidence beat the old file, standing orders found only elsewhere. Then wait; do not replace the originals yourself. When they accept, move the migrated files over the originals in one commit that contains nothing else.

## Common mistakes
- Reworking the intent of a play while splitting its fields.
- Trusting the old status column instead of sessions and PRs.
- Writing a standing order the human only said in chat.
- Overwriting the originals before the human has read the report.

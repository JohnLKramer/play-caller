---
name: substituting-a-qb
description: Use when you are the QB and your provider is running out of tokens, or you are a fresh chat asked to take over a drive from a QB that stopped.
---

# Substituting a QB

A drive's state is the playbook, the status file, and the players' sessions and PRs. A new QB rebuilds from those; a handoff carries only what lives in the old QB's chat. The QB line in the status file is the lock: one QB writes.

## Outgoing QB (you can still write)
1. Put every standing order and decision the human gave only in chat into the playbook, quoted. One not in the playbook does not bind the next QB.
2. Write `<main checkout>/scratch/reports/QB-handoff-<n>.md` (untracked, `n` = existing QB handoffs + 1): **Pending:** huddles waiting on the human; **Loop:** whether a dispatch loop runs, and its `Loop started` time; **Players:** each running play, session id and provider.
3. SPAWN_SUCCESSOR on the named provider (none named: ASK_HUMAN, then stop). Use Sol medium for a Codex QB. Prompt: "QB for <playbook>, status file <path>. Read QB-handoff-<n>.md, then follow `substituting-a-qb`, Incoming."
4. Make no more status writes and no more WAKE_LATER. Final chat message: the new chat's SESSION_LINK and id. SET_MY_PHASE `complete`.

## Incoming QB (the old one may be gone, with no handoff)
1. **First write:** the QB line, `QB: <MY_SESSION_ID> ("<chat title>")`. Before every later status write or snap, re-read it; if it does not name you, stop writing and tell the human.
2. **Rebuild from evidence, not the file:** CHECK_PLAYER on every `running` and `paused` row, and `gh pr list --state all --limit 100`. Where they disagree with a row, the evidence wins; list each corrected row. Read the QB handoff if there is one.
3. **Players:** MESSAGE_PLAYER each running player (status report): the new QB id. Players spawned with `reporting: "final"` still notify the old QB, so poll CHECK_PLAYER whenever you read the field.
4. **Dispatch loop:** the old timer died with the old chat. Resume it only if the human says so and its timeout, counted from `Loop started`, has not passed.
5. Start new plays below 75% usage (`watching-usage`). Follow the `play-caller` skill's `reference/models-and-modes.md` for model choice.
6. **One batched huddle** in chat: usage per provider, the loop, any paused play (`briefing-a-player`, Relaunching on another provider). Then stop for answers.

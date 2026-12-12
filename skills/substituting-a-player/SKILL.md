---
name: substituting-a-player
description: Use when you are a player and the human asks you to hand off to a fresh agent or write a handoff and continue, or when your context is large at a checkpoint with more of the play left.
---

# Substituting a Player

A fresh player takes over your play: same branch, PR and working copy. You spawn it; the QB is told, not asked. Not when usage is at the stop-spawning threshold (`watching-usage`): write the handoff, tell the human, stop.

## Steps, in order
1. **Known state:** finish or back out the edit in hand; commit and push to the play's branch.
2. **Handoff** at `<main checkout>/scratch/reports/<ID>-handoff.md` (untracked), with these sections:
   - **State:** branch, PR, commit, what is left, in order.
   - **The human's words:** every preference and decision from this chat, one line each, quoted. Changing one is an ask.
   - **Dead ends:** what failed and why.
   - **Tools:** commands that build or check the work; untracked files.
   - **Open:** questions waiting on the human; the successor asks them first.
   - **For the process note:** your timeline, what worked, what didn't, model.
3. **Spawn** with SPAWN_SUCCESSOR, your model and effort, title `<ID> <name> (cont.)`. Prompt: your brief unchanged except Previous run: your session id, the commit, the handoff path, "read it first, then post one line in chat saying what you start with".
4. **Status row:** Session cell becomes the new id; nothing else changes.
5. **Tell the QB** (MESSAGE_PLAYER as a status report, to the status file's QB line): play, old and new ids.
6. **Stop editing:** you share the working copy.
7. **Final chat message:** the new chat's SESSION_LINK and id, the handoff path, "talk to it from here; say land it there".
8. SET_MY_PHASE to `complete`: this chat is done, not the play.

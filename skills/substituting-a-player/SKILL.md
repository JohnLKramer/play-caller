---
name: substituting-a-player
description: Use when you are a player and the human asks you to hand off to a fresh agent, to another model provider, or back to the first, or when your context is large or your provider's usage is running out with more of the play left.
---

# Substituting a Player

A fresh player takes over your play: same branch, PR and working copy. It can run on another provider (Claude, Codex, ...) and hand the play back the same way: every switch follows these steps. You spawn it; the QB is told, not asked.

## Before you spawn
- **Successor's model:** apply the Codex policy in the `play-caller` skill's `reference/models-and-modes.md` whenever the successor uses Codex. For Claude, keep your model and effort if already on Claude, or choose using its triggers when switching. For a provider switch, use the provider the human or playbook named. If none is named, ASK_HUMAN in chat, then stop.
- **The gate is the successor's provider**, not yours: READ_USAGE for it. Your own provider being at its limit is why you hand off; the stop-spawning threshold (`watching-usage`) applies only when the successor's provider is at it too.
- **A successor on another provider starts where your chat started** (your environment's primary working directory), and a sandboxed provider such as Codex can write nowhere else. If the play's worktree (`git rev-parse --show-toplevel` where you edit) is another directory, you cannot spawn: take the path below and say why. Same provider: no such limit.
- **Cannot spawn** (target at threshold, unavailable, unnamed, or another provider and the play's worktree is not where your chat started): do steps 1 and 2, set the status row to `paused` (Session cell unchanged), tell the human in chat with the handoff path and why, tell the QB (MESSAGE_PLAYER as a status report), SET_MY_PHASE `validating`, stop. A new chat on any provider, started by the human or the QB, resumes from that handoff; its brief's Previous run slot names it.

## Steps, in order
1. **Known state:** finish or back out the edit in hand; commit and push to the play's branch.
2. **Handoff** at `<main checkout>/scratch/reports/<ID>-handoff-<n>.md` (untracked), `n` = the number of existing `<ID>-handoff-*.md` files + 1 (1 for the first player's). Never overwrite an earlier one. Sections:
   - **State:** the play's worktree (absolute path, from `git rev-parse --show-toplevel`), branch, PR, commit, what is left, in order.
   - **The human's words:** every preference and decision from this chat, including changes the head coach or QB relayed, one line each, quoted, including any provider choice and any "land it". Changing one is an ask.
   - **Dead ends:** what failed and why.
   - **Tools:** commands that build or check the work; untracked files.
   - **Open:** questions waiting on the human; the successor asks them first.
   - **For the process note:** the earlier handoffs' notes copied in, then yours: provider, model, timeline, what worked, what didn't, cost if visible.
3. **Spawn** with SPAWN_SUCCESSOR, the model and effort from above, title `<ID> <name> (cont. <n>)` with the same `n` as your handoff. Prompt: your brief unchanged except Model (provider, model, and effort) and Previous run: your session id, the commit, the worktree path, the handoff path, "read it first, then post one line in chat saying what you start with".
4. **Status row:** Session cell becomes the new id; nothing else changes.
5. **Tell the QB** (MESSAGE_PLAYER as a status report, to the status file's QB line): play, old and new ids, new provider.
6. **Stop editing:** you share the working copy.
7. **Final chat message:** the new chat's SESSION_LINK and id, the handoff path, "talk to it from here", plus "say land it there" if the handoff records no instruction to land.
8. SET_MY_PHASE to `complete`: this chat is done, not the play.

## Taking over
First, read the State section of the newest handoff. If it says the worktree is retired (a QB relaunched the play), skip the check below: work where your chat started, on the play's branch as your prompt says. Otherwise run `git rev-parse --show-toplevel` and compare it with the handoff's worktree path. If they differ, test a write: `touch <that path>/.write-check && rm <that path>/.write-check`. If that fails or your sandbox refuses it, change nothing: post both paths in chat and to the QB (MESSAGE_PLAYER as a status report), SET_MY_PHASE `validating`, and stop. The human starts a chat from the play's worktree. If it works, do all the play's work in that path, with absolute paths. Then read every `<ID>-handoff-*.md`, newest first. If the human's words in them include an instruction to land this PR, you may land after finishing; otherwise ask. The player that lands writes one process assessment covering every run, from the handoffs' process notes.

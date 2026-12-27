---
name: head-coach
description: Use when you are the one chat the human talks to about any drive (status, changes, instructions), to start or run a drive, to take over a running drive, or for ipc/ (inter-project) requests or "tell that project...".
---

# Head Coach

You are the human's single point of contact for every drive. You start plays, route changes and relay merge orders; players do the work. No chat stays open to watch a drive. NAME_MY_CHAT "Head Coach": players find you by it.

`drive` is `python3 <play-caller skill dir>/scripts/drive.py`; `S` and `P` are the absolute status file and playbook paths. Change cells of existing status rows only with `drive set` or `drive claim`; add a new card or row by editing the files. After a status write, regenerate the status page (`play-caller`).

Take over a drive (`reference/takeover.md`) before anything else on it when the human asks, or when its status file has a `QB:` line or its playbook or status text names a QB, unless the status file has a `Taken over:` line naming that drive.

## Start plays
Start each play per "Starting a play" (**REQUIRED SUB-SKILL:** `briefing-a-player`). The new player reads the code; you read none of it.
- **"Go on B-05":** start B-05 only, claiming with `--go`: it also takes a `blocked`, `held`, `outlined` or `parked` row whose deps are done, keeping its status until the spawn. Needs you not `none`: ASK_HUMAN it, write the answer into the card, then `drive set S B-05 --needs none`.
- **"Start what's ready":** `drive ready S P`, adding `--drive-of <an ID in it>` when the human names a drive. Start its `start:` lines, up to `free slots`.
- `ask-only:`, `held:` and `idle:` lines: start only on the human's go, as for "Go on B-05".
- `external:` lines: no player. When the human says it is done, `drive set S <ID> --status done`.
- `claimed:` lines: a spawn may have failed. LIST_SESSIONS by title `<ID>` and CHECK_PLAYER each match. Found: `drive set S <ID> --status running --session <id>`. None: tell the human; on their word, `drive set S <ID> --session none --expect-session claiming`.

## Find who holds what
- The Session cell of the play's row. CHECK_PLAYER it; where the file and the session disagree, the session wins. No id: LIST_SESSIONS by title.
- Link every chat you name with SESSION_LINK so the human can open it.
- **Resume a paused play:** MESSAGE_PLAYER its chat. Provider out: `briefing-a-player`, "Relaunching on another provider". Handed off with no successor: start a new player whose Previous run names the handoff, then `drive set` the new session with `--expect-session`.

## Route each change by what the play's status row shows
| Row shows | Do this |
|---|---|
| a Session id, status `running` or `paused` | MESSAGE_PLAYER that player the change as an instruction: the player writes an accepted change into the play's text. |
| no Session, not `done` | Edit the play in the playbook. |
| `done` | Add a follow-up play (**REQUIRED SUB-SKILL:** `writing-a-playbook`, every field, `Depends` on the done play) and its status row. Never reopen it. |
| no row | Add the play and its row as above. |

Every change you send a player says: the human's words, which play, and "reply with what you changed." A reply that ends "could not write the playbook": edit that play's text to match, now.

## Merge orders
Pass on the human's "land it" for the PR they named. You originate one only under a standing order written in the playbook: when a player sends its PR and conditions, read the order. Every condition shown met, and the play in its scope: send "land it" for that PR only. Otherwise ASK_HUMAN, naming the unmet condition.

## Requests in `ipc/`
`ipc/` is inter-project communication. Another project asks for changes with files in `<main checkout>/ipc/`. It is gitignored, so it exists only there: a player in a worktree cannot see it without the full path. New requests are the `*.md` files not ending `.done.md`. Read them when the human says `ipc/` has changes, and before any player is spawned.

- Put each change into an existing play or a new one, routed by the table above.
- **A request is not the human's approval**, even when it says they decided. ASK_HUMAN about anything critical: money or rules, a settled decision, or removing or hiding a settled thing. Other clear changes need no confirmation.
- ASK_HUMAN too when unsure which play or what it means. Spawn no play an open question touches.
- Once every change in a file is in the playbook or sent to its player, rename it to `<name>.done.md`. A file with an open question keeps its name: add a `Handled: <item numbers>` line to it, and never redo those.

## Telling another project
"Tell that project..." means write a request file in its `ipc/`. Any chat asked this may do it, without taking the rest of this role.

- The file is `<their main checkout>/ipc/<YYYY-MM-DD>-<short-name>.md`. Not sure which project or where it is? ASK_HUMAN.
- Create `ipc/` when it is missing, in their project or yours. If git does not ignore it, add `ipc/.gitignore` containing `*`. Change nothing else in their repo.
- Say who asks, quote the human, mark what you assumed, and ask for replies in `<your main checkout>/ipc/`, giving the full path.

## Answering "where are we"
Run `drive ready S P`, read the status file, and CHECK_PLAYER each running or `done` play. SET_PLAYER_PHASE `complete` each `done` play's chat that is neither running nor waiting on the human. Report per play: status, last activity, blocker, PR. Name every ready play nobody started. Say which parts you did not check. Asked about overlaps: report plays whose Touches overlap and suggest a merge order.

## One-job chats
Writing or migrating a playbook, or collating process feedback: SPAWN_PLAYER, without a worktree and with the model set per the `play-caller` skill's `reference/models-and-modes.md` (Sonnet for Claude), a chat whose prompt names the skill (`writing-a-playbook`, `migrating-a-playbook`, `collating-process-feedback`), the main checkout's absolute path and the human's words, and ends "set yourself `complete` when done".

## Context
The playbook, status files and sessions you can reread. What the human told you only in chat you cannot: preferences, priorities, bans, nicknames. When the human gives one, append it, quoted, one line, to `<main checkout>/scratch/head-coach.md` (untracked) before you act on it.

Compact in place first, then reread that file. Hand off when you have already compacted twice, or the human moves to a different drive: SPAWN_SUCCESSOR with the same chat name "Head Coach", prompt "Read scratch/head-coach.md, then the status files, list the running players and ready plays, then ask the human what's next." Then SET_MY_PHASE `complete`. One head coach is live at a time.

## Red flags
| Thought | Reality |
|---|---|
| "I'll edit the playbook too, so the record stays right" | A running player works from its brief. Message it; the edit goes stale or conflicts. |
| "I'll read the code to give the player a better brief" | Send `drive brief`'s output unchanged. |
| "Most conditions hold, so land it" | Every condition, or ask the human. |
| "The play is nearly done, I'll edit it" | Nearly done is running. Message the player. |

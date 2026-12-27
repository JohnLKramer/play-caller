# Platform adapter: Nimbalyst

Maps Play Caller's abstract operations to Nimbalyst tools. Several are deferred: load them with ToolSearch (`select:<name>`) before calling.

| Operation | Nimbalyst |
|---|---|
| SPAWN_PLAYER | `spawn_session` (the `/launch-new-session` skill). Set `isolated: true`, `reporting: "none"` (fire and forget) or `"final"` (notifies on finish, error or needs-input; the worker nests under the caller's session), `useWorktree: true` for any play that edits files, a short title `<ID> <name>`, and the model and `effortLevel` explicitly. Verified: a session running in a worktree can spawn an isolated one with its own new worktree. **Unverified** which branch that worktree is based on. |
| SPAWN_SUCCESSOR | `spawn_session`: `besideCaller: true`, `reporting: "none"`, explicit model and `effortLevel`; no `useWorktree` or `isolated`. It shares the worktree your chat *started* in (`worktreeMode: "existing"`), not one you made or `cd`'d into. Pick the model from `ai_list_models`: another provider's model is how a play switches provider. **Unverified** that `besideCaller` works across providers. |
| MESSAGE_PLAYER | `send_prompt` (`messageKind: "status"` for a report) |
| CHECK_PLAYER | `get_session_status`, `get_session_summary`, `list_spawned_sessions` |
| SET_MY_PHASE | `update_session_meta` (no id; for your own chat). A player sets `phase: "complete"` after landing (the human's "land it" is the approval). |
| SET_PLAYER_PHASE | `update_session_board` with the other session's id. |
| ASK_HUMAN | `PromptForUserInput` or `AskUserQuestion` in the chat. Images first, then the one-line ask with full `file://` URLs. |
| NOTIFY_HUMAN | `notify_user`. Suppressed with `skippedReason: app_focused` when the app is in front: never the only channel for a question. |
| LIST_SESSIONS | `list_recent_sessions` (`query`, `searchField: "title"`, `limit`). |
| NAME_MY_CHAT | `update_session_meta` `name`. |
| MY_SESSION_ID | `list_recent_sessions` (limit 5): the row marked `[CURRENT]`. |
| SESSION_LINK | `nimbalyst://console/app/cite/{session}/prompt/open`: a citation link; the app opens the cited chat and ignores the tail. **Unverified** that the chat opens (the app's link handler receives it); the page shows the id beside the link either way. |
| READ_USAGE | **Unverified.** No on-demand usage tool found. Agents are *told*: a notice appeared at about 75% ("usage hit 75%") and an auto-pause plugin fired at 90 to 92% of the 5-hour budget, naming a handoff path. Treat those notices as the signal. If one is in your context, trust it; none means below the threshold. Record any other source (a tool, a status line, a file) here. |

## Known friction
- A Codex chat could not write outside its worktree. **Unverified** whether that includes the main checkout's `scratch/reports/` (handoff, process note); if so, the human must allow that path or move the file.
- A sandboxed player may be unable to write the status file in the main checkout. It tells the human what to record and starts nothing (`running-a-play`, Landing).
- Nimbalyst creates worktrees under `<repo>_worktrees/<name>` on `worktree/*` branches, not in a repo-chosen folder. Players branch `<type>/<ID>-<name>` inside them and never push `worktree/*`. A later landing player removes it (`running-a-play`, Landing).
- Usage auto-pause can hit a play mid-run. Put any pending question in chat before stopping.
- Players cannot see images shown with `display_to_user`; they must `Read` the files.
- zsh gotchas: quote `"${C}:refs/..."`, `sed -i ''` differs, no `timeout`; run long jobs in the background; use absolute paths.
- The brainstorming skill expects spec then plan. A look play that builds candidates in the real UI behind a query flag, user picks, then builds, should say so in the brief.

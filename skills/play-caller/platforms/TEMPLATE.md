# Platform adapter: <name>

Fill one row per operation. If the platform cannot do one, write what to do instead.

| Operation | <platform> equivalent |
|---|---|
| SPAWN_PLAYER (own chat, own working copy, explicit model, human can open it) | |
| SPAWN_SUCCESSOR (continues the caller's play, same working copy) | |
| MESSAGE_PLAYER | |
| CHECK_PLAYER (status, summary, list of spawned) | |
| SET_MY_PHASE (own chat's board state) | |
| ASK_HUMAN (in-chat, structured, with defaults) | |
| NOTIFY_HUMAN (and when it is suppressed) | |
| WAKE_LATER (timer, 1 to 60 minutes) | |
| LIST_SESSIONS (find chats by title) | |
| NAME_MY_CHAT (set the caller's own chat title) | |
| MY_SESSION_ID (the QB's own session id) | |
| SESSION_LINK (URL template with `{session}` that opens a chat; none: leave blank, the page shows ids) | |
| READ_USAGE | |

## Known friction

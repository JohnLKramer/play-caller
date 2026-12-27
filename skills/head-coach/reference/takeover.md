# Taking over a drive in progress

Once per drive started before the QB role was removed, and whenever the human asks. Its players, and any QB, loaded older instructions, so each has to be told. `drive`, `S` and `P` are as in the `head-coach` skill. Players keep running; nothing is restarted. Start nothing from this drive until the QB is stopped and step 4 is written.

1. **Find the QB.** The chat on the status file's `QB:` line. No such line: LIST_SESSIONS by title ("QB", "Quarterback", the drive's name, and any name the playbook or status text gives it), and CHECK_PLAYER each match: a QB's summary shows it polling, spawning plays or sending merge orders. Several or none found: ASK_HUMAN which chat it is, or whether none is live.
2. **Stop the QB.** MESSAGE_PLAYER it:
   > The head coach is taking over this drive. Stop writing files, spawning players, sending merge orders and any dispatch timer. Reply with standing orders or decisions that exist only in your chat, and any spawn half done. Then set yourself `complete`.

   Wait for the reply, and record it in the playbook, quoted. If it cannot answer, go on from the evidence (CHECK_PLAYER, files, PRs). The QB is stopped when it replies so, CHECK_PLAYER shows its chat ended or gone, or the human confirms it. No QB live: go on.
3. **Check the files.** Edit them directly to fix the format breaks the status page script lists (`play-caller`), and the cards `drive brief` cannot read (it only prints; try each play not `done`). Change no play's meaning. Delete any `QB:` line. Then rebuild statuses from the sessions and `gh pr list --state all --limit 100`, writing them with `drive set`.
4. **Rewrite the rules that name the QB.** New briefs quote the playbook verbatim, so a rule such as "the QB adds the play", "the QB sends land it when..." or "the QB polls and spawns each play once merged" would reach new players unchanged. List every such line above the first card, in section intros and in cards not `done`. ASK_HUMAN once, all lines together, how each reads now, with a recommended reading:
   - Adding plays, asking the human, consolidating PRs: the head coach.
   - Sending "land it": the head coach, under that standing order and its conditions.
   - Spawning plays once merged: the human's call. "Keep going" means each landing player starts the `start:` plays it unblocks; otherwise each landing player asks.

   Write each answer into the playbook in place of its old line.
5. **Tell each running player** with MESSAGE_PLAYER, paths absolute:
   > There is no QB any more. Reload the `running-a-play` skill now. Playbook: `<path>`. Status file: `<path>`. The head coach is session `<MY_SESSION_ID>`, titled "Head Coach". The playbook rules that named the QB now read: `<the step 4 answers>`. After landing, start the next play only as those rules and `running-a-play` say. Under a standing order, send your PR to the head coach. If you cannot write the status file, tell the human what to record and to start the next play from the head coach, and start nothing. Reply that you have reloaded it, and where you are.
6. A **paused** player gets the same message when it is resumed.
7. **Record it:** below the status file's title, add `Taken over: <YYYY-MM-DD>, <drive name>`. The head coach skips takeover for a drive so recorded.
8. **Report** to the human: each player's reply, each player that did not answer, the rewritten rules, and every other drive still on older instructions, saying "Ask me to take over each of these before you say "land it" to a player in it."

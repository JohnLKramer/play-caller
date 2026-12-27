# Play Caller

A software-development orchestration framework: each **Play** in a **Playbook** is built by its own **Player** (a coding agent running the [superpowers](https://github.com/obra/superpowers) framework). The human talks to the players and to one **Head coach** chat; a script keeps the status file, and no chat stays open just to watch a drive.

Needs a platform that can start separate agent chats. Launching on Nimbalyst; other platforms are one adapter file each (`skills/play-caller/platforms/`).

## Install
```bash
./install.sh claude            # one harness
./install.sh claude codex pi   # several
./install.sh all               # every harness below
```
Symlinks each folder under `skills/` into the harness's user-level skills directory. Whole folders are linked so `play-caller` keeps its `platforms/` and `reference/`.

| Harness | Directory | Confidence |
|---|---|---|
| `claude` (also Nimbalyst, which runs Claude Code) | `~/.claude/skills` | tested |
| `codex`, `agents` | `~/.agents/skills` (the cross-tool directory Gemini CLI, Pi, OpenCode and Kimi also read) | from docs; Codex's own docs disagree with `~/.codex/skills` |
| `gemini` | `~/.gemini/skills` | from docs |
| `antigravity` | `~/.gemini/config/skills` (older builds: `~/.gemini/antigravity/skills`) | from docs |
| `cursor` | `~/.cursor/skills` | community catalog only |
| `devin` | `~/.config/devin/skills` | from docs |
| `opencode` | `~/.config/opencode/skills` | from docs |
| `pi` | `~/.pi/agent/skills` | from docs |
| `qwen` | `~/.qwen/skills` | from docs |
| `kimi` | `$KIMI_CODE_HOME/skills`, default `~/.kimi-code/skills` (older kimi-cli: `~/.kimi/skills`) | from docs |
| `muse` | not supported: no documented directory; use `muse skills` or `muse plugins` | none |

Only Claude is exercised against a real install. The rest are tested against a throwaway `HOME`, so a wrong path in the table is a one-line fix in `install.sh`.

Re-running is safe. A skill that already resolves to this repo is reported as `already linked`, however it got there: this script's link, another link to the same place, or a skills directory that is itself a link (to `skills/` here, or to a shared directory several tools use). Two harnesses that share a directory are linked once. It also removes a link into this repo's `skills/` whose skill no longer exists (after a rename or deletion); a link to anything else, live or dangling, is left alone. If a name is taken by something else, that skill is skipped with a message, the rest still link, and the script exits 1.

Per-project instead of global: link into the project's `.claude/skills/` (here `.claude` is a symlink to `.agents`).

## Motivation
One human can't hold eight parallel coding chats in their head, and a single long chat can't do eight items without losing context. The first drive (8 plays, 7 PRs, up to 4 chats at once, about 36 hours) showed what a lightweight structure buys:

- **Briefs decide the run.** Precise briefs ran with one question or none; stale facts and missing briefs caused the pain.
- **The human's attention is the bottleneck.** The human was asked five times in total, and every ask was a look or rule decision. A **judgment dial** (severity x confidence) lets players fix, list or ask on their own.
- **Bookkeeping is a script's job.** `drive.py` tracks dependencies, claims, the cap and briefs, so no model re-reads files to do it; a landing player starts what its merge unblocked, with the human's yes.
- **Merging stays human.** A player merges only after the human says "land it" for that PR.

Play Caller captures that process as skills so the next drive starts from the lessons, not from scratch.

## Structure
| Skill | Who | Purpose |
|---|---|---|
| `play-caller` | Anyone | How a drive works: roles, huddles, landing, script commands, glossary. Holds `scripts/`, `platforms/` adapters and `reference/models-and-modes.md` |
| `writing-a-playbook` | Head coach's one-job chat, players | Play format and the strict status table |
| `briefing-a-player` | Head coach, landing player | How to start a play, what fills each brief slot, relaunching on another provider |
| `running-a-play` | Player | Judgment dial, asking in chat, finishing, process assessment |
| `substituting-a-player` | Player | Hand a play to a fresh chat mid-play, on the same or another model provider, and back again: numbered handoffs, successor in the same worktree, status row updated |
| `head-coach` | Head coach chat | The one chat the human talks to: answers status, routes changes (message a running player, edit a not-started play, follow-up for a done one), starts plays, relays merge orders, takes over a running drive, trades requests with other projects through `ipc/` (inter-project communication), finds players, hands off when its context is long |
| `migrating-a-playbook` | Chat the head coach spawns | Convert an existing playbook and status file to the current format, keeping originals until accepted |
| `collating-process-feedback` | Chat the head coach spawns | Gather landed plays' process notes into one untracked document, mark the plays, delete the notes |
| `watching-usage` | Head coach, players | Usage thresholds (specified, partly unverified) |

Skills use **abstract operations** (SPAWN_PLAYER, MESSAGE_PLAYER, CHECK_PLAYER, SET_MY_PHASE, ASK_HUMAN, NOTIFY_HUMAN, READ_USAGE). `platforms/<name>.md` maps each to a platform's tools. To add a platform, copy `platforms/TEMPLATE.md`.

## The process
```mermaid
sequenceDiagram
    actor H as Human
    participant C as Head coach chat
    participant P as Player (own chat)
    participant S as drive.py and status file
    participant G as Git / PRs

    H->>C: Epic goal
    C->>C: one-job chat writes the playbook and status file
    H->>C: "Go on B-05" or "start what's ready"
    C->>S: ready, claim, brief
    C->>P: SPAWN_PLAYER (snap)
    C->>S: set session, regenerate status page
    P->>P: read the code, post facts, work (judgment dial)
    alt needs the human (money, rules, settled thing, taste)
        P->>H: Huddle: question in chat + notification
        H-->>P: decision
    end
    P->>G: open PR with evidence
    H->>P: "Land it" (per PR)
    P->>G: rebase, re-test, merge
    P->>S: set done, ready
    P->>P: write process assessment
    P->>H: "Merged. B-06 is ready. Start it?"
    H-->>P: yes
    P->>S: claim, brief
    P->>P: SPAWN_PLAYER for B-06, then complete
```

Under a standing order written in the playbook, a player sends its PR to the head coach, which sends "land it" when every condition holds. "Where are we", asked of the head coach, names ready plays nobody started.

## Glossary
| Term | Meaning |
|---|---|
| Play Caller | The product |
| Head coach | The one chat the human talks to about drives |
| Players | Coding agents, one per play |
| Playbook | Roadmap: epics, plays, dependencies |
| Plays | Work items |
| Drive | Epic execution |
| Huddle | Pause for the human |
| Audible | Plan adjustment |
| Snap | Player starts its play |
| Touchdown | Epic completed |
| Timeout | Execution pause |

**Merging stays the human's call.**

## Verification status
Baseline pressure tests (no skill) and re-runs (with skill) were done for brief shape and ask-versus-decide, one run each. Usage monitor, model guidance and craft mode are untested. READ_USAGE source on Nimbalyst is unverified. Evidence came from one drive of 8 plays (kit in `scratch/`).

## Tests
`bash tests/run.sh [base-ref]` runs the deterministic checks: `tests/lint.sh` (frontmatter, size caps, links, unbounded commands, volatile text, duplicated numbers, operations defined in the adapter), `tests/install-check.sh` (`install.sh` against temp `HOME`s) `tests/status-page-check.sh` (the status page script against fixtures), `tests/drive-check.sh` (`drive.py` against fixtures) and `tests/words.sh` (fails when the skill text an agent loads goes over its ceiling in `tests/word-budget.txt`: every description, and the files a player, a drive and the head coach load; with a base ref it also prints each unit's size there). CI runs it on pull requests. Behaviour tests that drive a model are not built; see the sketch in `scratch/`.

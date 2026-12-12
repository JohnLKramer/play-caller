# Play Caller

A software-development orchestration framework: a **Quarterback** agent runs a **Playbook** by sending **Players** (coding agents running the [superpowers](https://github.com/obra/superpowers) framework) on **Plays**, huddling with the human, who stays the head coach.

Needs a platform that can start separate agent chats. Launching on Nimbalyst; other platforms are one adapter file each (`skills/play-caller/platforms/`).

## Install
```bash
./install.sh claude
```
Symlinks each folder under `skills/` into `~/.claude/skills/` (works for Nimbalyst too, since it runs Claude Code). Whole folders are linked so `play-caller` keeps its `platforms/` and `reference/`. Re-running is safe: links that already point here are skipped. If a name is taken by something else, the script stops with an error and changes nothing further.

Claude is the only harness the script supports today. For others, link the folders by hand: Codex, Copilot CLI and Gemini CLI read `~/.agents/skills/`.

Per-project instead of global: link into the project's `.claude/skills/` (here `.claude` is a symlink to `.agents`).

## Motivation
One human can't hold eight parallel coding chats in their head, and a single long chat can't do eight items without losing context. The first drive (8 plays, 7 PRs, up to 4 chats at once, about 36 hours) showed what a lightweight structure buys:

- **Briefs decide the run.** Precise briefs ran with one question or none; stale facts and missing briefs caused the pain.
- **The human's attention is the bottleneck.** The human was asked five times in total, and every ask was a look or rule decision. A **judgment dial** (severity x confidence) lets players fix, list or ask on their own.
- **Orchestration is separate from execution.** The QB tracks dependencies, hot spots, merge order and usage; players only do their play and report.
- **Merging stays human.** A player merges only after the human says "land it" for that PR.

Play Caller captures that process as skills so the next drive starts from the lessons, not from scratch.

## Structure
| Skill | Who | Purpose |
|---|---|---|
| `play-caller` | QB | Entry: the drive, huddles, land-it, merge order, glossary. Holds `platforms/` adapters and `reference/models-and-modes.md` |
| `writing-a-playbook` | QB | Play format and the strict status table |
| `briefing-a-player` | QB | The brief template every player receives |
| `running-a-play` | Player | Judgment dial, asking in chat, finishing, process assessment |
| `substituting-a-player` | Player | Hand a play to a fresh chat mid-play: handoff, successor in the same worktree, status row and QB told |
| `migrating-a-playbook` | QB | Convert an existing playbook and status file to the current format, keeping originals until accepted |
| `collating-process-feedback` | QB | Gather landed plays' process notes into one untracked document, mark the plays, delete the notes |
| `running-a-dispatch-loop` | QB | Opt-in timer dispatch (untested) |
| `watching-usage` | QB | Usage thresholds (specified, partly unverified) |

Skills use **abstract operations** (SPAWN_PLAYER, MESSAGE_PLAYER, CHECK_PLAYER, SET_MY_PHASE, ASK_HUMAN, NOTIFY_HUMAN, WAKE_LATER, READ_USAGE). `platforms/<name>.md` maps each to a platform's tools. To add a platform, copy `platforms/TEMPLATE.md`.

## The process
```mermaid
sequenceDiagram
    actor H as Human (head coach)
    participant Q as Quarterback
    participant P as Player (own chat)
    participant G as Git / PRs

    H->>Q: Epic goal
    Q->>Q: writing-a-playbook (plays, deps, status table)
    loop each ready play (hard deps merged, no Needs-you, usage ok)
        Q->>Q: watching-usage
        Q->>P: briefing-a-player, SPAWN_PLAYER (snap)
        Q->>Q: record session id in status table, regenerate status page
        P->>P: running-a-play (judgment dial)
        alt needs the human (money, rules, settled thing, taste)
            P->>H: Huddle: question in chat + notification
            H-->>P: decision
        end
        P->>G: open PR + report with evidence
        P-->>Q: done (or a new play found)
    end
    Q->>H: Status, batched huddles, recommended merge order
    H->>P: "Land it" (per PR)
    P->>G: rebase, re-test, merge
    P->>P: write process assessment
    Q->>Q: audit play, then touchdown
    Q->>H: Final report
```

## Glossary
| Term | Meaning |
|---|---|
| Play Caller | The product |
| Quarterback | Orchestration agent |
| Players | Coding agents |
| Playbook | Roadmap: epics, plays, dependencies |
| Plays | Work items |
| Drive | Epic execution |
| Huddle | Pause for the human |
| Audible | Plan adjustment |
| Snap | Player starts its play |
| Touchdown | Epic completed |
| Timeout | Execution pause |

**The human is still the head coach.**

## Verification status
Baseline pressure tests (no skill) and re-runs (with skill) were done for brief shape and ask-versus-decide, one run each. Dispatch loop, usage monitor, model guidance and craft mode are untested. READ_USAGE source on Nimbalyst is unverified. Evidence came from one drive of 8 plays (kit in `scratch/`).

## Tests
`bash tests/run.sh [base-ref]` runs the deterministic checks: `tests/lint.sh` (frontmatter, size caps, links, unbounded commands, volatile text, duplicated numbers, operations defined in the adapter), `tests/install-check.sh` (`install.sh claude` against a temp `HOME`) `tests/status-page-check.sh` (the status page script against fixtures) and `tests/words.sh` (fails when the skill text an agent loads goes over its ceiling in `tests/word-budget.txt`: every description, the player's files and the QB's files; with a base ref it also prints each unit's size there). CI runs it on pull requests. Behaviour tests that drive a model are not built; see the sketch in `scratch/`.

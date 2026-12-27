#!/usr/bin/env python3
"""List, claim and update plays in a Play Caller status file.

  drive.py ready <status> <playbook> [--drive-of ID]
  drive.py claim <status> <playbook> <ID> [--go]
  drive.py set <status> <ID> [--status S] [--session SID] [--pr PR] [--needs TEXT] [--expect-session OLD]
  drive.py brief <status> <playbook> <ID> --model TEXT --main-checkout PATH

Every write holds a lock on the status file's directory, so several chats can call this at once.
Exit 0: done. Exit 1: refused, one "drive: ..." line on stderr, the status file unchanged.
"""
import argparse
import contextlib
import fcntl
import os
import re
import stat
import sys
import tempfile
from pathlib import Path

from statusfile import HEADING, STATUSES, cells, first_word, parse, status_of

DEFAULT_CAP = 4
TYPES = ("audit", "build", "brainstorm", "craft", "interactive", "external")
ASK_ONLY = ("brainstorm", "craft", "interactive")
IDLE = ("done", "parked", "held", "outlined")
# With --go (the human's go on this play) claim also takes these; the row keeps its status until the spawn.
ON_GO = ("ready", "blocked", "parked", "held", "outlined")
FIELD = re.compile(r"^(Type|Mode|Outcome|Needs you|Depends|Touches|Weight|Model):\s*(.*)$")
CAP = re.compile(r"^Cap:(.*)$")
PLAY_ID = re.compile(r"[A-Z]+-?\d+[a-z]?")
# The Cycle slot by Type, worded exactly as briefing-a-player's "Cycle by Type".
CYCLES = {
    "audit": "an audit is read-only, writes a report and skips brainstorm, spec and plan",
    "build": "a build writes tests and skips brainstorm, spec and plan",
    "brainstorm": "a look brainstorm builds candidates behind a query flag, the human picks, then it builds",
    "craft": "a craft play skips spec and plan, makes a cheap first pass, then shows thumbnails of three "
             "directions for one reaction before polishing",
    "interactive": "an interactive play works with the human live (`reference/models-and-modes.md` in the "
                   "`play-caller` skill)",
}


class Refused(Exception):
    pass


class Parser(argparse.ArgumentParser):
    def error(self, message):
        raise Refused(message)


def read(path):
    try:
        with open(str(path), encoding="utf-8", newline="") as f:
            return f.read()
    except (OSError, UnicodeError) as e:
        raise Refused(f"cannot read {path}: {e}")


def scan(playbook):
    """Read the playbook. Returns ({ID: (heading line index, fields)}, lines).

    A card is a ## or ### heading whose first word has a digit (a play ID) and that has field lines.
    """
    found = {}
    lines = read(playbook).lstrip("﻿").splitlines()
    item = start = field = None
    for n, line in enumerate(lines):
        h = HEADING.match(line)
        if h or line.startswith("# "):
            item = first_word(h.group(2)).rstrip(".,;:") if h else None
            start, field = n, None
            continue
        f = FIELD.match(line)
        if f and item and any(c.isdigit() for c in item):
            if item in found and found[item][0] != start:
                raise Refused(f"{playbook}: two cards for {item}")
            field = f.group(1)
            found.setdefault(item, (start, {}))[1][field] = f.group(2).strip()
        elif not line.strip():
            field = None
        elif field:
            found[item][1][field] = (found[item][1][field] + "\n" + line.strip()).strip()
    return found, lines


def preamble(found, lines):
    """The lines above the first card."""
    return lines[:min((start for start, _ in found.values()), default=len(lines))]


def cards(playbook):
    """{ID: {field: text}} for every card in the playbook."""
    return {i: fields for i, (_, fields) in scan(playbook)[0].items()}


def cap(playbook):
    """The 'Cap: N' line above the first card, else 4."""
    for line in preamble(*scan(playbook)):
        m = CAP.match(line)
        if m:
            value = first_word(m.group(1)).rstrip(".,;:")
            if not value.isdigit():
                raise Refused(f"{playbook}: Cap is not a number: {line.strip()}")
            return int(value)
    return DEFAULT_CAP


def play_type(plays, item, playbook):
    word = status_of(plays.get(item, {}).get("Type", ""))
    if word not in TYPES:
        raise Refused(f"{playbook}: {item} needs a card with a Type of {', '.join(TYPES)}; got '{word or 'none'}'")
    return word


def load(status):
    """Read the status file. Returns (drives, {ID: row}, the text read); refuses a duplicated item."""
    text = read(status)
    drives = parse(status, text)[1]
    rows = {}
    for d in drives:
        for r in d["rows"]:
            item = first_word(r["cells"]["Item"])
            if item in rows:
                raise Refused(f"item {item} is on lines {rows[item]['line']} and {r['line']}; fix the status file")
            if item:
                rows[item] = r
    return drives, rows, text


def find(rows, item, status):
    if item not in rows:
        raise Refused(f"no row for {item} in {status}")
    return rows[item]


def deps(rows, item):
    """IDs in the row's Hard deps cell, one per comma or semicolon entry. A parenthetical note is not one."""
    cell = text = rows[item]["cells"]["Hard deps"]
    notes = 1
    while notes:
        text, notes = re.subn(r"\([^()]*\)", " ", text)
    ids = []
    for part in re.split(r"[,;]", text):
        words = [w.strip(".:!?") for w in re.split(r"[\s*`&+/]+", part)]
        words = [w for w in words if w]
        for word in words[1:]:
            if word in rows or PLAY_ID.fullmatch(word):
                raise Refused(f"{item} Hard deps cell '{cell}': separate play IDs with commas")
        if words and words[0].lower() != "none":
            ids.append(words[0])
    for i in ids:
        if i not in rows:
            raise Refused(f"{item} depends on {i}, which has no row")
    return ids


def not_done(rows, item):
    return [i for i in deps(rows, item) if status_of(rows[i]["cells"]["Status"]) != "done"]


def session_state(row):
    """'' for no session, 'claiming', or 'id'."""
    word = status_of(row["cells"]["Session"])
    if word in ("", "none"):
        return ""
    return "claiming" if word == "claiming" else "id"


def used_slots(rows):
    return sum(1 for r in rows.values()
               if status_of(r["cells"]["Status"]) == "running" or session_state(r) == "claiming")


@contextlib.contextmanager
def locked(status):
    """Lock the status file's directory. The file must be read inside the lock."""
    try:
        fd = os.open(str(status.parent), os.O_RDONLY)
    except OSError as e:
        raise Refused(f"cannot read {status}: {e}")
    try:
        fcntl.flock(fd, fcntl.LOCK_EX)
        yield
    finally:
        os.close(fd)


def write(status, text, changes):
    """Replace cells and swap the file in. changes: [(row, {column: value})]. Other lines keep their bytes.

    text is what the rows were parsed from. Chats also edit the file directly, without the lock, so a
    file that no longer matches is refused: a row's line number may point at another item.
    """
    if read(status) != text:
        raise Refused(f"{status} changed while this command ran; run it again")
    lines = text.splitlines(True)
    for row, values in changes:
        n = row["line"] - 1
        line = lines[n].rstrip("\r\n")
        ending = lines[n][len(line):]
        new = cells(line)
        for name, value in values.items():
            i = row["columns"].get(name)
            if i is None or i >= len(new):
                raise Refused(f"{status} line {row['line']} has no {name} cell; fix the table")
            new[i] = re.sub(r"(?<!\\)\|", r"\\|", value)
        indent = line[:len(line) - len(line.lstrip())]
        lines[n] = indent + "| " + " | ".join(new) + " |" + ending
    tmp = None
    try:
        mode = stat.S_IMODE(os.stat(str(status)).st_mode)
        fd, tmp = tempfile.mkstemp(dir=str(status.parent), prefix="." + status.name + ".")
        with open(fd, "w", encoding="utf-8", newline="") as f:
            f.write("".join(lines))
        os.chmod(tmp, mode)
        os.replace(tmp, str(status))
    except OSError as e:
        if tmp and os.path.exists(tmp):
            os.unlink(tmp)
        raise Refused(f"cannot write {status}: {e}")


def ready(args):
    with locked(args.status):
        drives, rows, text = load(args.status)
        plays, limit = cards(args.playbook), cap(args.playbook)
        listed = list(rows)
        if args.drive_of:
            find(rows, args.drive_of, args.status)
            listed = next([first_word(r["cells"]["Item"]) for r in d["rows"]] for d in drives
                          if any(first_word(r["cells"]["Item"]) == args.drive_of for r in d["rows"]))
            listed = [i for i in listed if i]

        unblocked, waiting = [], {}
        for item, row in rows.items():
            state = status_of(row["cells"]["Status"])
            if state == "done":
                continue
            waiting[item] = not_done(rows, item)
            if state == "blocked" and not waiting[item]:
                unblocked.append(item)

        out = []
        for item in listed:
            row = rows[item]
            state = "ready" if item in unblocked else status_of(row["cells"]["Status"])
            session = session_state(row)
            if session == "claiming":
                out.append(f"claimed: {item}")
            elif state == "ready" and not session and not waiting[item]:
                kind = play_type(plays, item, args.playbook)
                weight = status_of(plays[item].get("Weight", "")) or "standard"
                needs = row["cells"]["Needs you"]
                if kind == "external":
                    out.append(f"external: {item}")
                elif status_of(needs) not in ("", "none"):
                    out.append(f"held: {item} needs you: {needs}")
                else:
                    label = "ask-only" if kind in ASK_ONLY else "start"
                    out.append(f"{label}: {item} ({kind}, {weight})")

        if unblocked:
            write(args.status, text, [(rows[i], {"Status": "ready"}) for i in unblocked])

    if all(status_of(rows[i]["cells"]["Status"]) in IDLE and session_state(rows[i]) != "claiming" for i in listed):
        # Held, outlined and parked rows start only on the human's word; name them so they are not forgotten.
        print("\n".join(["drive complete"] + [f"idle: {i} {rows[i]['cells']['Status']}" for i in listed
                                                if status_of(rows[i]["cells"]["Status"]) != "done"]))
    else:
        print("\n".join(out + [f"free slots: {max(0, limit - used_slots(rows))}"]))


def claim(args):
    with locked(args.status):
        _, rows, text = load(args.status)
        row, item = find(rows, args.id, args.status), args.id
        state = status_of(row["cells"]["Status"])
        if state not in (ON_GO if args.go else ("ready",)):
            raise Refused(f"{item} is '{state}', not ready")
        if session_state(row):
            raise Refused(f"{item} already has a session: {row['cells']['Session']}")
        waiting = not_done(rows, item)
        if waiting:
            raise Refused(f"{item} waits on {', '.join(waiting)}")
        if play_type(cards(args.playbook), item, args.playbook) == "external":
            raise Refused(f"{item} is external; no player takes it")
        limit, used = cap(args.playbook), used_slots(rows)
        if used >= limit:
            raise Refused(f"no free slot for {item}: {used} in use, cap {limit}")
        write(args.status, text, [(row, {"Session": "claiming"})])
    print(f"claimed: {item}")


def set_cells(args):
    values = {name: value.strip() for name, value in
              (("Status", args.new_status), ("Session", args.session), ("PR", args.pr), ("Needs you", args.needs))
              if value is not None}
    if not values:
        raise Refused("nothing to set; give --status, --session, --pr or --needs")
    for name, value in values.items():
        if not value or len(value.splitlines()) != 1:
            raise Refused(f"{name} must be one line of text")
    if "Status" in values and status_of(values["Status"]) not in STATUSES:
        raise Refused(f"status '{values['Status']}' does not start with one of {', '.join(sorted(STATUSES))}")
    if status_of(values.get("Session", "")) == "claiming":
        raise Refused("only claim writes 'claiming'; use: drive.py claim <status> <playbook> <ID>")
    with locked(args.status):
        _, rows, text = load(args.status)
        row = find(rows, args.id, args.status)
        old = row["cells"]["Session"]
        if args.expect_session is not None:
            if first_word(old) != args.expect_session:
                raise Refused(f"{args.id} session is '{old}', not the --expect-session value")
        elif "Session" in values and session_state(row) == "id":
            raise Refused(f"{args.id} already has session '{old}'; pass --expect-session to replace it")
        write(args.status, text, [(row, values)])
    print(f"set: {args.id}")


def settled(found, lines, item):
    """The text above the first card, plus the intro of the ## section that holds the item's card."""
    start = found[item][0]
    shared = preamble(found, lines)
    section = None
    for n in range(start):
        if lines[n].startswith("# "):
            section = None
        elif lines[n].startswith("## "):
            section = n
    intro = []
    if lines[start].startswith("###") and section is not None and section >= len(shared):
        end = min(s for s, _ in found.values() if s > section)
        intro = lines[section:end]
    blocks = ["\n".join(block).strip("\n") for block in (shared, intro)]
    return "\n\n".join(block for block in blocks if block) or "none"


def touched(text):
    """Paths named in a Touches field: tokens with a slash or an extension, or a one-word entry."""
    paths = []
    for entry in re.split(r"[,;\n]", re.sub(r"\([^()]*\)", " ", text)):
        words = [w.strip("`*'\"").rstrip(".:") for w in entry.split()]
        for word in words:
            if "/" in word or re.search(r"\w\.[A-Za-z0-9]+$", word) or (len(words) == 1 and word.lower() != "none"):
                paths.append(word)
    return paths


def overlap(mine, theirs):
    """True when one path is the other, or is a directory that holds it."""
    a, b = (re.sub(r"^\./", "", p).rstrip("*/") + "/" for p in (mine, theirs))
    return a.startswith(b) or b.startswith(a)


def hot_spots(rows, found, item):
    mine = touched(found[item][1]["Touches"])
    out = []
    for other, row in rows.items():
        state = status_of(row["cells"]["Status"])
        if session_state(row) == "claiming":
            state = "claiming"
        if other == item or state not in ("running", "paused", "claiming"):
            continue
        text = found.get(other, (0, {}))[1].get("Touches", "")
        if not text:
            out.append(f"{other} ({state}): no Touches on its card; new player checks")
            continue
        shared = [p for p in touched(text) if any(overlap(m, p) for m in mine)]
        if shared:
            out.append(f"{other} ({state}): {', '.join(shared)}")
    return "; ".join(out) or "none found; new player checks"


def brief(args):
    model = args.model.strip()
    if not model or len(model.splitlines()) != 1:
        raise Refused("--model must be one line of text")
    main_checkout = args.main_checkout
    if not main_checkout.is_dir():
        raise Refused(f"--main-checkout {main_checkout} is not a directory")
    item = args.id
    rows = load(args.status)[1]
    find(rows, item, args.status)
    found, lines = scan(args.playbook)
    plays = {i: fields for i, (_, fields) in found.items()}
    kind = play_type(plays, item, args.playbook)
    if kind == "external":
        raise Refused(f"{item} is external; no player takes it")
    card = plays[item]
    for name in ("Outcome", "Touches"):
        if not card.get(name):
            raise Refused(f"{args.playbook}: {item} card has no {name} field on its own line")
    hard = ", ".join(deps(rows, item)) or "none"
    slots = (
        ("Your play", HEADING.match(lines[found[item][0]]).group(2)),
        ("Previous run", "none"),
        ("Type", card["Type"]),
        ("Outcome", card["Outcome"]),
        ("Depends", card.get("Depends") or f"not on the card; hard deps in the status row: {hard}"),
        ("Touches", card["Touches"]),
        ("Hot spots", hot_spots(rows, found, item)),
        ("Settled", "\n" + settled(found, lines, item)),
        ("Open for you", "tuning you may pick and list; rules and money are asks"),
        ("Facts at HEAD", "new player fills"),
        ("Verification", "new player fills"),
        ("Cycle", CYCLES[kind]),
        ("Branch/PR", "with Previous run none: `git fetch origin`, then create the play branch from `origin/main`; "
                      "name and PR per repo guides; process assessment: "
                      f"{main_checkout}/scratch/reports/{item}-process.md"),
        ("Environment", f"main checkout {main_checkout}; new player checks shell quirks"),
        ("Model", model),
        ("Land it", "Follow running-a-play. Nothing merges until the human says \"land it\" for this PR, "
                    "or the head coach sends it under a standing order."),
        ("Status file", str(args.status)),
        ("Playbook", str(args.playbook.resolve())),
    )
    print(f"You are working one play of {main_checkout.name}. Load the `running-a-play` skill (rules for how to "
          "work, ask, and finish). Read AGENTS.md / repo guides first. This chat is interactive: the human can "
          "open it and reply.\n")
    for label, value in slots:
        first, *rest = value.split("\n")
        # Settled is quoted as written; other multi-line card values are indented under their label.
        indent = "" if label == "Settled" else " " * 17
        print("\n".join([f"{label + ':':<17}{first}".rstrip()] + [indent + line for line in rest]))


def main(argv):
    parser = Parser(prog="drive.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)

    def command(name, run, playbook):
        p = commands.add_parser(name)
        p.set_defaults(run=run)
        p.add_argument("status", type=lambda s: Path(s).resolve())
        if playbook:
            p.add_argument("playbook", type=Path)
        return p

    command("ready", ready, True).add_argument("--drive-of", metavar="ID")
    p = command("claim", claim, True)
    p.add_argument("id", metavar="ID")
    p.add_argument("--go", action="store_true")
    p = command("set", set_cells, False)
    p.add_argument("id", metavar="ID")
    p.add_argument("--status", dest="new_status", metavar="S")
    p.add_argument("--session", metavar="SID")
    p.add_argument("--pr")
    p.add_argument("--needs", metavar="TEXT")
    p.add_argument("--expect-session", metavar="OLD")
    p = command("brief", brief, True)
    p.add_argument("id", metavar="ID")
    p.add_argument("--model", required=True, metavar="TEXT")
    p.add_argument("--main-checkout", required=True, metavar="PATH", type=lambda s: Path(s).resolve())

    try:
        args = parser.parse_args(argv)
        args.run(args)
    except Refused as e:
        print("drive: " + " ".join(str(e).split()), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

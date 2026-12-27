"""Parse a Play Caller status file. Shared by the scripts in this directory.

The reader is tolerant: it reads every row it can and lists each break in the format
(a blank line inside a table, a table with no drive heading, a header with other column
names, a wrong cell count, an unknown status, a duplicate item).
"""
import re

HEADER = ["Item", "Status", "Hard deps", "Needs you", "Session", "PR"]
ALIASES = {  # lower-cased header text -> standard column
    "item": "Item", "play": "Item", "id": "Item",
    "status": "Status", "state": "Status",
    "hard deps": "Hard deps", "deps": "Hard deps", "depends": "Hard deps", "dependencies": "Hard deps",
    "needs you": "Needs you", "needs": "Needs you", "needs human": "Needs you",
    "session": "Session", "chat": "Session", "session id": "Session",
    "pr": "PR", "prs": "PR", "pull request": "PR",
}
STATUSES = {"ready", "running", "paused", "blocked", "done", "held", "outlined", "parked"}
# Older status files carry "QB: <session id>" lines. They mean nothing now and are skipped.
QB_LINE = re.compile(r"^[\s>*_-]*(?:[\w .()-]{0,40}?\s)?QB\s*\**\s*:")
HEADING = re.compile(r"^(#{2,3})\s+(.*\S)\s*$")


def cells(line):
    row = line.strip()
    row = row[1:] if row.startswith("|") else row
    row = row[:-1] if row.endswith("|") and not row.endswith("\\|") else row
    return [c.strip() for c in re.split(r"(?<!\\)\|", row)]


def first_word(cell):
    words = cell.replace("*", " ").replace("`", " ").split()
    return words[0] if words else ""


def status_of(cell):
    return first_word(cell).lower().strip(".,;:")


def is_separator(row):
    return bool(row) and all(re.fullmatch(r":?-{1,}:?", c.replace(" ", "")) for c in row if c) \
        and any(c for c in row)


def header_map(row):
    """Column index per standard name, or None when the row is not a header."""
    names = [ALIASES.get(c.strip("*` ").lower()) for c in row]
    if "Item" not in names or "Status" not in names:
        return None
    return {name: i for i, name in enumerate(names) if name}


def parse(path, text=None):
    """Read the status file at path (a Path). Returns (title, drives, problems).

    drives: [{"name", "rows": [{"line", "columns", "cells"}]}], where line is 1-based, columns maps
    each standard column name found in the row's table to its cell index, and cells maps every
    standard column name to its text. problems: [(line, message)], sorted by line.
    Pass text to parse a copy the caller already read.
    """
    if text is None:
        text = path.read_text(encoding="utf-8", errors="replace")
    text = text.lstrip("﻿")
    problems, title = [], path.name
    drives = []
    current = None
    columns = None       # header map of the table being read, kept across blank lines in a drive
    gap_after = None     # line of a blank or prose line seen since the last table row
    in_rows = False      # the previous line was a table row

    def problem(n, msg):
        problems.append((n, msg))

    def drive(name):
        d = {"name": name, "rows": []}
        drives.append(d)
        return d

    for n, line in enumerate(text.splitlines(), 1):
        if line.startswith("# ") and title == path.name:
            title = line[2:].strip()
            continue
        h = HEADING.match(line)
        if h:
            current, columns, gap_after, in_rows = drive(h.group(2)), None, None, False
            continue
        if QB_LINE.match(line):
            continue
        if not line.lstrip().startswith("|"):
            if in_rows:
                gap_after = n
            in_rows = False
            continue

        row = cells(line)
        hm = header_map(row)
        if hm is not None:
            if current is None:
                problem(n, "table before any '## <drive>' heading; shown under the file title. Fix: add ## <drive name> above it (above its graph, if it has one)")
                current = drive(title)
            if [row[i] for i in sorted(hm.values())] != HEADER or len(row) != len(HEADER):
                problem(n, "header is not the standard " + " | ".join(HEADER) + "; columns matched by name. Fix: use the standard header and move each cell to its column")
            columns, gap_after, in_rows = hm, None, True
            continue
        if is_separator(row):
            in_rows = True
            continue
        if current is None:
            problem(n, "table before any '## <drive>' heading; shown under the file title. Fix: add ## <drive name> above it (above its graph, if it has one)")
            current = drive(title)
        if columns is None:
            problem(n, "table row with no header row above it; read in the standard column order. Fix: add the standard header and separator rows above it")
            columns = {name: i for i, name in enumerate(HEADER)}
        elif gap_after is not None:
            problem(gap_after, "blank or text line inside a table; the rows after it are read as the same table. Fix: delete the line, or move its text above the table")
        gap_after, in_rows = None, True

        width = max(columns.values()) + 1
        if len(row) != width:
            problem(n, f"{len(row)} cells, expected {width}. Fix: one cell per column; write a | inside a note as \\|")
        got = {name: (row[i] if i < len(row) else "") for name, i in columns.items()}
        if len(row) > width:  # spare cells usually come from a "|" in a note: keep them in the last column
            last = max(columns, key=columns.get)
            got[last] = " | ".join([got[last]] + row[width:])
        for name in HEADER:
            got.setdefault(name, "")
        if status_of(got["Status"]) not in STATUSES:
            problem(n, f"status '{got['Status'] or '(empty)'}' does not start with one of {', '.join(sorted(STATUSES))}. "
                    "Fix: put the value first, chosen from the session and the PR (a live session with an open PR is running); keep the note after it")
        current["rows"].append({"line": n, "columns": columns, "cells": got})

    seen = {}
    for d in drives:
        for r in d["rows"]:
            item = first_word(r["cells"]["Item"])
            if item in seen:
                problem(r["line"], f"item {item} also on line {seen[item]}. Fix: keep the row that matches the session and PR; delete the other")
            seen.setdefault(item, r["line"])
    drives = [d for d in drives if d["rows"]]
    problems.sort()
    return title, drives, problems

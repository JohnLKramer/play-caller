#!/usr/bin/env python3
"""Render a Play Caller status file as one static HTML page, listing any format problems.

Usage: python3 status-page.py <status.md> --out <page.html> (--session-link URL | --no-session-link) [--pr-link URL]

--session-link and --pr-link are templates: {session} and {pr} are replaced by a session id
or PR number found in a cell. Without them, ids and numbers are shown as text. The page
reloads itself every 60 seconds, so an open tab shows each regeneration.

The reader is tolerant: it reads every row it can and lists each break in the format
(a blank line inside a table, a table with no drive heading, a header with other column
names, a wrong cell count, an unknown status, a duplicate item, a QB line with no id) at
the top of the page and on stderr, as path:line: message.

Exit status: 0 page written, no problems; 2 page written, with problems; 1 nothing
written (the status file could not be read, or a link template lacks its placeholder).
"""
import argparse
import datetime
import html
import re
import sys
from pathlib import Path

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
LIVE = {"running", "paused"}
SET_ASIDE = {"done", "parked", "outlined", "held"}
UUID = re.compile(r"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b", re.I)
PR_REF = re.compile(r"#(\d+)\b")
QB_LINE = re.compile(r"^[\s>*_-]*(?:[\w .()-]{0,40}?\s)?QB\s*\**\s*:\s*(.*)$")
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


def parse(path):
    text = path.read_text(encoding="utf-8", errors="replace").lstrip("﻿")
    problems, title = [], path.name
    top_qb = None
    drives = []  # {"name", "qb", "rows": [{"line", "cells": {col: text}}]}
    current = None
    columns = None       # header map of the table being read, kept across blank lines in a drive
    gap_after = None     # line of a blank or prose line seen since the last table row
    in_rows = False      # the previous line was a table row

    def problem(n, msg):
        problems.append((n, msg))

    def drive(name):
        d = {"name": name, "qb": None, "rows": []}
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
        m = QB_LINE.match(line)
        if m and not line.lstrip().startswith("|"):
            rest = m.group(1).strip()
            ids = UUID.findall(rest)
            tok = rest.split()[0] if rest.split() else ""
            sid = ids[0] if ids else (tok if re.fullmatch(r"[\w-]{6,}", tok) and re.search(r"\d", tok) else None)
            if sid is None:
                problem(n, "QB line has no session id. Fix: QB: <your session id> (\"<chat title>\") on its own line; move any other text to the next line")
            qb = {"session": sid, "note": rest.replace(sid, "", 1).strip() if sid else rest}
            if current is None:
                top_qb = qb
            else:
                current["qb"] = qb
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
        current["rows"].append({"line": n, "cells": got})

    seen = {}
    for d in drives:
        for r in d["rows"]:
            item = first_word(r["cells"]["Item"])
            if item in seen:
                problem(r["line"], f"item {item} also on line {seen[item]}. Fix: keep the row that matches the session and PR; delete the other")
            seen.setdefault(item, r["line"])
    drives = [d for d in drives if d["rows"]]
    for d in drives:
        d["qb"] = d["qb"] or top_qb
    problems.sort()
    return title, drives, problems


def ids_html(text, template):
    """Escape text; make every session id copyable, with an open-chat link when a template is set."""
    if not text:
        return "none"
    out, last = [], 0
    for m in UUID.finditer(text):
        out.append(html.escape(text[last:m.start()]))
        sid = m.group(0)
        out.append(f'<code class="id" title="session id">{sid}</code>')
        if template:
            out.append(f' <a href="{html.escape(template.replace("{session}", sid), quote=True)}">open chat</a>')
        last = m.end()
    out.append(html.escape(text[last:]))
    return "".join(out)


def qb_html(qb, template):
    if not qb:
        return '<span class="needs">not recorded</span>'
    note = qb["note"] if len(qb["note"]) <= 120 else qb["note"][:117] + "..."
    note = f'<span title="{html.escape(qb["note"], quote=True)}">{html.escape(note)}</span>'
    if not qb["session"]:
        return f'<span class="needs">no session id</span> {note}'
    if UUID.fullmatch(qb["session"]):
        return ids_html(qb["session"], template) + " " + note
    sid = html.escape(qb["session"])
    link = f' <a href="{html.escape(template.replace("{session}", qb["session"]), quote=True)}">open chat</a>' \
        if template else ""
    return f'<code class="id">{sid}</code>{link} {note}'


def pr_html(text, template):
    if not template:
        return html.escape(text)
    esc = html.escape(text)
    return PR_REF.sub(lambda m: f'<a href="{html.escape(template.replace("{pr}", m.group(1)), quote=True)}">#{m.group(1)}</a>', esc)


def status_html(text):
    st = status_of(text)
    cls = st if st in STATUSES else "unknown"
    return f'<span class="s {cls}">{html.escape(text or "(empty)")}</span>'


def needs_human(c):
    return first_word(c["Needs you"]).lower() not in ("", "none") and status_of(c["Status"]) != "done"


def on_field(c):
    """Running or paused, or an unknown status with a session: someone may be working it."""
    st = status_of(c["Status"])
    return st in LIVE or (st not in STATUSES and bool(UUID.search(c["Session"])))


def finished(drive):
    """Every play is done or set aside; nothing for a QB to run."""
    return all(status_of(r["cells"]["Status"]) in SET_ASIDE for r in drive["rows"])


def render(title, drives, problems, source, session_tpl, pr_tpl):
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    counts = {}
    for d in drives:
        for r in d["rows"]:
            st = status_of(r["cells"]["Status"])
            st = st if st in STATUSES else "unknown"
            counts[st] = counts.get(st, 0) + 1
    needs = sum(1 for d in drives for r in d["rows"] if needs_human(r["cells"]))

    out = [f"""<!doctype html><html><head><meta charset="utf-8">
<meta http-equiv="refresh" content="60">
<title>{html.escape(title)}</title><style>
body{{font:14px/1.4 -apple-system,system-ui,sans-serif;margin:24px;color:#1d1d1f}}
h1{{font-size:20px;margin:0}} h2{{font-size:16px;margin:28px 0 6px}}
.meta{{color:#666;margin:4px 0 16px}} table{{border-collapse:collapse;width:100%}}
th,td{{text-align:left;padding:4px 8px;border-bottom:1px solid #e5e5e5;vertical-align:top}}
th{{font-weight:600;background:#f6f6f6}} code.id{{user-select:all;font-size:12px;white-space:nowrap}}
td:first-child,.s,.play{{white-space:nowrap}} summary h2{{display:inline}} summary{{cursor:pointer;margin-top:20px}}
.s{{display:inline-block;padding:1px 8px;border-radius:9px;font-size:12px}}
.running{{background:#ffe9a8}} .paused{{background:#ffd0a8}} .ready{{background:#cfe8ff}}
.done{{background:#c8f0c8}} .blocked,.held,.outlined,.parked{{background:#eee}}
.unknown{{background:#f8c8c8}} .needs{{font-weight:600;color:#a33}} .pill{{margin-right:12px}}
.problems{{background:#fff4f4;border:1px solid #e8b4b4;border-radius:6px;padding:8px 12px;margin:12px 0}}
.problems li{{font:12px ui-monospace,monospace}}
</style></head><body>
<h1>{html.escape(title)}</h1>
<div class="meta">Generated {now} from {html.escape(str(source))}. Reloads every 60 s; the
QB regenerates it after each status write.</div>"""]
    if problems:
        out.append(f'<div class="problems"><b>{len(problems)} format problem(s) in the status file.</b> '
                   "The page shows what could be read. Fix only these lines (each says how), then rerun; "
                   "anything else you notice goes to the human.<ul>")
        out += [f"<li>line {n}: {html.escape(msg)}</li>" for n, msg in problems]
        out.append("</ul></div>")
    out.append("<div>")
    for s in ["running", "paused", "ready", "blocked", "done", "unknown"]:
        if counts.get(s):
            out.append(f'<span class="pill"><span class="s {s}">{s}</span> {counts[s]}</span>')
    out.append(f'<span class="pill needs">needs you: {needs}</span></div>')

    out.append("<h2>On the field</h2><table><tr><th>Role</th><th>Drive</th><th>Play</th>"
               "<th>Status</th><th>Session</th><th>PR</th></tr>")
    for d in drives:
        if not d["qb"] and finished(d):
            continue
        out.append(f"<tr><td>QB</td><td>{html.escape(d['name'])}</td><td></td><td></td>"
                   f"<td>{qb_html(d['qb'], session_tpl)}</td><td></td></tr>")
        for r in d["rows"]:
            c = r["cells"]
            if on_field(c):
                out.append(f"<tr><td>player</td><td>{html.escape(d['name'])}</td>"
                           f"<td class=\"play\">{html.escape(c['Item'])}</td><td>{status_html(c['Status'])}</td>"
                           f"<td>{ids_html(c['Session'], session_tpl)}</td><td>{pr_html(c['PR'], pr_tpl)}</td></tr>")
    out.append("</table>")

    for d in drives:
        state = "" if finished(d) else " open"
        out.append(f"<details{state}><summary><h2>{html.escape(d['name'])}</h2></summary>")
        out.append("<table><tr>" + "".join(f"<th>{h}</th>" for h in HEADER) + "</tr>")
        for r in d["rows"]:
            c = r["cells"]
            needs_cls = ' class="needs"' if needs_human(c) else ""
            out.append(f"<tr><td>{html.escape(c['Item'])}</td><td>{status_html(c['Status'])}</td>"
                       f"<td>{html.escape(c['Hard deps'])}</td><td{needs_cls}>{html.escape(c['Needs you'])}</td>"
                       f"<td>{ids_html(c['Session'], session_tpl)}</td><td>{pr_html(c['PR'], pr_tpl)}</td></tr>")
        out.append("</table></details>")
    out.append("</body></html>\n")
    return "\n".join(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("status")
    ap.add_argument("--out", required=True)
    ap.add_argument("--session-link", default="")
    ap.add_argument("--no-session-link", action="store_true",
                    help="platform has no chat link; the page shows session ids only")
    ap.add_argument("--pr-link", default="")
    a = ap.parse_args()
    if not a.session_link and not a.no_session_link:
        print("status-page: no --session-link. Pass the adapter's SESSION_LINK template as is, or "
              "--no-session-link if the platform has none; a page without chat links is not what the human expects",
              file=sys.stderr)
        return 1
    for flag, tpl, key in (("--session-link", a.session_link, "{session}"), ("--pr-link", a.pr_link, "{pr}")):
        if tpl and key not in tpl:
            print(f"status-page: {flag} must contain {key}, the placeholder each row's value replaces "
                  f"(got {tpl!r}); pass the adapter's template as is", file=sys.stderr)
            return 1
    src = Path(a.status).resolve()
    try:
        title, drives, problems = parse(src)
    except OSError as e:
        print(f"status-page: cannot read {src}: {e}", file=sys.stderr)
        return 1
    Path(a.out).write_text(render(title, drives, problems, src, a.session_link, a.pr_link), encoding="utf-8")
    rows = sum(len(d["rows"]) for d in drives)
    print(f"status-page: wrote {Path(a.out).resolve()} ({len(drives)} drives, {rows} plays)")
    if problems:
        print("\n".join(f"{src}:{n}: {msg}" for n, msg in problems), file=sys.stderr)
        print(f"status-page: {len(problems)} format problem(s); listed at the top of the page. "
              "Fix only the listed lines, then rerun; anything else you notice goes to the human, not into this fix.",
              file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env bash
# status-page.py: renders a good status file cleanly; renders broken ones with every problem listed.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$repo/skills/play-caller/scripts/status-page.py"
fx="$repo/tests/fixtures"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

die() { echo "status-page-check: $*" >&2; exit 1; }

python3 "$script" "$fx/status-good.md" --out "$tmp/good.html" \
  --session-link 'app://session/{session}' --pr-link 'https://example.test/pull/{pr}' >/dev/null 2>"$tmp/err" \
  || die "good fixture exited non-zero: $(cat "$tmp/err")"
[[ ! -s "$tmp/err" ]] || die "good fixture reported problems: $(cat "$tmp/err")"
page="$(cat "$tmp/good.html")"
for want in \
  'app://session/33333333-cccc-4000-8000-000000000003' \
  'https://example.test/pull/12' \
  'class="needs">pick a look (images)' \
  'needs you: 1'; do
  grep -qF "$want" <<<"$page" || die "good page lacks: $want"
done
# Old status files still carry QB lines; they are ignored.
grep -qF '<td>QB</td>' <<<"$page" && die "page still has a QB row"
grep -qF '11111111-aaaa-4000-8000-000000000001' <<<"$page" && die "QB line not ignored"
grep -qF '44444444-dddd-4000-8000-000000000004' <<<"$page" && die "drive's QB line not ignored"
# The on-the-field table lists running and paused plays, not done ones.
field="$(sed -n '/On the field/,/<\/table>/p' "$tmp/good.html")"
grep -qF 'L-01' <<<"$field" || die "paused play missing from On the field"
grep -qF 'C-01' <<<"$field" && die "done play listed in On the field"

check_flagged() {  # fixture, expected message: page still written, exit 2, message on stderr
  rm -f "$tmp/out.html"
  set +e; python3 "$script" "$fx/$1" --out "$tmp/out.html" --session-link 'app://session/{session}' \
    --pr-link 'https://example.test/pull/{pr}' >/dev/null 2>"$tmp/err"; rc=$?; set -e
  [[ $rc == 2 ]] || die "$1: exit $rc, expected 2"
  [[ -s "$tmp/out.html" ]] || die "$1: no page written"
  grep -qF "$2" "$tmp/err" || die "$1: expected '$2' on stderr, got: $(cat "$tmp/err")"
  grep -qF 'format problem(s)' "$tmp/out.html" || die "$1: problems not listed on the page"
  local esc; esc="$(python3 -c 'import html, sys; print(html.escape(sys.argv[1]))' "$2")"
  grep -qF "$esc" "$tmp/out.html" || die "$1: '$2' not on the page"
}
has() { grep -qF "$1" "$tmp/out.html" || die "page lacks: $1"; }

check_flagged status-split.md 'blank or text line inside a table'
has 'app://session/33333333-cccc-4000-8000-000000000003'   # the row after the blank line is still read
check_flagged status-bad-value.md "status 'review'"
has 'class="s unknown"'
grep -qF "status 'in review'" "$tmp/err" || die "status-bad-value.md: whole status cell not quoted"
sed -n '/On the field/,/<\/table>/p' "$tmp/out.html" | grep -qF 'C-02' \
  || die "unknown status with a session is missing from On the field"

check_flagged status-messy.md "table before any '## <drive>' heading"
for want in "header is not the standard" "item M-01 also on line" "cells, expected 6" "blank or text line inside a table"; do
  grep -qF "$want" "$tmp/err" || die "status-messy.md: expected '$want'"
done
has 'app://session/99999999-cccc-4000-8000-000000000009'   # every id in a Session cell is linked
has 'https://example.test/pull/4'                          # every PR number is linked
has 'class="s running">**running**'                         # status read through markdown emphasis
has 'none | spare cell'                                    # spare cells kept in the last column

# A QB line between two rows is not a break in the table.
awk '{ print } /^\| C-01 /{ print "QB: (no id)" }' "$fx/status-good.md" >"$tmp/qb-in-table.md"
python3 "$script" "$tmp/qb-in-table.md" --out "$tmp/qb.html" --no-session-link >/dev/null 2>"$tmp/err" \
  || die "QB line inside a table: exited non-zero: $(cat "$tmp/err")"
[[ ! -s "$tmp/err" ]] || die "QB line inside a table reported problems: $(cat "$tmp/err")"

set +e; python3 "$script" "$fx/does-not-exist.md" --out "$tmp/missing.html" 2>/dev/null; rc=$?; set -e
[[ $rc == 1 && ! -e "$tmp/missing.html" ]] || die "missing file: exit $rc, expected 1 and no page"

set +e; python3 "$script" "$fx/status-good.md" --out "$tmp/tpl.html" \
  --session-link 'app://session/11111111-aaaa-4000-8000-000000000001' 2>"$tmp/err"; rc=$?; set -e
[[ $rc == 1 && ! -e "$tmp/tpl.html" ]] || die "session link with no {session}: exit $rc, expected 1 and no page"
grep -qF 'must contain {session}' "$tmp/err" || die "session link with no {session}: message missing"

# No session-link template and no explicit opt-out: refuse, so a page never silently ships without chat links.
set +e; python3 "$script" "$fx/status-good.md" --out "$tmp/nolink.html" 2>"$tmp/err"; rc=$?; set -e
[[ $rc == 1 && ! -e "$tmp/nolink.html" ]] || die "no --session-link: exit $rc, expected 1 and no page"
grep -qF -- '--no-session-link' "$tmp/err" || die "no --session-link: message does not name the opt-out"
python3 "$script" "$fx/status-good.md" --out "$tmp/optout.html" --no-session-link >/dev/null 2>&1 \
  || die "--no-session-link: expected a page"
grep -qF 'href="app:' "$tmp/optout.html" && die "--no-session-link: page has session links"

echo "status-page-check: ok"

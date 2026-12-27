#!/usr/bin/env bash
# drive.py: lists, claims and updates plays; a refusal leaves the status file untouched.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$repo/skills/play-caller/scripts/drive.py"
fx="$repo/tests/fixtures"
tmp="$(mktemp -d)"
trap 'chmod -R u+w "$tmp"; rm -rf "$tmp"' EXIT

die() { echo "drive-check: $*" >&2; exit 1; }
[[ -f "$script" ]] || die "drive.py missing"

fresh() {  # a new copy of both fixtures
  d="$(mktemp -d "$tmp/case.XXXXXX")"
  s="$d/status.md"; p="$d/playbook.md"
  cp "$fx/drive-status.md" "$s"; cp "$fx/drive-playbook.md" "$p"
}
drive() {  # run drive.py; sets rc, $tmp/out, $tmp/err
  set +e; python3 "$script" "$@" >"$tmp/out" 2>"$tmp/err"; rc=$?; set -e
}
ok() { drive "$@"; [[ $rc == 0 ]] || die "$1 ${4:-}: exit $rc: $(cat "$tmp/err")"; }
refused() {  # expected message, then the arguments: exit 1, one stderr line, status file unchanged
  local want="$1"; shift
  cp "$s" "$tmp/before"
  drive "$@"
  [[ $rc == 1 ]] || die "$*: exit $rc, expected 1: $(cat "$tmp/err")"
  [[ "$(wc -l <"$tmp/err" | tr -d ' ')" == 1 ]] || die "$*: expected one stderr line, got: $(cat "$tmp/err")"
  grep -q '^drive: ' "$tmp/err" || die "$*: stderr does not start with 'drive: ': $(cat "$tmp/err")"
  grep -qF -- "$want" "$tmp/err" || die "$*: expected '$want', got: $(cat "$tmp/err")"
  cmp -s "$s" "$tmp/before" || die "$*: refused but changed the status file"
}
has() { grep -qF -- "$1" "$tmp/out" || die "output lacks '$1': $(cat "$tmp/out")"; }
lacks() { if grep -qF -- "$1" "$tmp/out"; then die "output has '$1': $(cat "$tmp/out")"; fi; }
row() { grep "^| $1 " "$s"; }
want_row() { [[ "$(row "$1")" == "$2" ]] || die "row $1 is '$(row "$1")', expected '$2'"; }
edit() {  # file, sed expression
  sed "$2" "$1" >"$1.new"; mv "$1.new" "$1"
}

# ready
fresh; ok ready "$s" "$p"
for want in 'start: B-02 (build, heavy)' 'ask-only: B-03 (brainstorm, standard)' 'held: B-04 needs you: pick a look' \
  'external: X-01' 'claimed: B-05' 'start: B-07 (build, standard)' 'start: D-01' 'free slots: 2'; do has "$want"; done
lacks 'start: B-05'; lacks 'B-06'; lacks 'drive complete'
want_row B-02 '| B-02 | ready | B-01 (soft B-05) | none | none | none |'
changed="$(diff "$fx/drive-status.md" "$s" | grep '^>' || true)"
[[ "$changed" == '> | B-02 |'* && "$(wc -l <<<"$changed" | tr -d ' ')" == 1 ]] || die "ready changed: $changed"

fresh; ok ready "$s" "$p" --drive-of B-02; has 'start: B-02'; lacks 'D-01'; has 'free slots: 2'
fresh; ok ready "$s" "$p" --drive-of D-01; has 'start: D-01'; lacks 'B-0'; has 'free slots: 2'
fresh; refused 'Q-09' ready "$s" "$p" --drive-of Q-09
fresh; edit "$s" 's/| ready |/| done |/; s/| running |/| parked |/; s/| blocked |/| held |/; s/| claiming |/| none |/'
ok ready "$s" "$p"   # held and parked rows are listed after it, so they can still be started
[[ "$(cat "$tmp/out")" == $'drive complete\nidle: B-02 held\nidle: B-06 parked' ]] || die "expected drive complete and idle rows: $(cat "$tmp/out")"
ok ready "$s" "$p" --drive-of D-01; [[ "$(cat "$tmp/out")" == 'drive complete' ]] || die "expected drive complete: $(cat "$tmp/out")"

# claim
fresh; ok ready "$s" "$p"; ok claim "$s" "$p" B-02
want_row B-02 '| B-02 | ready | B-01 (soft B-05) | none | claiming | none |'
refused 'B-02' claim "$s" "$p" B-02
fresh; refused 'claiming' claim "$s" "$p" B-05
refused 'external' claim "$s" "$p" X-01
refused 'done' claim "$s" "$p" B-01
refused 'blocked' claim "$s" "$p" B-02
refused 'Q-09' claim "$s" "$p" Q-09
ok claim "$s" "$p" B-04   # Needs you does not block a claim
fresh; edit "$s" 's/^| B-07 | ready | none /| B-07 | ready | B-06 /'
refused 'B-06' claim "$s" "$p" B-07
fresh; edit "$p" 's/^Money is rounded down.*/Cap: 2/'
refused 'cap 2' claim "$s" "$p" B-07

for i in $(seq 20); do
  fresh
  python3 "$script" claim "$s" "$p" B-07 >/dev/null 2>&1 & a=$!
  python3 "$script" claim "$s" "$p" B-07 >/dev/null 2>&1 & b=$!
  set +e; wait $a; ra=$?; wait $b; rb=$?; set -e
  [[ "$ra$rb" == 01 || "$ra$rb" == 10 ]] || die "parallel claim, round $i: exits $ra and $rb"
done

# claim --go: the human's go also claims a blocked, held, outlined or parked row, keeping its status.
fresh; ok claim "$s" "$p" B-02 --go
want_row B-02 '| B-02 | blocked | B-01 (soft B-05) | none | claiming | none |'
for state in held outlined parked; do
  fresh; edit "$s" "s/^| B-07 | ready /| B-07 | $state /"; ok claim "$s" "$p" B-07 --go
  want_row B-07 "| B-07 | $state | none | none | claiming | none |"
  fresh; edit "$s" "s/^| B-07 | ready /| B-07 | $state /"; refused "$state" claim "$s" "$p" B-07
done
fresh; ok claim "$s" "$p" B-07 --go; want_row B-07 '| B-07 | ready | none | none | claiming | none |'
fresh; refused 'done' claim "$s" "$p" B-01 --go
refused 'running' claim "$s" "$p" B-06 --go
refused 'claiming' claim "$s" "$p" B-05 --go
fresh; edit "$s" 's/^| B-07 | ready | none /| B-07 | held | B-06 /'
refused 'B-06' claim "$s" "$p" B-07 --go
fresh; edit "$s" 's/^| B-07 | ready /| B-07 | held /'; edit "$p" 's/^Money is rounded down.*/Cap: 2/'
refused 'cap 2' claim "$s" "$p" B-07 --go

# Bad files and bad playbooks refuse.
fresh; edit "$s" 's/| D-01 | ready | none /| D-01 | blocked | Z-99 /'
refused 'Z-99' ready "$s" "$p"
fresh; edit "$s" 's/| D-01 | ready | none /| D-01 | ready | Z-99 /'
refused 'Z-99' claim "$s" "$p" D-01
fresh; echo '| B-07 | ready | none | none | none | none |' >>"$s"
refused 'B-07' claim "$s" "$p" B-03
refused 'B-07' set "$s" B-03 --status held
refused 'B-07' ready "$s" "$p"
fresh; edit "$p" 's/^Type:       external/Kind:       external/'
refused 'X-01' claim "$s" "$p" X-01
fresh; edit "$p" 's/^Money is rounded down.*/Cap: two/'
refused 'Cap' claim "$s" "$p" B-07

# A second play ID in one dependency entry refuses; it is not silently dropped.
for cell in 'B-01 B-06' 'B-01 and B-06' 'none B-06' 'B-01, B-03 `B-06`' 'B-01 (soft B-05) B-06'; do
  fresh; edit "$s" "s/^| B-07 | ready | none /| B-07 | ready | $cell /"
  refused "$cell" claim "$s" "$p" B-07
  refused "$cell" ready "$s" "$p"
done
fresh; edit "$s" 's/^| B-07 | ready | none /| B-07 | ready | B-01 merged (soft B-05, B-06), none /'
ok claim "$s" "$p" B-07

# brief
brief() {  # ok ID, or refused ID with a word stderr must hold
  local verb="$1" id="$2"; shift 2
  local args=(brief "$s" "$p" "$id" --model 'Sonnet, medium' --main-checkout "$d")
  if [[ $verb == ok ]]; then ok "${args[@]}"; else refused "${1:-$id}" "${args[@]}"; fi
}
slot() { grep "^$1:" "$tmp/out" || die "no '$1' slot: $(cat "$tmp/out")"; }
fresh; cp "$s" "$tmp/before"; brief ok B-07
cmp -s "$s" "$tmp/before" || die "brief changed the status file"
labels="$(grep -oE '^(Your play|Previous run|Type|Outcome|Depends|Touches|Hot spots|Settled|Open for you|Facts at HEAD|Verification|Cycle|Branch/PR|Environment|Model|Land it|Status file|Playbook):' "$tmp/out" | tr -d '\n')"
# every slot of the template, in the template's order
want="$(awk '/^## The brief/{f=1} f && /^Your play:/{p=1} p && /^```/{exit} p' "$repo/skills/briefing-a-player/SKILL.md" | cut -d: -f1 | tr '\n' ':')"
[[ "$labels" == "${want}Status file:Playbook:" ]] || die "slots '$labels', template '$want'"
has 'You are working one play of '
has 'Money is rounded down. Nothing merges unasked.'
[[ "$(slot 'Your play')" == *'B-07 Table' ]] || die "$(slot 'Your play')"
[[ "$(slot 'Previous run')" == *' none' ]] || die "$(slot 'Previous run')"
[[ "$(slot 'Hot spots')" == *'B-06 (running): ui/table/a.js'* ]] || die "$(slot 'Hot spots')"
lacks 'B-05 (claiming)'
[[ "$(slot 'Cycle')" == *'a build writes tests and skips brainstorm, spec and plan' ]] || die "$(slot 'Cycle')"
[[ "$(slot 'Model')" == *'Sonnet, medium' ]] || die "$(slot 'Model')"
has "process assessment: $(cd "$d" && pwd -P)/scratch/reports/B-07-process.md"
has 'or the head coach sends it under a standing order.'
grep -q '^Status file: */' "$tmp/out" || die "Status file is not absolute"
grep -q '^Playbook: */' "$tmp/out" || die "Playbook is not absolute"
[[ "$(slot 'Branch/PR')" == *'none: `git fetch origin`, then create the play branch from `origin/main`'* ]] || die "$(slot 'Branch/PR')"

# the Cycle slot is the template's Cycle by Type wording, for every type a player takes
template="$(grep '^\*\*Cycle by Type:\*\*' "$repo/skills/briefing-a-player/SKILL.md")"
for kind in audit build brainstorm craft interactive; do
  fresh; edit "$p" "/^## B-07/,/^## D-01/s/^Type:.*/Type: $kind/"
  brief ok B-07; cycle="$(slot Cycle | sed -E 's/^Cycle: +//')"
  [[ "$template" == *"$cycle"[\;.]* ]] || die "$kind Cycle '$cycle' is not in the template's Cycle by Type"
done

# overlap: claiming and paused plays count, a shared parent directory alone does not
fresh; edit "$p" 's|^Touches:    ui/table/$|Touches:    `ui/spawn.js` (header), ui/pick.js|'
brief ok B-07; [[ "$(slot 'Hot spots')" == *'B-05 (claiming): ui/spawn.js' ]] || die "$(slot 'Hot spots')"
edit "$s" 's/| running |/| paused |/; s/| claiming |/| none |/'
brief ok B-07; [[ "$(slot 'Hot spots')" == *'none found; new player checks' ]] || die "$(slot 'Hot spots')"
fresh; edit "$p" 's|^Touches:    ui/table/$|Touches:    ui|'
brief ok B-07; [[ "$(slot 'Hot spots')" == *'B-05 (claiming): ui/spawn.js; B-06 (running): ui/table/a.js' ]] || die "$(slot 'Hot spots')"
fresh; edit "$p" 's|^Touches:    ui/table/a.js$|Note: none|'
brief ok B-07; [[ "$(slot 'Hot spots')" == *'B-06 (running): no Touches on its card; new player checks' ]] || die "$(slot 'Hot spots')"

# the enclosing section's intro is settled too; the first word of Type picks the cycle
fresh; printf '\n## Milestone 9\nSection rule stands.\n\n### E-01 First\nType: build\nOutcome: a\nTouches: e/a\n\n### E-02 Second\nType: audit + doc\nOutcome: b\n  and more.\nTouches: e/b\n' >>"$p"
echo '| E-02 | ready | none | none | none | none |' >>"$s"
brief ok E-02; has 'Money is rounded down.'; has 'Section rule stands.'; lacks 'First'; has 'and more.'
[[ "$(slot 'Cycle')" == *'an audit is read-only, writes a report and skips brainstorm, spec and plan' ]] || die "$(slot 'Cycle')"
[[ "$(grep -c 'Money is rounded down.' "$tmp/out")" == 1 ]] || die "preamble printed twice"
for pair in 'B-03:a look brainstorm builds candidates' ; do brief ok "${pair%%:*}"; [[ "$(slot 'Cycle')" == *"${pair#*:}"* ]] || die "$(slot 'Cycle')"; done

# refusals
fresh; edit "$p" '/^## B-07/,/^## D-01/{s/^Type:.*/Type: build. Outcome: x/;/^Outcome:    Table/d;}'
brief refused B-07; grep -qF 'B-07' "$tmp/err" && grep -qF 'Outcome' "$tmp/err" || die "$(cat "$tmp/err")"
for field in Type Outcome Touches; do
  fresh; edit "$p" "/^## B-07/,/^## D-01/{/^$field:/d;}"
  brief refused B-07; grep -qF "$field" "$tmp/err" || die "$(cat "$tmp/err")"
done
fresh; edit "$p" 's/^## B-07 Table/## Table/'; brief refused B-07; grep -qF B-07 "$tmp/err" || die "$(cat "$tmp/err")"
brief refused Q-09
brief refused X-01
refused 'model' brief "$s" "$p" B-07 --model ' ' --main-checkout "$d"
refused 'not a directory' brief "$s" "$p" B-07 --model m --main-checkout "$d/nope"

# set
fresh; refused '--expect-session' set "$s" B-06 --session 77777777-new
refused '--expect-session' set "$s" B-06 --session 77777777-new --expect-session wrong
ok set "$s" B-06 --session 77777777-new --expect-session 66666666-ffff-4000-8000-000000000006
want_row B-06 '| B-06 | running | B-01 | none | 77777777-new | none |'
ok set "$s" B-05 --session 55555555-new   # replacing 'claiming' needs no --expect-session
ok set "$s" B-06 --status 'done (feedback collected)' --pr '#9'
want_row B-06 '| B-06 | done (feedback collected) | B-01 | none | 77777777-new | #9 |'
ok set "$s" B-07 --status 'held (a|b)'
want_row B-07 '| B-07 | held (a\|b) | none | none | none | none |'
ok set "$s" B-04 --needs none
want_row B-04 '| B-04 | ready | none | none | none | none |'
ok set "$s" B-07 --needs 'pick a font'
want_row B-07 '| B-07 | held (a\|b) | none | pick a font | none | none |'
refused 'one line' set "$s" B-07 --needs ' '
refused 'review' set "$s" B-06 --status review
refused 'one line' set "$s" B-06 --pr $'#1\n#2'
refused 'nothing to set' set "$s" B-06
refused 'Q-09' set "$s" Q-09 --status done
refused 'unrecognized' set "$s" B-06 --bogus

# Another chat editing the file by hand between the parse and the write: refuse, keep its edit.
shifted() {  # arguments for drive.py; a row is inserted above the table just before the write
  set +e
  python3 - "$(dirname "$script")" "$s" "$tmp/edited" "$@" >"$tmp/out" 2>"$tmp/err" <<'PY'
import shutil, sys
sys.path.insert(0, sys.argv[1])
import drive
status, edited, args = sys.argv[2], sys.argv[3], sys.argv[4:]
write = drive.write
def edit_then_write(*a):
    with open(status) as f:
        lines = f.readlines()
    first = next(n for n, line in enumerate(lines) if line.startswith("| B-01 "))
    lines.insert(first, "| N-01 | held | none | none | none | none |\n")
    with open(status, "w") as f:
        f.writelines(lines)
    shutil.copy(status, edited)
    write(*a)
drive.write = edit_then_write
sys.exit(drive.main(args))
PY
  rc=$?; set -e
  [[ $rc == 1 ]] || die "shifted $1: exit $rc, expected 1: $(cat "$tmp/err")"
  [[ "$(wc -l <"$tmp/err" | tr -d ' ')" == 1 ]] && grep -q '^drive: .*changed' "$tmp/err" || die "shifted $1: $(cat "$tmp/err")"
  cmp -s "$s" "$tmp/edited" || die "shifted $1: refused but changed the status file"
}
fresh; shifted set "$s" B-07 --status held
fresh; shifted ready "$s" "$p"
fresh; shifted claim "$s" "$p" B-07

# Only claim writes 'claiming'.
fresh
for value in claiming Claiming '**claiming**' 'claiming (mine)'; do
  refused 'claim' set "$s" B-07 --session "$value"
done
refused 'claim' set "$s" B-06 --session claiming --expect-session 66666666-ffff-4000-8000-000000000006

# Spare cells, CRLF endings, file mode and symlinks survive a write.
fresh; edit "$s" 's/^| D-01 .*/& spare |/'; awk '{ printf "%s\r\n", $0 }' "$s" >"$s.new"; mv "$s.new" "$s"
chmod 640 "$s"; ln -s "$s" "$d/link.md"; cp "$s" "$tmp/before"
ok set "$d/link.md" D-01 --pr '#3'
[[ -L "$d/link.md" ]] || die "set replaced the symlink"
[[ "$(ls -l "$s" | cut -c1-10)" == '-rw-r-----' ]] || die "set changed the file mode"
grep -qF $'| D-01 | ready | none | none | none | #3 | spare |\r' "$s" || die "spare cell or CRLF lost: $(row D-01)"
[[ "$(diff "$tmp/before" "$s" | grep -c '^>')" == 1 ]] || die "set changed more than one line"

fresh; chmod 555 "$d"
refused 'cannot write' set "$s" B-07 --status held
chmod 755 "$d"
[[ "$(ls -A "$d" | wc -l | tr -d ' ')" == 2 ]] || die "temp file left behind"

echo "drive-check: ok"

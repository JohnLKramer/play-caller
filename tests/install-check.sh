#!/usr/bin/env bash
# install.sh against throwaway HOMEs: links every skill, re-runs are no-ops, shared or symlinked
# skills directories are tolerated, and a conflicting path is reported without blocking the rest.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

die() { echo "install-check: $*" >&2; exit 1; }
install() { HOME="$1" XDG_CONFIG_HOME= KIMI_CODE_HOME= bash "$repo/install.sh" "${@:2}"; }
count="$(find "$repo/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"

assert_linked() { # dir
  for dir in "$repo"/skills/*/; do
    name="$(basename "$dir")"
    [[ -L "$1/$name" ]] || die "$name was not linked in $1"
    [[ "$(readlink "$1/$name")" == "${dir%/}" ]] || die "$name links to the wrong place in $1"
    [[ -f "$1/$name/SKILL.md" ]] || die "$name link in $1 does not resolve to a SKILL.md"
  done
}

# 1. claude, then a second run that changes nothing.
h="$tmp/one"; mkdir "$h"
first="$(install "$h" claude)"
assert_linked "$h/.claude/skills"
second="$(install "$h" claude)"
[[ "$(grep -c 'already linked' <<<"$second")" == "$count" ]] || die "second run did not report 'already linked' for all $count skills"
grep -q 'linked  ' <<<"$first" || die "first run linked nothing"

# 2. all: every supported harness gets every skill; muse is not in 'all'.
h="$tmp/all"; mkdir "$h"
install "$h" all >/dev/null
for d in .claude/skills .agents/skills .gemini/skills .gemini/config/skills .cursor/skills \
         .config/devin/skills .config/opencode/skills .pi/agent/skills .qwen/skills .kimi-code/skills; do
  assert_linked "$h/$d"
done

# 3. Two harnesses whose skills directories are both links to one shared directory: linked once.
h="$tmp/shared"; mkdir -p "$h/shared" "$h/.claude" "$h/.agents"
ln -s "$h/shared" "$h/.claude/skills"
ln -s "$h/shared" "$h/.agents/skills"
out="$(install "$h" claude codex)"
assert_linked "$h/shared"
grep -q 'same directory as claude' <<<"$out" || die "shared directory was not detected as one"

# 4. The whole skills directory is a link to this repo's skills/: nothing is added to the repo.
h="$tmp/whole"; mkdir -p "$h/.claude"
ln -s "$repo/skills" "$h/.claude/skills"
before="$(ls "$repo/skills")"
out="$(install "$h" claude)"
[[ "$(grep -c 'already linked' <<<"$out")" == "$count" ]] || die "whole-directory link was not reported as already linked"
[[ "$(ls "$repo/skills")" == "$before" ]] || die "install wrote into the repo's skills/"

# 5. A conflicting path is reported, the rest still link, and the exit status says so.
h="$tmp/conflict"; mkdir -p "$h/.claude/skills" "$h/elsewhere"
ln -s "$h/elsewhere" "$h/.claude/skills/play-caller"
status=0
out="$(install "$h" claude 2>&1)" || status=$?
[[ "$status" != 0 ]] || die "a conflicting link did not fail the run"
grep -q 'SKIP    play-caller' <<<"$out" || die "conflict was not reported"
[[ -L "$h/.claude/skills/running-a-play" ]] || die "other skills were not linked past the conflict"

# 7. A link into this repo whose skill no longer exists is removed; nothing else is touched.
h="$tmp/stale"; mkdir -p "$h/.claude/skills" "$h/elsewhere"
ln -s "$repo/skills/renamed-away" "$h/.claude/skills/renamed-away"      # stale: ours, target gone
ln -s "$h/gone" "$h/.claude/skills/someone-elses"                       # dangling, not ours
ln -s "$h/elsewhere" "$h/.claude/skills/live-other"                     # live, not ours
out="$(install "$h" claude)"
[[ ! -L "$h/.claude/skills/renamed-away" ]] || die "stale link into this repo was not removed"
grep -q 'removed renamed-away' <<<"$out" || die "stale link removal was not reported"
[[ -L "$h/.claude/skills/someone-elses" ]] || die "a dangling link that is not ours was removed"
[[ -L "$h/.claude/skills/live-other" ]] || die "a live link that is not ours was removed"
assert_linked "$h/.claude/skills"

# 6. muse and unknown names are refused.
for bad in muse nonesuch; do
  if install "$tmp/one" "$bad" >/dev/null 2>&1; then die "'$bad' was accepted"; fi
done

echo "install-check: ok"

#!/usr/bin/env bash
# install.sh claude, run against a throwaway HOME: links every skill, and a second run is a no-op.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

die() { echo "install-check: $*" >&2; exit 1; }

first="$(HOME="$tmp" bash "$repo/install.sh" claude)"
for dir in "$repo"/skills/*/; do
  name="$(basename "$dir")"
  [[ -L "$tmp/.claude/skills/$name" ]] || die "$name was not linked"
  [[ "$(readlink "$tmp/.claude/skills/$name")" == "${dir%/}" ]] || die "$name links to the wrong place"
  [[ -f "$tmp/.claude/skills/$name/SKILL.md" ]] || die "$name link does not resolve to a SKILL.md"
done

second="$(HOME="$tmp" bash "$repo/install.sh" claude)"
count="$(find "$repo/skills" -mindepth 1 -maxdepth 1 -type d | wc -l | tr -d ' ')"
[[ "$(grep -c 'already linked' <<<"$second")" == "$count" ]] || die "second run did not report 'already linked' for all $count skills"
grep -q 'linked  ' <<<"$first" || die "first run linked nothing"

echo "install-check: ok"

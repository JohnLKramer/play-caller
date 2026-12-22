#!/usr/bin/env bash
# Static checks on the skill text. Prints path:line: message per failure; exits 1 if any.
# Needs only bash, grep, awk and sed.
set -uo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo"

MAX_DESC=400
MAX_LINES=120
fails=0

fail() { echo "$1: $2"; fails=$((fails + 1)); }

# Known single-owner numbers: "regex|skill that owns it". Other SKILL.md files must point, not repeat.
PINS=(
  'Cap running chats at [0-9]+|play-caller'
  '>= ?(75|90)%|watching-usage'
)

# --- Frontmatter, sizes ---
for dir in skills/*/; do
  name="$(basename "$dir")"
  f="$dir""SKILL.md"
  [[ -f "$f" ]] || { fail "$dir" "missing SKILL.md"; continue; }

  [[ "$(sed -n 1p "$f")" == "---" ]] || fail "$f:1" "frontmatter must start with ---"
  fm="$(awk 'NR==1{next} /^---$/{exit} {print}' "$f")"
  fm_name="$(printf '%s\n' "$fm" | sed -n 's/^name: *//p')"
  desc="$(printf '%s\n' "$fm" | sed -n 's/^description: *//p')"

  [[ "$fm_name" == "$name" ]] || fail "$f:2" "name '$fm_name' must equal directory '$name'"
  [[ "$desc" == "Use when"* ]] || fail "$f:3" "description must start with 'Use when'"
  (( ${#desc} <= MAX_DESC )) || fail "$f:3" "description is ${#desc} chars, max $MAX_DESC"

  lines="$(wc -l < "$f" | tr -d ' ')"
  (( lines <= MAX_LINES )) || fail "$f" "$lines lines, max $MAX_LINES"
done

# --- Links: named files and skills exist ---
for f in skills/*/SKILL.md skills/*/*/*.md; do
  skill_dir="$(echo "$f" | cut -d/ -f1-2)"
  while IFS=: read -r ln ref; do
    ref="${ref//\`/}"
    if [[ -e "$skill_dir/$ref" ]]; then continue; fi
    # A path in another skill's text is valid only when the line says it is the play-caller skill's file.
    if [[ "$skill_dir" != "skills/play-caller" && -e "skills/play-caller/$ref" ]] \
       && sed -n "${ln}p" "$f" | grep -q '`play-caller` skill'; then continue; fi
    fail "$f:$ln" "path '$ref' does not exist under $skill_dir"
  done < <(grep -noE '`(reference|platforms)/[^` ]*`' "$f")

  while IFS=: read -r ln ref; do
    ref="${ref//\`/}"
    # Only hyphenated names that exactly match a known skill prefix are treated as skill references.
    case "$ref" in
      play-caller|writing-a-playbook|watching-usage|running-a-play|running-a-dispatch-loop|collating-process-feedback|briefing-a-player|migrating-a-playbook|substituting-a-player|substituting-a-qb|being-the-head-coach) ;;
      *) continue ;;
    esac
    [[ -d "skills/$ref" ]] || fail "$f:$ln" "skill '$ref' is not a directory under skills/"
  done < <(grep -noE '`[a-z]+(-[a-z]+)+`' "$f")
done

# Any backticked hyphenated name that looks like a skill reference but is unknown is caught here:
# a skill name mentioned with a REQUIRED SUB-SKILL marker must exist.
while IFS=: read -r f ln ref; do
  ref="$(echo "$ref" | sed -E 's/.*`([a-z-]+)`.*/\1/')"
  [[ -d "skills/$ref" ]] || fail "$f:$ln" "REQUIRED SUB-SKILL '$ref' is not a directory under skills/"
done < <(grep -nE 'SUB-SKILL:?\*\*? `[a-z-]+`' skills/*/SKILL.md | sed -E 's/^([^:]+):([0-9]+):(.*)$/\1:\2:\3/')

# --- Unbounded commands ---
while IFS=: read -r f ln text; do
  case "$text" in
    *"gh pr list"*) [[ "$text" == *"--limit"* ]] || fail "$f:$ln" "gh pr list needs --limit" ;;
  esac
  case "$text" in
    *"git log"*) [[ "$text" == *" -n"* || "$text" == *"--max-count"* || "$text" == *"-[0-9]"* ]] || fail "$f:$ln" "git log needs -n" ;;
  esac
  case "$text" in
    *"git diff"*) [[ "$text" == *"--stat"* || "$text" == *"--name-only"* || "$text" == *" -- "* ]] || fail "$f:$ln" "git diff needs --stat, --name-only or a path" ;;
  esac
done < <(grep -rnE 'gh pr list|git log|git diff' skills --include='*.md' | sed -E 's/^([^:]+):([0-9]+):(.*)$/\1:\2:\3/')

# --- Volatile text ---
while IFS=: read -r f ln _; do
  fail "$f:$ln" "volatile text (first drive, epic N, UUID, or dated Status line)"
done < <(grep -rniE 'first drive|epic [0-9]|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-|Status:.*(20[0-9]{2}-[0-9]{2}|[0-9]{1,2} (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec))' skills --include='*.md' | sed -E 's/^([^:]+):([0-9]+):(.*)$/\1:\2:\3/')

# --- Duplicated pins ---
for pin in "${PINS[@]}"; do
  re="${pin%|*}"; owner="${pin##*|}"
  while IFS=: read -r f ln _; do
    [[ "$f" == "skills/$owner/SKILL.md" ]] || fail "$f:$ln" "'$re' is owned by $owner; point to it instead of repeating"
  done < <(grep -nE "$re" skills/*/SKILL.md | sed -E 's/^([^:]+):([0-9]+):(.*)$/\1:\2:\3/')
done

# --- Operations are defined in the adapter and template ---
ops="$(grep -rhoE '\b[A-Z]+(_[A-Z]+)+\b' skills --include='*.md' | sort -u)"
for op in $ops; do
  for def in skills/play-caller/platforms/nimbalyst.md skills/play-caller/platforms/TEMPLATE.md; do
    grep -qE "^\| $op( |$)" "$def" || fail "$def" "operation $op is used in skills but has no row"
  done
done

if (( fails > 0 )); then
  echo "lint: $fails failure(s)"
  exit 1
fi
echo "lint: ok"

#!/usr/bin/env bash
# Words in each unit of skill text that loads into an agent's context, checked against
# tests/word-budget.txt. A skill loaded only now and then is not budgeted here; lint caps its size.
# With a base ref, also prints each unit's size there, for the PR description.
# Usage: tests/words.sh [base-ref]
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo"
base="${1:-}"

# words <ref or empty> <file...>: word count of the files at a ref (empty = working tree); missing files count 0.
words() {
  local ref="$1"; shift
  local n=0 f
  for f in "$@"; do
    if [[ "$f" == descriptions ]]; then
      if [[ -z "$ref" ]]; then
        n=$((n + $(for s in skills/*/SKILL.md; do sed -n 's/^description: //p' "$s"; done | wc -w)))
      else
        n=$((n + $(for s in $(git ls-tree --name-only "$ref" skills/ | sed 's#$#/SKILL.md#'); do
          git show "$ref:$s" 2>/dev/null | sed -n 's/^description: //p'; done | wc -w)))
      fi
    elif [[ -z "$ref" ]]; then
      [[ -f "skills/$f" ]] || { echo "words: $f is in tests/word-budget.txt but does not exist" >&2; exit 1; }
      n=$((n + $(wc -w < "skills/$f")))
    else
      n=$((n + $(git show "$ref:skills/$f" 2>/dev/null | wc -w)))
    fi
  done
  echo "$n"
}

fails=0
while read -r unit ceiling files; do
  [[ -z "$unit" || "$unit" == \#* ]] && continue
  # shellcheck disable=SC2086
  now="$(words "" $files)"
  line="$(printf '%-13s %5d / %5d' "$unit" "$now" "$ceiling")"
  if [[ -n "$base" ]]; then
    # shellcheck disable=SC2086
    line="$line   (base $base: $(words "$base" $files))"
  fi
  echo "$line"
  if (( now > ceiling )); then
    echo "words: $unit is $now words, over its ceiling of $ceiling. Cut it, or raise the ceiling in tests/word-budget.txt and say why in the PR." >&2
    fails=$((fails + 1))
  fi
done < tests/word-budget.txt

total=0
while IFS= read -r f; do total=$((total + $(wc -w < "$f"))); done < <(find skills -name '*.md')
printf '%-13s %5d   (all skill text; not budgeted, never loaded at once)\n' total "$total"

(( fails == 0 )) || exit 1
echo "words: ok"

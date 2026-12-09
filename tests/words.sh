#!/usr/bin/env bash
# Words per skill file and in total. With a base ref, fails if the total grew more than 5%.
# Usage: tests/words.sh [base-ref]
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo"

total=0
while IFS= read -r f; do
  n="$(wc -w < "$f" | tr -d ' ')"
  printf '%6d  %s\n' "$n" "$f"
  total=$((total + n))
done < <(find skills -name '*.md' | sort)
printf '%6d  total\n' "$total"

base="${1:-}"
[[ -n "$base" ]] || exit 0

base_total=0
while IFS= read -r f; do
  n="$(git show "$base:$f" | wc -w | tr -d ' ')"
  base_total=$((base_total + n))
done < <(git ls-tree -r --name-only "$base" skills | grep '\.md$')

limit=$((base_total + base_total / 20))
echo "base $base: $base_total words, limit $limit"
if (( total > limit )); then
  echo "words: total grew from $base_total to $total (over 5%). State the reason in the PR and raise the budget deliberately." >&2
  exit 1
fi
echo "words: ok"

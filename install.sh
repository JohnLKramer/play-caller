#!/usr/bin/env bash
# Symlink every skill under skills/ into a harness's user-level skills directory.
# Usage: ./install.sh <harness>      (supported: claude)
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

die() { echo "error: $*" >&2; exit 1; }

harness="${1:-}"
[[ -n "$harness" ]] || die "usage: $0 <harness>   (supported: claude)"

case "$harness" in
  claude) target_dir="$HOME/.claude/skills" ;;
  *) die "unsupported harness '$harness' (supported: claude)" ;;
esac

mkdir -p "$target_dir"

for skill in "$repo"/skills/*/; do
  name="$(basename "$skill")"
  src="${skill%/}"
  dest="$target_dir/$name"

  if [[ -L "$dest" ]]; then
    [[ "$(readlink "$dest")" == "$src" ]] && { echo "ok      $name (already linked)"; continue; }
    die "$dest is a symlink to $(readlink "$dest"), not $src; remove it and re-run"
  fi
  [[ ! -e "$dest" ]] || die "$dest exists and is not a symlink; remove it and re-run"

  ln -s "$src" "$dest"
  echo "linked  $name -> $dest"
done

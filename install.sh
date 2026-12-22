#!/usr/bin/env bash
# Symlink every skill under skills/ into each named harness's user-level skills directory.
# Usage: ./install.sh <harness>...   or   ./install.sh all
# Safe to re-run, and safe when a skills directory is itself a symlink to a shared one.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Harnesses `all` installs for. Each dir comes from that harness's own docs, except where noted.
HARNESSES=(claude codex gemini antigravity cursor devin opencode pi qwen kimi)

die() { echo "error: $*" >&2; exit 1; }

usage() {
  die "usage: $0 <harness>... | all
  harnesses: ${HARNESSES[*]} agents
  agents = ~/.agents/skills, the cross-tool directory Codex, Gemini CLI, Pi, OpenCode and Kimi also read"
}

skills_dir() {
  local cfg="${XDG_CONFIG_HOME:-$HOME/.config}"
  case "$1" in
    claude)      echo "$HOME/.claude/skills" ;;
    # Unverified: Codex's docs disagree (~/.agents/skills vs ~/.codex/skills). Other tools' docs confirm ~/.agents/skills.
    codex|agents) echo "$HOME/.agents/skills" ;;
    gemini)      echo "$HOME/.gemini/skills" ;;
    antigravity) echo "$HOME/.gemini/config/skills" ;;   # older builds: ~/.gemini/antigravity/skills
    # Unverified: Cursor's docs confirm .cursor/skills per project; the home-level path is from a community catalog.
    cursor)      echo "$HOME/.cursor/skills" ;;
    devin)       echo "$cfg/devin/skills" ;;
    opencode)    echo "$cfg/opencode/skills" ;;
    pi)          echo "$HOME/.pi/agent/skills" ;;
    qwen)        echo "$HOME/.qwen/skills" ;;
    kimi)        echo "${KIMI_CODE_HOME:-$HOME/.kimi-code}/skills" ;;   # older kimi-cli: ~/.kimi/skills
    muse)        die "muse: no documented user-level skills directory; install through 'muse skills' or 'muse plugins' instead" ;;
    *)           die "unsupported harness '$1' (supported: ${HARNESSES[*]} agents)" ;;
  esac
}

# Physical path of a directory, following every symlink; empty if it is not a directory.
physical() { (cd -P "$1" 2>/dev/null && pwd -P) || true; }

[[ $# -gt 0 ]] || usage
requested=("$@")
[[ "$1" == "all" ]] && requested=("${HARNESSES[@]}")

fails=0
seen_dirs=()   # physical dirs already handled this run, as "path=harness"

for harness in "${requested[@]}"; do
  target_dir="$(skills_dir "$harness")"
  mkdir -p "$target_dir"
  real_target="$(physical "$target_dir")"
  [[ -n "$real_target" ]] || die "$target_dir is not a directory"

  dup=""
  for entry in ${seen_dirs[@]+"${seen_dirs[@]}"}; do
    [[ "${entry%%=*}" == "$real_target" ]] && dup="${entry#*=}"
  done
  if [[ -n "$dup" ]]; then
    echo "== $harness: $target_dir is the same directory as $dup, skipped"
    continue
  fi
  seen_dirs+=("$real_target=$harness")

  echo "== $harness: $target_dir"
  for skill in "$repo"/skills/*/; do
    name="$(basename "$skill")"
    src="${skill%/}"
    dest="$target_dir/$name"

    if [[ -e "$dest" || -L "$dest" ]]; then
      # Already there: fine when it resolves to this repo's skill, however it got there
      # (our link, another link to the same place, or the whole directory being a link to skills/).
      if [[ "$(physical "$dest")" == "$(physical "$src")" ]]; then
        echo "ok      $name (already linked)"
      elif [[ -L "$dest" ]]; then
        echo "SKIP    $name: $dest is a symlink to $(readlink "$dest"), not $src" >&2
        fails=$((fails + 1))
      else
        echo "SKIP    $name: $dest exists and is not a symlink" >&2
        fails=$((fails + 1))
      fi
      continue
    fi

    ln -s "$src" "$dest"
    echo "linked  $name -> $dest"
  done

  # A skill renamed or deleted here leaves a dangling link behind. Remove only links that point into
  # this repo's skills/ and no longer resolve; any other link, live or dangling, is not ours.
  for entry in "$target_dir"/*; do
    [[ -L "$entry" && ! -e "$entry" ]] || continue
    case "$(readlink "$entry")" in
      "$repo"/skills/*) rm "$entry"; echo "removed $(basename "$entry") (stale link to a skill that no longer exists)" ;;
    esac
  done
done

if (( fails > 0 )); then
  echo "$fails skill(s) skipped; remove the conflicting path(s) and re-run" >&2
  exit 1
fi

#!/usr/bin/env bash
# Run every deterministic check. Usage: tests/run.sh [base-ref]   (base-ref enables the word budget)
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

bash "$here/lint.sh"
bash "$here/install-check.sh"
bash "$here/status-page-check.sh"
bash "$here/drive-check.sh"
bash "$here/words.sh" "$@"

#!/usr/bin/env bash
# Builds the bundle that deploy-v2.yml streams to the server. The workflow runs this script, and the
# bundle test runs the same command, so a wrong path or a missing file fails in CI, not at deploy time.
#   bash deploy/v2/bundle.sh <output.tgz>
# Exit: 0 done, 1 a file is missing, 2 wrong call.
set -euo pipefail

out="${1:-}"
[[ "$#" -eq 1 && -n "$out" ]] || { echo "bundle: usage: bundle.sh <output.tgz>" >&2; exit 2; }
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
files=(remote.sh preflight.sh postcheck.sh v1-names.txt)
for f in "${files[@]}"; do
  [[ -f "$here/$f" ]] || { echo "bundle: missing $here/$f" >&2; exit 1; }
done
tar -czf "$out" -C "$here" "${files[@]}"

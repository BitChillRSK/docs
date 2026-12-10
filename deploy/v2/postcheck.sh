#!/usr/bin/env bash
# V2 postcheck (check 9) for docs: wait until the started container is healthy.
# Usage: postcheck.sh --container <name> [--timeout <seconds>]
# Output: postcheck[n] <name>: ok|FAIL <detail>, then "postcheck: PASS" or "postcheck: FAIL".
# Exit: 0 pass, 1 a check failed, 2 wrong call.
set -euo pipefail

container='' timeout_seconds=180
while [[ $# -gt 0 ]]; do
  case "$1" in
    --container) container="${2:-}"; shift 2 ;;
    --timeout) timeout_seconds="${2:-}"; shift 2 ;;
    *) echo "postcheck: wrong call: unknown argument $1" >&2; exit 2 ;;
  esac
done
[[ -n "$container" ]] || { echo "postcheck: wrong call: --container is required" >&2; exit 2; }
[[ "$timeout_seconds" =~ ^[0-9]+$ ]] || { echo "postcheck: wrong call: --timeout must be a number" >&2; exit 2; }

elapsed=0
while true; do
  status="$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "$container" 2>/dev/null || echo missing)"
  if [[ "$status" == "healthy" ]]; then
    echo "postcheck[9] health: ok $container is healthy"
    echo "postcheck: PASS"
    exit 0
  fi
  if [[ "$status" != "starting" || "$elapsed" -ge "$timeout_seconds" ]]; then
    echo "postcheck[9] health: FAIL $container is $status"
    docker logs --no-color --tail=200 "$container" >&2 || true
    echo "postcheck: FAIL"
    exit 1
  fi
  sleep 5
  elapsed=$((elapsed + 5))
done

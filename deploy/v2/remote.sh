#!/usr/bin/env bash
# Runs on the V2 server. deploy-v2.yml sends this file over SSH:
#   ssh ... bash -s -- <sha> <mode> < deploy/v2/remote.sh
# check: fetch, detached checkout of <sha>, preflight checks 1 to 8, build images. Starts and stops nothing.
# start: the same, then `up -d` and a health wait.
set -euo pipefail

REPO=docs
BASE=/home/bitchill/v2
DIR="$BASE/$REPO"
PROJECT=docs-v2
CONTAINER=docs-app-v2

sha="${1:-}"
mode="${2:-}"
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "sha must be a full 40-character lowercase commit" >&2; exit 2; }
[[ "$mode" == "check" || "$mode" == "start" ]] || { echo "mode must be check or start" >&2; exit 2; }

# Process variables must not override the V2 .env.
for v in API_URL RPC_URL RELAUNCH_DEPLOYMENT_ID VITE_RPC_URL RELAUNCH_BTC_ORACLE_ADDRESS \
  V2_TRAEFIK_ENABLE V2_PUBLIC_HOST V2_IMAGE_TAG \
  V2_CUTOVER_HOSTNAME_OK COMPOSE_PROJECT_NAME COMPOSE_FILE; do
  unset "$v" || true
done

real_dir="$(cd "$DIR" 2>/dev/null && pwd -P)" || { echo "Missing $DIR. Run the V2 provisioning script first." >&2; exit 1; }
if [[ "$real_dir" != "$BASE/$REPO" ]]; then
  echo "Refusing: $real_dir is not $BASE/$REPO" >&2
  exit 1
fi
cd "$real_dir"
[[ "$(git rev-parse --show-toplevel)" == "$real_dir" ]] || { echo "Refusing: $real_dir is not a git checkout root" >&2; exit 1; }

if [[ -n "$(git status --porcelain)" ]]; then
  echo "Refusing: the V2 checkout has local changes. Fix it by hand." >&2
  git status --short >&2
  exit 1
fi

git fetch --prune --tags origin
git cat-file -e "${sha}^{commit}" || { echo "Commit $sha is not in the checkout after fetch" >&2; exit 1; }
git checkout --detach "$sha"
[[ "$(git rev-parse HEAD)" == "$sha" ]] || { echo "HEAD does not equal $sha" >&2; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "Tree is not clean after checkout" >&2; exit 1; }

[[ -f deploy/v2/preflight.sh ]] || { echo "Commit $sha has no deploy/v2/preflight.sh. It is not a V2 deployable commit." >&2; exit 1; }
echo "== Preflight (checks 1 to 8)"
bash deploy/v2/preflight.sh --sha "$sha" --dir "$real_dir" --project "$PROJECT" --env-file "$real_dir/.env"

export V2_IMAGE_TAG="${sha:0:12}"
compose() { docker compose -p "$PROJECT" --env-file "$real_dir/.env" "$@"; }

echo "== Build ($PROJECT, image tag $V2_IMAGE_TAG)"
compose build

if [[ "$mode" == "check" ]]; then
  echo "Mode check: nothing was started or stopped."
  exit 0
fi

echo "== Start"
compose up -d --no-build

timeout_seconds=180
interval_seconds=5
elapsed=0
while true; do
  status="$(docker inspect --format='{{if .State.Health}}{{.State.Health.Status}}{{else}}no-healthcheck{{end}}' "$CONTAINER" 2>/dev/null || echo missing)"
  echo "[$CONTAINER] health: $status"
  [[ "$status" == "healthy" ]] && break
  if [[ "$status" != "starting" || "$elapsed" -ge "$timeout_seconds" ]]; then
    echo "Start failed: $CONTAINER is $status" >&2
    docker logs --no-color --tail=200 "$CONTAINER" >&2 || true
    exit 1
  fi
  sleep "$interval_seconds"
  elapsed=$((elapsed + interval_seconds))
done

compose ps
echo "Started $REPO at $sha."

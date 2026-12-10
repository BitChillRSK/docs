#!/usr/bin/env bash
# Runs on the V2 server. deploy-v2.yml streams this file, preflight.sh, postcheck.sh and
# v1-names.txt from the workflow checkout (never from the commit that is deployed):
#   remote.sh <sha> <mode>
# check: fetch, build in a temporary worktree, tag the image check-<sha12>. Nothing that production runs changes.
# start: detached checkout of <sha> in the live directory, build, `up -d`, postcheck, then tag :live.
set -euo pipefail

REPO=docs
BASE=/home/bitchill/v2
LIVE="$BASE/$REPO"
PROJECT=docs-v2
CONTAINER=docs-app-v2
IMAGE=bitchill-docs-v2

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
sha="${1:-}"
mode="${2:-}"
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "sha must be a full 40-character lowercase commit" >&2; exit 2; }
[[ "$mode" == "check" || "$mode" == "start" ]] || { echo "mode must be check or start" >&2; exit 2; }
sha12="${sha:0:12}"

# Run a command with a clean environment: only PATH, HOME and DOCKER_* survive.
clean() {
  local a=("PATH=$PATH" "HOME=${HOME:-/}") k
  for k in $(compgen -e); do case "$k" in DOCKER_*) a+=("$k=${!k}") ;; esac; done
  env -i "${a[@]}" "$@"
}

real_live="$(cd "$LIVE" 2>/dev/null && pwd -P)" || { echo "Missing $LIVE. Run the V2 provisioning script first." >&2; exit 1; }
[[ "$real_live" == "$LIVE" ]] || { echo "Refusing: $real_live is not $LIVE" >&2; exit 1; }
cd "$LIVE"
[[ "$(git rev-parse --show-toplevel)" == "$LIVE" ]] || { echo "Refusing: $LIVE is not a git checkout root" >&2; exit 1; }
[[ -z "$(git status --porcelain)" ]] || { echo "Refusing: the V2 checkout has local changes. Fix it by hand." >&2; git status --short >&2; exit 1; }

git fetch --prune --tags origin
git cat-file -e "${sha}^{commit}" || { echo "Commit $sha is not in the checkout after fetch" >&2; exit 1; }
git merge-base --is-ancestor "$sha" origin/main || { echo "Refusing: $sha is not on origin/main" >&2; exit 1; }

wt=''
cleanup() {
  if [[ -n "$wt" ]]; then
    git -C "$LIVE" worktree remove --force "$wt" >/dev/null 2>&1 || rm -rf "$wt"
    git -C "$LIVE" worktree prune >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

if [[ "$mode" == "check" ]]; then
  mkdir -p "$BASE/.check"
  wt="$BASE/.check/$REPO-$sha12-$$"
  git worktree add --detach "$wt" "$sha" >/dev/null
  code_dir="$wt"
  tag="check-$sha12"
else
  git checkout --detach "$sha"
  [[ "$(git rev-parse HEAD)" == "$sha" ]] || { echo "HEAD does not equal $sha" >&2; exit 1; }
  code_dir="$LIVE"
  tag="$sha12"
fi

echo "== Preflight (checks 1 to 8)"
clean bash "$here/preflight.sh" --sha "$sha" --code-dir "$code_dir" --live-dir "$LIVE" \
  --project "$PROJECT" --image-tag "$tag" --env-file "$LIVE/.env" --names-file "$here/v1-names.txt"

compose() { clean V2_IMAGE_TAG="$tag" docker compose -f "$code_dir/docker-compose.v2.yaml" -p "$PROJECT" --env-file "$LIVE/.env" "$@"; }

echo "== Build ($PROJECT, image tag $tag)"
compose build

if [[ "$mode" == "check" ]]; then
  echo "Mode check: nothing that production runs was changed."
  exit 0
fi

echo "== Start"
compose up -d --no-build
echo "== Postcheck (check 9)"
bash "$here/postcheck.sh" --container "$CONTAINER"
docker tag "$IMAGE:$sha12" "$IMAGE:live"
compose ps
echo "Started $REPO at $sha."

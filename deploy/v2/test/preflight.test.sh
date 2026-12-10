#!/usr/bin/env bash
# Tests for deploy/v2/preflight.sh. Needs bash, git, jq and `docker compose` (no daemon).
# shellcheck disable=SC2015,SC2016  # pass and nok never fail; some greps match literal text

# Shows that each applicable check fails with V1 values, and that valid V2 values pass.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd "$here/../../.." && pwd -P)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

export V2_BASE_DIR="$tmp/v2"
live="$V2_BASE_DIR/docs"
mkdir -p "$live"
cp "$repo_root/docker-compose.v2.yaml" "$repo_root/.gitignore" "$live/"
git -C "$live" init -q
git -C "$live" -c user.name=t -c user.email=t@example.invalid add -A
git -C "$live" -c user.name=t -c user.email=t@example.invalid commit -q -m fixture
git -C "$live" checkout -q --detach
sha="$(git -C "$live" rev-parse HEAD)"

# The V2 .env stays untracked and is NOT hidden by a test trick: the repository .gitignore must cover it.
write_env() {
  cat > "$live/.env" <<ENV
V2_TRAEFIK_ENABLE=${TRAEFIK-false}
V2_PUBLIC_HOST=${HOST-}
V2_CUTOVER_HOSTNAME_OK=${CUTOVER-}
${EXTRA-}
ENV
}

passed=0
failed=0
pass() { echo "ok      $1"; passed=$((passed + 1)); }
nok() { echo "NOT OK  $1"; failed=$((failed + 1)); }
run() { bash "$repo_root/deploy/v2/preflight.sh" "$@" 2>&1; }
expect_fail() { # name, check number, args...
  local name="$1" num="$2" out rc=0; shift 2
  out="$(run "$@")" || rc=$?
  if [[ "$rc" -ne 1 ]]; then nok "$name: exit $rc, expected 1"; return; fi
  if grep -q "^preflight\[$num\] .*: FAIL" <<<"$out" && [[ "$(tail -1 <<<"$out")" == "preflight: FAIL" ]]; then pass "$name (check $num fails)"
  else nok "$name: no FAIL line for check $num"; echo "$out"; fi
}
expect_wrong_call() {
  local name="$1" rc=0; shift
  run "$@" >/dev/null || rc=$?
  if [[ "$rc" -eq 2 ]]; then pass "$name (exit 2)"; else nok "$name: exit $rc, expected 2"; fi
}
good=(--sha "$sha" --code-dir "$live" --live-dir "$live" --project docs-v2)

# The repository keeps .env out of git and out of images.
if (cd "$live" && git check-ignore -q .env) && grep -qx '.env' "$repo_root/.dockerignore"; then pass ".env is in .gitignore and .dockerignore"; else nok ".env must be in .gitignore and .dockerignore"; fi

write_env
out="$(run "${good[@]}")" && [[ "$(tail -1 <<<"$out")" == "preflight: PASS" ]] && pass "valid V2 values pass with an untracked .env" || { nok "valid V2 values must pass"; echo "$out"; }

# Check mode: the code is a separate worktree, the live checkout is not the code directory.
git -C "$live" worktree add -q --detach "$tmp/wt" "$sha"
if run --sha "$sha" --code-dir "$tmp/wt" --live-dir "$live" --project docs-v2 >/dev/null; then pass "a check worktree as code directory passes"; else nok "a check worktree must pass"; fi
git -C "$live" worktree remove --force "$tmp/wt"

# Check 2: a volume without the V2 label.
cat > "$tmp/unlabelled.yaml" <<'YAML'
name: docs-v2
services:
  docs-app-v2:
    container_name: docs-app-v2
    image: bitchill-docs-v2:x
    networks: [bitchill-v2-network]
    volumes: [data-v2:/data]
volumes:
  data-v2:
    name: data-v2
networks:
  bitchill-v2-network:
    external: true
YAML
expect_fail "unlabelled volume" 2 "${good[@]}" --compose-file "$tmp/unlabelled.yaml"

# Check 3: V1 names, project, directory, COMPOSE_* keys, hostnames.
expect_fail "V1 compose names" 3 "${good[@]}" --compose-file "$here/v1-compose.yaml"
expect_fail "V1 project" 3 --sha "$sha" --code-dir "$live" --live-dir "$live" --project docs
expect_wrong_call "implicit project" --sha "$sha" --code-dir "$live" --live-dir "$live" --project ""
mkdir -p "$tmp/other/docs"
expect_fail "directory outside V2 base" 3 --sha "$sha" --code-dir "$live" --live-dir "$tmp/other/docs" --project docs-v2 --env-file "$live/.env"
EXTRA='COMPOSE_FILE=docker-compose.yaml' write_env; expect_fail "COMPOSE_FILE in .env" 3 "${good[@]}"
TRAEFIK=true HOST=dca.bitchill.app write_env; expect_fail "V1 hostname with Traefik on" 3 "${good[@]}"
TRAEFIK=true HOST='DCA.Bitchill.App.' write_env; expect_fail "V1 hostname, upper case, trailing dot" 3 "${good[@]}"
TRAEFIK=true HOST='' write_env; expect_fail "Traefik on without host" 3 "${good[@]}"
TRAEFIK=true HOST=dca.bitchill.app CUTOVER=yes write_env
out="$(run "${good[@]}")" && grep -q "WARNING: V2_CUTOVER_HOSTNAME_OK=yes" <<<"$out" && pass "cutover override passes and prints a warning" || { nok "cutover override"; echo "$out"; }
TRAEFIK=true HOST=rehearsal.example.invalid write_env
run "${good[@]}" >/dev/null && pass "Traefik on with a V2 host passes" || nok "Traefik on with a V2 host"

# Check 8: code. Input validation exits 2; a wrong commit exits 1.
write_env
expect_fail "wrong commit" 8 --sha 0000000000000000000000000000000000000000 --code-dir "$live" --live-dir "$live" --project docs-v2
expect_wrong_call "short sha" --sha "${sha:0:12}" --code-dir "$live" --live-dir "$live" --project docs-v2
echo dirty > "$live/untracked.txt"
expect_fail "dirty tree" 8 "${good[@]}"
rm "$live/untracked.txt"

# The V1 compose file is not the V2 file, and the V2 file is the one that is rendered.
if [[ -f "$repo_root/docker-compose.v2.yaml" ]] && ! grep -q 'bitchill-network:' "$repo_root/docker-compose.v2.yaml"; then pass "docker-compose.v2.yaml uses no V1 network"; else nok "docker-compose.v2.yaml must not use bitchill-network"; fi

# Static rules for the workflow and the server script.
wf="$repo_root/.github/workflows/deploy-v2.yml"
rs="$repo_root/deploy/v2/remote.sh"
if ! grep -qE '^  (push|pull_request|schedule):' "$wf" && grep -q 'refs/heads/main' "$wf" && ! grep -q 'ssh-keyscan' "$wf" \
  && grep -q 'V2_SSH_KNOWN_HOSTS' "$wf" && grep -q 'StrictHostKeyChecking=yes' "$wf" && ! grep -qE 'uses: [^ ]+@v[0-9]' "$wf"; then
  pass "workflow: dispatch only, main only, pinned host key, pinned actions"
else nok "workflow rules"; fi
if grep -q 'env -i' "$rs" && grep -q -- '-f "$code_dir/docker-compose.v2.yaml"' "$rs" && grep -q 'merge-base --is-ancestor' "$rs" \
  && grep -q 'worktree add' "$rs" && ! grep -q 'stash' "$rs"; then
  pass "remote.sh: clean environment, explicit V2 file, sha on main, check in a worktree"
else nok "remote.sh rules"; fi

echo "Checks 1, 4, 5, 6 and 7 do not apply to docs (reported as skip)."
echo "$passed passed, $failed failed"
[[ "$failed" -eq 0 ]]

#!/usr/bin/env bash
# Tests for deploy/v2/preflight.sh. Needs bash, git, jq and `docker compose` (no daemon).
# Shows that each applicable check fails with V1 values, and that valid V2 values pass.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
repo_root="$(cd "$here/../../.." && pwd -P)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

export V2_BASE_DIR="$tmp/v2"
target="$V2_BASE_DIR/docs"
mkdir -p "$target"
cp "$repo_root/docker-compose.yaml" "$target/"
git -C "$target" init -q
git -C "$target" -c user.name=t -c user.email=t@example.invalid add -A
git -C "$target" -c user.name=t -c user.email=t@example.invalid commit -q -m fixture
git -C "$target" checkout -q --detach
sha="$(git -C "$target" rev-parse HEAD)"

write_env() {
  cat > "$target/.env" <<ENV
V2_TRAEFIK_ENABLE=${TRAEFIK-false}
V2_PUBLIC_HOST=${HOST-}
V2_CUTOVER_HOSTNAME_OK=${CUTOVER-}
ENV
}
printf '.env\n' >> "$target/.git/info/exclude"

passed=0
failed=0
run() { bash "$repo_root/deploy/v2/preflight.sh" "$@" 2>&1; }
expect_fail() { # name, check number, args...
  local name="$1" num="$2"; shift 2
  local out
  if out="$(run "$@")"; then echo "NOT OK  $name: preflight passed but must fail"; failed=$((failed + 1)); return; fi
  if grep -q "^FAIL check $num:" <<<"$out"; then echo "ok      $name (check $num fails)"; passed=$((passed + 1))
  else echo "NOT OK  $name: no FAIL for check $num"; echo "$out"; failed=$((failed + 1)); fi
}
expect_pass() {
  local out
  if out="$(run "$@")"; then echo "ok      valid V2 values pass"; passed=$((passed + 1))
  else echo "NOT OK  valid V2 values must pass"; echo "$out"; failed=$((failed + 1)); fi
}
good=(--sha "$sha" --dir "$target" --project docs-v2)

write_env; expect_pass "${good[@]}"

# Check 2: a volume without the V2 label.
cat > "$tmp/unlabelled.yaml" <<'YAML'
name: docs-v2
services:
  docs-app-v2:
    container_name: docs-app-v2
    image: bitchill-frontend-v2:x
    networks: [bitchill-v2-network]
    volumes: [data-v2:/data]
volumes:
  data-v2:
    name: data-v2
networks:
  bitchill-v2-network:
    external: true
YAML
write_env; expect_fail "unlabelled volume" 2 "${good[@]}" --compose-file "$tmp/unlabelled.yaml"

# Check 3: V1 names, V1 network, V1 router; project; directory.
write_env; expect_fail "V1 compose names" 3 "${good[@]}" --compose-file "$here/v1-compose.yaml"
write_env; expect_fail "project without -v2" 3 --sha "$sha" --dir "$target" --project docs
write_env; expect_fail "implicit project" 3 --sha "$sha" --dir "$target" --project ""
mkdir -p "$tmp/other/docs"
write_env; expect_fail "directory outside V2 base" 3 --sha "$sha" --dir "$tmp/other/docs" --project docs-v2 --env-file "$target/.env"
TRAEFIK=true HOST=docs.bitchill.app write_env; expect_fail "V1 hostname with Traefik on" 3 "${good[@]}"
TRAEFIK=true HOST='' write_env; expect_fail "Traefik on without host" 3 "${good[@]}"

# Check 8: code.
write_env; expect_fail "wrong commit" 8 --sha 0000000000000000000000000000000000000000 --dir "$target" --project docs-v2
echo dirty > "$target/untracked.txt"
write_env; expect_fail "dirty tree" 8 "${good[@]}"
rm "$target/untracked.txt"

# Traefik on with a V2 host passes only with an allowed host.
TRAEFIK=true HOST=rehearsal.example.invalid write_env
if run "${good[@]}" >/dev/null; then echo "ok      Traefik on with a V2 host passes"; passed=$((passed + 1)); else echo "NOT OK  Traefik on with a V2 host"; failed=$((failed + 1)); fi

echo "Checks 1, 4, 5, 6, 7 do not apply to docs (reported as n/a)."
echo "$passed passed, $failed failed"
[[ "$failed" -eq 0 ]]

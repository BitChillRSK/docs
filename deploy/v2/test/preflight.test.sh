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
sha12="${sha:0:12}"
tag="check-$sha12"
good=(--sha "$sha" --code-dir "$live" --live-dir "$live" --project docs-v2 --image-tag "$tag")

# The repository keeps .env out of git and out of images.
if (cd "$live" && git check-ignore -q .env) && grep -qx '.env' "$repo_root/.dockerignore"; then pass ".env is in .gitignore and .dockerignore"; else nok ".env must be in .gitignore and .dockerignore"; fi

write_env
out="$(run "${good[@]}")" && [[ "$(tail -1 <<<"$out")" == "preflight: PASS" ]] && pass "valid V2 values pass with an untracked .env" || { nok "valid V2 values must pass"; echo "$out"; }

# Check mode: the code is a separate worktree, the live checkout is not the code directory.
git -C "$live" worktree add -q --detach "$tmp/wt" "$sha"
if run --sha "$sha" --code-dir "$tmp/wt" --live-dir "$live" --project docs-v2 --image-tag "$tag" >/dev/null; then pass "a check worktree as code directory passes"; else nok "a check worktree must pass"; fi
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
expect_fail "V1 project" 3 --sha "$sha" --code-dir "$live" --live-dir "$live" --project docs --image-tag "$tag"
expect_wrong_call "implicit project" --sha "$sha" --code-dir "$live" --live-dir "$live" --project "" --image-tag "$tag"
mkdir -p "$tmp/other/docs"
expect_fail "directory outside V2 base" 3 --sha "$sha" --code-dir "$live" --live-dir "$tmp/other/docs" --project docs-v2 --image-tag "$tag" --env-file "$live/.env"
EXTRA='COMPOSE_FILE=docker-compose.yaml' write_env; expect_fail "COMPOSE_FILE in .env" 3 "${good[@]}"
EXTRA='COMPOSE_FILE: docker-compose.yaml' write_env; expect_fail "COMPOSE_FILE in .env, colon syntax" 3 "${good[@]}"
EXTRA='COMPOSE_PROFILES : prod' write_env; expect_fail "COMPOSE_PROFILES in .env, space before the colon" 3 "${good[@]}"
TRAEFIK=false HOST=dca.bitchill.app EXTRA='V2_TRAEFIK_ENABLE: true' write_env; expect_fail "V1 hostname, Traefik switched on by a colon-syntax line" 3 "${good[@]}"
EXTRA='X="a" API_URL=http://data-api:3000' write_env; expect_fail "text after a closing quote cannot hide API_URL from the preflight" 3 "${good[@]}"
EXTRA="X='a' COMPOSE_PROFILES: ops" write_env; expect_fail "text after a closing quote cannot hide a COMPOSE_* key" 3 "${good[@]}"
EXTRA=$'\xc2\xa0COMPOSE_PROFILES=ops' write_env; expect_fail "a non-breaking space cannot hide a COMPOSE_* key" 3 "${good[@]}"
EXTRA=$'\xef\xbb\xbfCOMPOSE_PROFILES=ops' write_env; expect_fail "a byte order mark cannot hide a COMPOSE_* key" 3 "${good[@]}"
EXTRA='ZNOTE=a$b' write_env; expect_fail "a $ outside single quotes is refused" 3 "${good[@]}"
EXTRA="ZNOTE='a\$b'" write_env; out="$(run "${good[@]}")" && [[ "$(tail -1 <<<"$out")" == "preflight: PASS" ]] && pass "a literal $ in single quotes is accepted" || { nok "a literal $ in single quotes must pass"; echo "$out"; }
EXTRA=$'ZNOTE=a\t#c' write_env; expect_fail "a tab before a # is refused" 3 "${good[@]}"
EXTRA='ZNOTE="a
b"' write_env; expect_fail "a multi-line quoted value is refused" 3 "${good[@]}"
TRAEFIK=true HOST=dca.bitchill.app write_env; expect_fail "V1 hostname with Traefik on" 3 "${good[@]}"
TRAEFIK=true HOST='DCA.Bitchill.App.' write_env; expect_fail "V1 hostname, upper case, trailing dot" 3 "${good[@]}"
TRAEFIK=true HOST='' write_env; expect_fail "Traefik on without host" 3 "${good[@]}"
TRAEFIK=true HOST=dca.bitchill.app CUTOVER=yes write_env
out="$(run "${good[@]}")" && grep -q "WARNING: V2_CUTOVER_HOSTNAME_OK=yes" <<<"$out" && pass "cutover override passes and prints a warning" || { nok "cutover override"; echo "$out"; }
TRAEFIK=true HOST=rehearsal.example.invalid write_env
run "${good[@]}" >/dev/null && pass "Traefik on with a V2 host passes" || nok "Traefik on with a V2 host"

write_env
# Image tag: only the tag that this run intends passes. The reviewer case: a hard-coded :live image
# with a check run must FAIL; so must another tag, a start tag in check, and another image name.
sed 's#image: bitchill-docs-v2:.*#image: bitchill-docs-v2:live#' "$repo_root/docker-compose.v2.yaml" > "$tmp/live-tag.yaml"
expect_fail "hard-coded :live image with a check tag" 3 "${good[@]}" --compose-file "$tmp/live-tag.yaml"
sed "s#image: bitchill-docs-v2:.*#image: bitchill-docs-v2:$sha12#" "$repo_root/docker-compose.v2.yaml" > "$tmp/start-tag.yaml"
expect_fail "a start tag rendered in a check run" 3 "${good[@]}" --compose-file "$tmp/start-tag.yaml"
sed 's#image: bitchill-docs-v2:.*#image: bitchill-docs-v2:latest#' "$repo_root/docker-compose.v2.yaml" > "$tmp/latest-tag.yaml"
expect_fail "hard-coded :latest image" 3 "${good[@]}" --compose-file "$tmp/latest-tag.yaml"
run --sha "$sha" --code-dir "$live" --live-dir "$live" --project docs-v2 --image-tag "$sha12" --compose-file "$tmp/start-tag.yaml" >/dev/null && pass "the start tag <sha12> passes in start" || nok "the start tag must pass in start"
expect_wrong_call "missing image tag" --sha "$sha" --code-dir "$live" --live-dir "$live" --project docs-v2
expect_wrong_call "image tag of another commit" --sha "$sha" --code-dir "$live" --live-dir "$live" --project docs-v2 --image-tag check-000000000000
expect_wrong_call "image tag :live" --sha "$sha" --code-dir "$live" --live-dir "$live" --project docs-v2 --image-tag live
if grep -q 'V2_IMAGE_TAG:?' "$repo_root/docker-compose.v2.yaml" && ! grep -qE 'V2_IMAGE_TAG:-' "$repo_root/docker-compose.v2.yaml"; then pass "docker-compose.v2.yaml requires V2_IMAGE_TAG, no default"; else nok "V2_IMAGE_TAG must be required"; fi

# Hostnames: backtick and quoted literals are parsed; any form that cannot be parsed fails.
host_file() { # name, rule
  sed "s#\(traefik.http.routers.[A-Za-z0-9-]*.rule=\).*\"#\1$2\"#" "$repo_root/docker-compose.v2.yaml" > "$tmp/$1.yaml"
}
host_file quoted 'Host(\\"rehearsal.example.invalid\\")'
run "${good[@]}" --compose-file "$tmp/quoted.yaml" >/dev/null && pass "a quoted host literal parses and passes" || nok "a quoted host literal must pass"
host_file v1q 'Host(\\"DCA.Bitchill.App.\\")'
expect_fail "V1 hostname, quoted, upper case, trailing dot" 3 "${good[@]}" --compose-file "$tmp/v1q.yaml"
host_file v1b 'Host(`dca.bitchill.app`, `rehearsal.example.invalid`)'
expect_fail "V1 hostname in a list" 3 "${good[@]}" --compose-file "$tmp/v1b.yaml"
host_file regexp 'HostRegexp(`{sub:[a-z]+}.bitchill.app`)'
expect_fail "HostRegexp cannot be parsed" 3 "${good[@]}" --compose-file "$tmp/regexp.yaml"
host_file bare 'Host(dca.bitchill.app)'
expect_fail "unquoted literal cannot be parsed" 3 "${good[@]}" --compose-file "$tmp/bare.yaml"
host_file legacy 'Host:dca.bitchill.app'
expect_fail "legacy Host: syntax cannot be parsed" 3 "${good[@]}" --compose-file "$tmp/legacy.yaml"
host_file sni 'Host(`rehearsal.example.invalid`) || HostSNI(`dca.bitchill.app`)'
expect_fail "HostSNI next to Host cannot be parsed" 3 "${good[@]}" --compose-file "$tmp/sni.yaml"

# A router with no rule, and a rule with no Host(), both fail. A service name does not.
awk '
  /traefik\.http\.routers\.[A-Za-z0-9-]*\.rule=/ { next }
  { print }
  /bitchill.autoheal=true/ {
    print "      - \"traefik.http.services.svc-v2.loadbalancer.server.port=8080\""
  }
' "$repo_root/docker-compose.v2.yaml" > "$tmp/norule.yaml"
out="$(run "${good[@]}" --compose-file "$tmp/norule.yaml" || true)"
if grep -q "^preflight\[3\] hostname: FAIL .*has no Host()" <<<"$out" && ! grep -q 'svc-v2' <<<"$out"; then
  pass "a router with no rule fails"
else
  nok "a router with no rule must fail"; echo "$out"
fi
host_file nohost 'PathPrefix(`/`)'
out="$(run "${good[@]}" --compose-file "$tmp/nohost.yaml" || true)"
if grep -q "^preflight\[3\] hostname: FAIL .*has no Host()" <<<"$out" && ! grep -q 'no router rule names a V1 hostname' <<<"$out"; then
  pass "a rule with no Host() fails"
else
  nok "a rule with no Host() must fail"; echo "$out"
fi

# Bundle: run the command that the workflow runs and check that every bundled file exists.
wf_cmd="$(grep -E '^[[:space:]]*bash deploy/v2/bundle\.sh bundle\.tgz' "$repo_root/.github/workflows/deploy-v2.yml" | sed 's/^[[:space:]]*//' | head -1)"
if [[ -n "$wf_cmd" ]]; then
  (cd "$repo_root" && eval "${wf_cmd/bundle.tgz/$tmp/bundle.tgz}") && pass "the workflow bundling command runs" || nok "the workflow bundling command failed"
  mkdir -p "$tmp/unpacked"; tar -xzf "$tmp/bundle.tgz" -C "$tmp/unpacked"
  missing=''
  for f in remote.sh preflight.sh postcheck.sh v1-names.txt; do [[ -s "$tmp/unpacked/$f" ]] || missing="$missing $f"; done
  # Everything remote.sh runs from its own directory must be in the bundle.
  # shellcheck disable=SC2013  # file names have no spaces
  for f in $(grep -oE '\$here/[A-Za-z0-9_.-]+' "$repo_root/deploy/v2/remote.sh" | sed 's#.*/##' | sort -u); do [[ -s "$tmp/unpacked/$f" ]] || missing="$missing $f"; done
  if [[ -z "$missing" ]]; then pass "bundle holds every file that remote.sh needs"; else nok "bundle is missing:$missing"; fi
else nok "the workflow does not run deploy/v2/bundle.sh bundle.tgz"; fi
rc=0; bash "$repo_root/deploy/v2/bundle.sh" >/dev/null 2>&1 || rc=$?
[[ "$rc" -eq 2 ]] && pass "bundle.sh without an argument (exit 2)" || nok "bundle.sh exit $rc, expected 2"
mkdir -p "$tmp/emptybundle"; cp "$repo_root/deploy/v2/bundle.sh" "$tmp/emptybundle/"
rc=0; bash "$tmp/emptybundle/bundle.sh" "$tmp/x.tgz" >/dev/null 2>&1 || rc=$?
[[ "$rc" -eq 1 ]] && pass "bundle.sh fails when a file is missing (exit 1)" || nok "bundle.sh with a missing file: exit $rc, expected 1"

# Check 8: commit. Input validation exits 2; a wrong commit exits 1.
write_env
expect_fail "wrong commit" 8 --sha 0000000000000000000000000000000000000000 --code-dir "$live" --live-dir "$live" --project docs-v2 --image-tag check-000000000000
expect_wrong_call "short sha" --sha "${sha:0:12}" --code-dir "$live" --live-dir "$live" --project docs-v2 --image-tag "$tag"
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

# :live is set only after the postcheck passes; the push-trigger comment names workflow_run.
pc="$(grep -n 'postcheck.sh" --container' "$rs" | tail -1 | cut -d: -f1)"; lv="$(grep -n ':live"' "$rs" | tail -1 | cut -d: -f1)"
if [[ -n "$pc" && -n "$lv" && "$pc" -lt "$lv" ]]; then pass "remote.sh: :live is tagged after the postcheck"; else nok "remote.sh: :live must come after the postcheck"; fi
if grep -q 'push trigger' "$wf" && grep -q 'workflow_run' "$wf"; then pass "workflow: the push-trigger comment names workflow_run"; else nok "workflow comment must mention workflow_run"; fi

echo "Checks 1, 4, 5, 6 and 7 do not apply to docs (reported as skip)."
echo "$passed passed, $failed failed"
[[ "$failed" -eq 0 ]]

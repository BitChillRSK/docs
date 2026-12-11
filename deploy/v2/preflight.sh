#!/usr/bin/env bash
# V2 preflight for docs: checks 1 to 8 of the V2 deploy plan.
# It reads files and asks Compose to render its configuration. It starts and stops nothing.
# deploy-v2.yml streams this file from the workflow checkout. The commit that is deployed never supplies it.
#
# Usage: preflight.sh --sha <40-hex> --code-dir <dir> --live-dir <dir> --project <name>
#                     --image-tag <tag> [--env-file <file>] [--compose-file <file>] [--names-file <file>]
#   image-tag the tag this run intends: check-<sha12> in check, <sha12> in start. Every rendered image tag must equal it.
#   code-dir  the tree that will be built (the live checkout, or a check worktree). HEAD must equal sha.
#   live-dir  the V2 install directory. It holds the V2 .env.
# Environment (tests only): V2_BASE_DIR, default /home/bitchill/v2
# Output: preflight[n] <name>: ok|FAIL|skip <detail>, then "preflight: PASS" or "preflight: FAIL".
# Exit: 0 pass, 1 a check failed, 2 wrong call.
#
# Checks 1 (database identity), 4 (API_SURFACE), 5 (API_URL), 6 (monitoring) and 7 (data-api host port) do not apply.
set -euo pipefail

REPO=docs
V2_NETWORK=bitchill-v2-network

sha='' code_dir='' live_dir='' project='' image_tag='' env_file='' compose_file='' names_file=''
while [[ $# -gt 0 ]]; do
  case "$1" in
    --sha) sha="${2:-}"; shift 2 ;;
    --code-dir) code_dir="${2:-}"; shift 2 ;;
    --live-dir) live_dir="${2:-}"; shift 2 ;;
    --project) project="${2:-}"; shift 2 ;;
    --image-tag) image_tag="${2:-}"; shift 2 ;;
    --env-file) env_file="${2:-}"; shift 2 ;;
    --compose-file) compose_file="${2:-}"; shift 2 ;;
    --names-file) names_file="${2:-}"; shift 2 ;;
    *) echo "preflight: wrong call: unknown argument $1" >&2; exit 2 ;;
  esac
done
[[ "$sha" =~ ^[0-9a-f]{40}$ ]] || { echo "preflight: wrong call: --sha must be a full 40-character lowercase commit" >&2; exit 2; }
[[ -n "$code_dir" && -n "$live_dir" && -n "$project" ]] || { echo "preflight: wrong call: --code-dir, --live-dir and --project are required" >&2; exit 2; }
[[ "$image_tag" =~ ^(check-)?[0-9a-f]{12}$ ]] || { echo "preflight: wrong call: --image-tag must be <sha12> or check-<sha12>" >&2; exit 2; }
[[ "$image_tag" == "check-${sha:0:12}" || "$image_tag" == "${sha:0:12}" ]] || { echo "preflight: wrong call: --image-tag does not belong to --sha" >&2; exit 2; }
env_file="${env_file:-$live_dir/.env}"
compose_file="${compose_file:-$code_dir/docker-compose.v2.yaml}"
names_file="${names_file:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/v1-names.txt}"
[[ -f "$names_file" ]] || { echo "preflight: wrong call: names file missing" >&2; exit 2; }

failures=0
ok() { echo "preflight[$1] $2: ok $3"; }
fail() { echo "preflight[$1] $2: FAIL $3"; failures=$((failures + 1)); }
skip() { echo "preflight[$1] $2: skip $3"; }
v1_has() { grep -Fxq -- "$1 $2" "$names_file"; }

# Run a command with a clean environment. Login-shell variables never override the V2 .env.
clean() {
  local a=("PATH=$PATH" "HOME=${HOME:-/}") k
  for k in $(compgen -e); do case "$k" in DOCKER_*) a+=("$k=${!k}") ;; esac; done
  env -i "${a[@]}" "$@"
}

# Parse the hosts of one Traefik rule into PARSED_HOSTS (lower case, trailing dot stripped).
# Returns 1 and sets PARSE_ERR for any form that it cannot parse: HostRegexp, HostSNI, the legacy Host:
# syntax, an unquoted literal or an empty list. Backtick and quoted literals are both read.
PARSED_HOSTS='' PARSE_ERR=''
parse_rule_hosts() {
  local rule="$1" all parsed=0 args tok toks h
  PARSED_HOSTS='' PARSE_ERR=''
  all="$(printf '%s' "$rule" | grep -oiE 'host[a-z]*[[:space:]]*[(:]' | wc -l | tr -d ' ')"
  while IFS= read -r args; do
    [[ -n "$args" ]] || continue
    parsed=$((parsed + 1))
    args="${args#*(}"
    args="${args%)}"
    IFS=',' read -r -a toks <<<"$args"
    [[ "${#toks[@]}" -gt 0 ]] || { PARSE_ERR="empty Host() in: $rule"; return 1; }
    for tok in "${toks[@]}"; do
      if [[ "$tok" =~ ^[[:space:]]*\`([^\`]+)\`[[:space:]]*$ ]] || [[ "$tok" =~ ^[[:space:]]*\"([^\"]+)\"[[:space:]]*$ ]]; then
        h="${BASH_REMATCH[1]}"
        h="$(printf '%s' "$h" | tr '[:upper:]' '[:lower:]')"
        PARSED_HOSTS="$PARSED_HOSTS ${h%.}"
      else
        PARSE_ERR="a Host() literal is neither backtick nor quote delimited in: $rule"; return 1
      fi
    done
  done < <(printf '%s' "$rule" | grep -oiE 'host\([^)]*\)')
  if [[ "$all" -ne "$parsed" ]]; then PARSE_ERR="a host matcher other than a plain Host() in: $rule"; return 1; fi
  return 0
}

# True (status 0) when the file has a line Compose and load_env could read differently:
# a line that is not KEY=value or KEY: value (text after a closing quote, a byte order
# mark, a non-breaking space, a bare KEY), a quoted value not closed on its line, or "\n"
# or "\r" inside double quotes, a $ outside single quotes, or a tab before a #. The V2 .env
# must have none of these (write a literal $ inside single quotes).
env_unparseable() {
  local line v dq sq
  dq='^"([^"\\]|\\[^nr])*"[[:space:]]*(#.*)?$'
  sq="^'[^']*'[[:space:]]*(#.*)?\$"
  [[ -f "$1" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    [[ "$line" =~ ^[[:space:]]*(#.*)?$ ]] && continue
    if [[ "$line" =~ ^[[:space:]]*(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_.-]*[[:space:]]*[=:][[:space:]]*(.*)$ ]]; then
      v="${BASH_REMATCH[2]}"
      case "$v" in
        \"*) [[ "$v" =~ $dq ]] || return 0; [[ "$v" == *'$'* ]] && return 0 ;;
        \'*) [[ "$v" =~ $sq ]] || return 0 ;;
        # A $ would be interpolated by Compose; a tab before # ends the value for load_env
        # but not for Compose.
        *'$'* | *$'\t'#*) return 0 ;;
      esac
    else
      return 0
    fi
  done < "$1"
  return 1
}

# Read KEY=VALUE lines without executing them. Later lines win, as in Compose.
ENV_KEYS=''
load_env() {
  local line key val
  [[ -f "$1" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    if [[ "$line" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)[[:space:]]*[=:](.*)$ ]]; then
      key="${BASH_REMATCH[2]}"
      val="${BASH_REMATCH[3]}"
      val="${val#"${val%%[![:space:]]*}"}"
      if [[ "$val" =~ ^\"(.*)\"[[:space:]]*$ ]]; then val="${BASH_REMATCH[1]}"
      elif [[ "$val" =~ ^\'(.*)\'[[:space:]]*$ ]]; then val="${BASH_REMATCH[1]}"
      else
        val="${val%%[[:space:]]#*}"
        val="${val%"${val##*[![:space:]]}"}"
      fi
      printf -v "ENV_$key" '%s' "$val"
      ENV_KEYS="$ENV_KEYS $key"
    fi
  done < "$1"
}
getenv() { local n="ENV_$1"; printf '%s' "${!n-}"; }

# Check 3: the install directory.
base="${V2_BASE_DIR:-/home/bitchill/v2}"
real_live="$(cd "$live_dir" 2>/dev/null && pwd -P)" || real_live=''
real_base="$(cd "$base" 2>/dev/null && pwd -P)" || real_base=''
if [[ -z "$real_live" || -z "$real_base" || "$real_live" != "$real_base/$REPO" ]]; then
  fail 3 directory "the install directory is not $base/$REPO"
elif v1_has path "$real_live"; then
  fail 3 directory "the install directory is a V1 path"
else
  ok 3 directory "$real_base/$REPO"
fi

# Check 3: explicit project name that ends in -v2.
if [[ -n "$project" && "$project" == *-v2 ]] && ! v1_has project "$project"; then
  ok 3 project "$project"
else
  fail 3 project "the Compose project is empty, does not end in -v2, or is a V1 project"
fi

if ! load_env "$env_file"; then
  fail 3 env-file "the V2 .env is missing"
elif env_unparseable "$env_file"; then
  fail 3 env-file "the V2 .env has a line that is not KEY=value (a byte order mark, text after a closing quote, a non-breaking space or a bare name) or a multi-line value"
else
  ok 3 env-file "read"
fi

# Check 3: COMPOSE_* keys in .env could swap the file, project or profiles after this check.
compose_keys=''
for k in $ENV_KEYS; do case "$k" in COMPOSE_*) compose_keys="$compose_keys $k" ;; esac; done
if [[ -n "$compose_keys" ]]; then fail 3 compose-keys "the V2 .env sets COMPOSE_* keys:$compose_keys"; else ok 3 compose-keys "none"; fi

skip 1 database-identity "no database in this repository"

skip 5 api-url "docs has no API_URL"

skip 4 api-surface "API_SURFACE belongs to data-api"
skip 6 monitoring "monitoring only"
skip 7 host-port "data-api host port only"

traefik="$(getenv V2_TRAEFIK_ENABLE)"
host="$(getenv V2_PUBLIC_HOST)"
override="$(getenv V2_CUTOVER_HOSTNAME_OK)"
if [[ -n "$traefik" && "$traefik" != "true" && "$traefik" != "false" ]]; then
  fail 3 traefik "V2_TRAEFIK_ENABLE must be true or false"
elif [[ "$traefik" == "true" && -z "$host" ]]; then
  fail 3 traefik "V2_TRAEFIK_ENABLE=true needs V2_PUBLIC_HOST"
else
  ok 3 traefik "${traefik:-false}"
fi

# Checks 2 and 3: names, labels, networks and hostnames from the rendered Compose configuration.
if ! command -v docker >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  fail 3 compose "docker and jq are required to render the Compose configuration"
else
  cfg_err="$(mktemp)"
  if cfg="$(clean "V2_IMAGE_TAG=$image_tag" docker compose -f "$compose_file" -p "$project" --env-file "$env_file" config --format json 2>"$cfg_err")"; then
    bad=''
    for s in $(printf '%s' "$cfg" | jq -r '.services | keys[]'); do
      { v1_has service "$s" || v1_has alias "$s"; } && bad="$bad service:$s"
      c="$(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].container_name // ""')"
      if [[ -z "$c" ]]; then bad="$bad container-unset:$s"
      else
        [[ "$c" == *-v2 ]] || bad="$bad container-not-v2:$c"
        v1_has container "$c" && bad="$bad container:$c"
      fi
      img="$(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].image // ""')"
      img_repo="${img%%:*}"
      if [[ -z "$img_repo" ]]; then bad="$bad image-unset:$s"
      else
        [[ "$img_repo" == *-v2 ]] || bad="$bad image-not-v2:$img_repo"
        v1_has image "$img_repo" && bad="$bad image:$img_repo"
        [[ "$img" == "$img_repo:$image_tag" ]] || bad="$bad image-tag-is-not-$image_tag:$img"
      fi
      for a in $(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].networks // {} | to_entries[] | .value.aliases // [] | .[]'); do
        v1_has alias "$a" && bad="$bad alias:$a"
      done
      for n in $(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].networks // {} | keys[]'); do
        nn="$(printf '%s' "$cfg" | jq -r --arg n "$n" '.networks[$n].name // $n')"
        [[ "$nn" == "$V2_NETWORK" ]] || bad="$bad network:$nn"
      done
      for r in $(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].labels // {} | keys[] | select(test("^traefik\\.http\\.(routers|services)\\.")) | split(".")[3]' | sort -u); do
        v1_has router "$r" && bad="$bad router:$r"
      done
      tl="$(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].labels["traefik.enable"] // "false"')"
      if [[ "$tl" == "true" && "$traefik" != "true" ]]; then bad="$bad traefik-on-without-V2_TRAEFIK_ENABLE"; fi
    done
    for n in $(printf '%s' "$cfg" | jq -r '.networks // {} | to_entries[] | (.value.name // .key)'); do
      v1_has network "$n" && bad="$bad network:$n"
      [[ "$n" == "$V2_NETWORK" ]] || bad="$bad network-not-v2:$n"
    done
    if [[ -z "$bad" ]]; then ok 3 names "services, containers, images, aliases, networks and routers are V2 only"
    else fail 3 names "V1 or non-V2 names:$bad"; fi

    # Hostnames come from the rendered router rules, not from raw .env text.
    # A router with no rule, or a rule that has no Host(), fails. A service name is not a router.
    hbad='' hparse='' hnohost=''
    while IFS=$'\t' read -r router rule; do
      [[ -n "$router" ]] || continue
      if [[ -z "$rule" ]]; then hnohost="${hnohost:+$hnohost }router '$router' has no Host();"; continue; fi
      if ! parse_rule_hosts "$rule"; then hparse="$hparse [$PARSE_ERR]"; continue; fi
      if [[ -z "$PARSED_HOSTS" ]]; then hnohost="${hnohost:+$hnohost }router '$router' has no Host();"; continue; fi
      for h in $PARSED_HOSTS; do
        v1_has host "$h" && hbad="$hbad $h"
      done
    done < <(printf '%s' "$cfg" | jq -r '[.services[] | (.labels // {}) as $labels | [$labels | keys[] | select(test("^traefik\\.http\\.routers\\.[^.]+\\.")) | split(".")[3]] | unique[] | . as $name | [$name, ($labels["traefik.http.routers.\($name).rule"] // "")] | @tsv] | .[]')
    if [[ -n "$hparse" ]]; then
      fail 3 hostname "a router rule cannot be parsed:$hparse"
    elif [[ -n "$hnohost" ]]; then
      fail 3 hostname "$hnohost"
    elif [[ -z "$hbad" ]]; then
      ok 3 hostname "no router rule names a V1 hostname"
    elif [[ "$override" == "yes" && "$traefik" == "true" ]]; then
      ok 3 hostname "WARNING: V2_CUTOVER_HOSTNAME_OK=yes. A V1 hostname is claimed on purpose:$hbad"
    else
      fail 3 hostname "a router rule names a V1 hostname:$hbad. Set V2_CUTOVER_HOSTNAME_OK=yes with V2_TRAEFIK_ENABLE=true only at cutover"
    fi

    # Check 2: every volume carries the V2 label, in the file and on the host.
    vbad=''
    for key in $(printf '%s' "$cfg" | jq -r '.volumes // {} | keys[]'); do
      v="$(printf '%s' "$cfg" | jq -r --arg k "$key" '.volumes[$k].name // $k')"
      lab="$(printf '%s' "$cfg" | jq -r --arg k "$key" '.volumes[$k].labels["com.bitchill.install"] // ""')"
      [[ "$lab" == "v2" ]] || vbad="$vbad unlabelled-in-file:$v"
      [[ "$v" == *-v2 ]] || vbad="$vbad not-v2:$v"
      v1_has volume "$v" && vbad="$vbad v1:$v"
      if docker info >/dev/null 2>&1 && docker volume inspect "$v" >/dev/null 2>&1; then
        hl="$(docker volume inspect -f '{{index .Labels "com.bitchill.install"}}' "$v" 2>/dev/null || true)"
        [[ "$hl" == "v2" ]] || vbad="$vbad existing-without-label:$v"
      fi
    done
    if [[ -z "$vbad" ]]; then ok 2 volume-label "volumes carry com.bitchill.install=v2"
    else fail 2 volume-label "volume problems:$vbad"; fi
  else
    fail 3 compose "the Compose configuration did not render: $(tr '\n' ' ' < "$cfg_err")"
    fail 2 volume-label "volumes not checked because Compose did not render"
  fi
  rm -f "$cfg_err"
fi

# Check 8 (commit): the code is exactly the commit that the owner named.
if ! head="$(git -C "$code_dir" rev-parse HEAD 2>/dev/null)"; then
  fail 8 commit "cannot read HEAD in the code directory"
elif [[ "$head" != "$sha" ]]; then
  fail 8 commit "HEAD is $head, expected $sha"
elif git -C "$code_dir" symbolic-ref -q HEAD >/dev/null 2>&1; then
  fail 8 commit "the checkout is not detached"
elif [[ -n "$(git -C "$code_dir" status --porcelain 2>/dev/null)" ]]; then
  fail 8 commit "the working tree is not clean"
else
  ok 8 commit "HEAD is $sha, detached and clean"
fi

if [[ "$failures" -gt 0 ]]; then
  echo "preflight: FAIL"
  exit 1
fi
echo "preflight: PASS"

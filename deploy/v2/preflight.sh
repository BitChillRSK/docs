#!/usr/bin/env bash
# V2 preflight for docs: checks 1 to 8 of the V2 deploy plan.
# It reads files and asks Compose to render its configuration. It starts and stops nothing.
#
# Usage: preflight.sh --sha <40-hex> --dir <checkout> --project <name> [--env-file <file>] [--compose-file <file>]
# Environment (tests only): V2_BASE_DIR, default /home/bitchill/v2
#
# Check 1 (database identity), 4 (API_SURFACE), 5 (API_URL), 6 (monitoring) and 7 (data-api host port)
# do not apply to this repository. They are reported as n/a.
set -euo pipefail

REPO=docs
V1_NAMES=' front-end-app metrics-dashboard-app docs-app landing-page-app api.bitchill.app monitoring bitchill-monitoring bitchill-backfill backfill sovryn-watch swapper-bot postgres '
V1_IMAGES=' bitchill-frontend metrics-dashboard bitchill-docs landing-page metrics-api bitchill-monitoring swapper-bot '
V1_NETWORKS=' bitchill-network '
V1_VOLUMES=' sovryn-watch-state '
V1_PROJECTS=' data-api bitchill-monitoring metrics-dashboard front-end docs landing-page swapper-bot '
V1_ROUTERS=' new-frontend dca-front-end metrics docs landing-page '
V1_HOSTS=' dca.bitchill.app metrics.bitchill.app bitchill.app www.bitchill.app docs.bitchill.app api.bitchill.app '
V2_NETWORK=bitchill-v2-network

# Process variables must not override the V2 .env that these checks read.
for v in API_URL RPC_URL RELAUNCH_DEPLOYMENT_ID VITE_RPC_URL RELAUNCH_BTC_ORACLE_ADDRESS \
  V2_TRAEFIK_ENABLE V2_PUBLIC_HOST V2_IMAGE_TAG \
  V2_CUTOVER_HOSTNAME_OK COMPOSE_PROJECT_NAME COMPOSE_FILE; do
  unset "$v" || true
done

sha='' dir='' project='' env_file='' compose_file=''
while [[ $# -gt 0 ]]; do
  case "$1" in
    --sha) sha="${2:-}"; shift 2 ;;
    --dir) dir="${2:-}"; shift 2 ;;
    --project) project="${2:-}"; shift 2 ;;
    --env-file) env_file="${2:-}"; shift 2 ;;
    --compose-file) compose_file="${2:-}"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done
[[ -n "$dir" ]] || { echo "--dir is required" >&2; exit 2; }
env_file="${env_file:-$dir/.env}"
compose_file="${compose_file:-$dir/docker-compose.yaml}"

failures=0
pass() { echo "PASS check $1: $2"; }
fail() { echo "FAIL check $1: $2"; failures=$((failures + 1)); }
na() { echo "n/a  check $1: $2"; }
in_list() { case "$2" in *" $1 "*) return 0 ;; esac; return 1; }

# Read KEY=VALUE lines without executing them. Later lines win, as in Compose.
load_env() {
  local line key val
  [[ -f "$1" ]] || return 1
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%$'\r'}"
    if [[ "$line" =~ ^[[:space:]]*(export[[:space:]]+)?([A-Za-z_][A-Za-z0-9_]*)=(.*)$ ]]; then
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
    fi
  done < "$1"
}
getenv() { local n="ENV_$1"; printf '%s' "${!n-}"; }

echo "V2 preflight for $REPO"

# Check 3 (part): the target directory is a V2 directory.
base="${V2_BASE_DIR:-/home/bitchill/v2}"
real_dir="$(cd "$dir" 2>/dev/null && pwd -P)" || real_dir=''
real_base="$(cd "$base" 2>/dev/null && pwd -P)" || real_base=''
if [[ -n "$real_dir" && -n "$real_base" && "$real_dir" == "$real_base/$REPO" ]]; then
  pass 3 "directory is $real_base/$REPO"
else
  fail 3 "directory '$dir' is not $base/$REPO"
fi

# Check 3 (part): explicit project name that ends in -v2.
if [[ -n "$project" && "$project" == *-v2 ]] && ! in_list "$project" "$V1_PROJECTS"; then
  pass 3 "Compose project is set explicitly: $project"
else
  fail 3 "Compose project '$project' is empty, does not end in -v2, or is a V1 project"
fi

if load_env "$env_file"; then
  pass 3 "V2 env file read"
else
  fail 3 "V2 env file is missing: $env_file"
fi

na 1 "no database in this repository"

na 5 "docs has no API_URL"

na 4 "API_SURFACE belongs to data-api"
na 6 "monitoring only"
na 7 "data-api host port only"

# Traefik: off unless the V2 .env turns it on. Never a V1 hostname by accident.
traefik="$(getenv V2_TRAEFIK_ENABLE)"
host="$(getenv V2_PUBLIC_HOST)"
if [[ "$traefik" == "true" ]]; then
  if [[ -z "$host" ]]; then
    fail 3 "V2_TRAEFIK_ENABLE=true needs V2_PUBLIC_HOST"
  elif in_list "$host" "$V1_HOSTS" && [[ "$(getenv V2_CUTOVER_HOSTNAME_OK)" != "yes" ]]; then
    fail 3 "V2_PUBLIC_HOST is a V1 hostname ($host). Set V2_CUTOVER_HOSTNAME_OK=yes only at cutover"
  else
    pass 3 "Traefik on for host $host"
  fi
elif [[ -n "$traefik" && "$traefik" != "false" ]]; then
  fail 3 "V2_TRAEFIK_ENABLE must be true or false"
else
  pass 3 "Traefik labels are off"
fi

# Checks 2 and 3: names, labels and networks from the rendered Compose configuration.
if ! command -v docker >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  fail 3 "docker and jq are required to render the Compose configuration"
else
  cfg_err="$(mktemp)"
  if cfg="$(cd "$dir" && V2_IMAGE_TAG="${V2_IMAGE_TAG:-preflight}" \
      docker compose -p "${project:-unset}" --env-file "$env_file" -f "$compose_file" config --format json 2>"$cfg_err")"; then
    bad=''
    # Services, container names, aliases.
    for s in $(printf '%s' "$cfg" | jq -r '.services | keys[]'); do
      in_list "$s" "$V1_NAMES" && bad="$bad service:$s"
      c="$(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].container_name // ""')"
      if [[ -z "$c" ]]; then bad="$bad container-unset:$s"
      else
        [[ "$c" == *-v2 ]] || bad="$bad container-not-v2:$c"
        in_list "$c" "$V1_NAMES" && bad="$bad container:$c"
      fi
      img="$(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].image // ""')"
      img_repo="${img%%:*}"
      if [[ -z "$img_repo" ]]; then bad="$bad image-unset:$s"
      else
        [[ "$img_repo" == *-v2 ]] || bad="$bad image-not-v2:$img_repo"
        in_list "$img_repo" "$V1_IMAGES" && bad="$bad image:$img_repo"
      fi
      for a in $(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].networks // {} | to_entries[] | .value.aliases // [] | .[]'); do
        in_list "$a" "$V1_NAMES" && bad="$bad alias:$a"
      done
      for n in $(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].networks // {} | keys[]'); do
        nn="$(printf '%s' "$cfg" | jq -r --arg n "$n" '.networks[$n].name // $n')"
        [[ "$nn" == "$V2_NETWORK" ]] || bad="$bad network:$nn"
      done
      for r in $(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].labels // {} | keys[] | select(test("^traefik\\.http\\.(routers|services)\\.")) | split(".")[3]' | sort -u); do
        in_list "$r" "$V1_ROUTERS" && bad="$bad router:$r"
      done
      tl="$(printf '%s' "$cfg" | jq -r --arg s "$s" '.services[$s].labels["traefik.enable"] // "false"')"
      if [[ "$tl" == "true" && "$traefik" != "true" ]]; then bad="$bad traefik-on-without-V2_TRAEFIK_ENABLE"; fi
    done
    for n in $(printf '%s' "$cfg" | jq -r '.networks // {} | to_entries[] | (.value.name // .key)'); do
      in_list "$n" "$V1_NETWORKS" && bad="$bad network:$n"
      [[ "$n" == "$V2_NETWORK" ]] || bad="$bad network-not-v2:$n"
    done
    if [[ -z "$bad" ]]; then pass 3 "names, aliases, images, networks and routers are V2 only"
    else fail 3 "V1 or non-V2 names:$bad"; fi

    # Check 2: every volume carries the V2 label, in the file and on the host.
    vbad=''
    for v in $(printf '%s' "$cfg" | jq -r '.volumes // {} | to_entries[] | (.value.name // .key)'); do
      key="$(printf '%s' "$cfg" | jq -r --arg v "$v" '.volumes | to_entries[] | select((.value.name // .key) == $v) | .key')"
      lab="$(printf '%s' "$cfg" | jq -r --arg k "$key" '.volumes[$k].labels["com.bitchill.install"] // ""')"
      [[ "$lab" == "v2" ]] || vbad="$vbad unlabelled-in-file:$v"
      [[ "$v" == *-v2 ]] || vbad="$vbad not-v2:$v"
      in_list "$v" "$V1_VOLUMES" && vbad="$vbad v1:$v"
      if docker info >/dev/null 2>&1 && docker volume inspect "$v" >/dev/null 2>&1; then
        hl="$(docker volume inspect -f '{{index .Labels "com.bitchill.install"}}' "$v" 2>/dev/null || true)"
        [[ "$hl" == "v2" ]] || vbad="$vbad existing-without-label:$v"
      fi
    done
    if [[ -z "$vbad" ]]; then pass 2 "volumes carry com.bitchill.install=v2"
    else fail 2 "volume problems:$vbad"; fi
  else
    fail 3 "Compose configuration did not render: $(tr '\n' ' ' < "$cfg_err")"
    fail 2 "volumes not checked because Compose did not render"
  fi
  rm -f "$cfg_err"
fi

# Check 8: the code is exactly the commit that the owner named.
if [[ ! "$sha" =~ ^[0-9a-f]{40}$ ]]; then
  fail 8 "--sha must be a full 40-character lowercase commit"
elif ! head="$(git -C "$dir" rev-parse HEAD 2>/dev/null)"; then
  fail 8 "cannot read HEAD in $dir"
elif [[ "$head" != "$sha" ]]; then
  fail 8 "HEAD is $head, expected $sha"
elif git -C "$dir" symbolic-ref -q HEAD >/dev/null 2>&1; then
  fail 8 "checkout is not detached"
elif [[ -n "$(git -C "$dir" status --porcelain 2>/dev/null)" ]]; then
  fail 8 "working tree is not clean"
else
  pass 8 "HEAD is $sha, detached and clean"
fi

if [[ "$failures" -gt 0 ]]; then
  echo "V2 preflight FAILED: $failures problem(s). Nothing was started."
  exit 1
fi
echo "V2 preflight passed."

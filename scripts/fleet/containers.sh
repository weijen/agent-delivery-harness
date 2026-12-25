#!/usr/bin/env bash
# containers.sh — sessions in Docker containers. Sourced by fleet.sh.
#
# Each container holds the state of its session:
#   ~/fleet/lock       is locked while the session runs
#   ~/fleet/log.jsonl  exists after the first start
#   ~/fleet/reported   exists after the orchestrator was told that the session ended

LABEL="fleet.parent=${REPO}#${PARENT}"
IMAGE="${FLEET_IMAGE:-harness-fleet}" # a FLEET_IMAGE belongs to the project: it is never built or removed here
REPO_KEY="${FLEET_REPO_KEY:-fleet-${REPO#*/}}"
COPILOT_KEY="${FLEET_COPILOT_KEY:-fleet-copilot}"
# shellcheck disable=SC2034 # used by fleet.sh
WORKER_NOTE="In a private repository, this login cannot use 'gh pr checks': wait for CI with 'gh run list --commit <sha>', at most every 30 seconds, then use merge-pr.sh."

container() { printf 'fleet-%s-%s' "${REPO#*/}" "$1"; }

secret() { # <keychain item>
  if command -v security >/dev/null 2>&1; then security find-generic-password -s "$1" -w
  else secret-tool lookup service "$1"; fi
}

session_numbers() {
  local name
  docker ps -a --filter "label=${LABEL}" --format '{{.Names}}' | while read -r name; do echo "${name##*-}"; done
}

session() { # <issue> — print none, running, ended or reported
  # shellcheck disable=SC2016 # expands in the container
  docker exec "$(container "$1")" bash -c '
    if [ ! -d ~/fleet ]; then echo none
    elif ! flock -n ~/fleet/lock true; then echo running
    elif [ ! -e ~/fleet/log.jsonl ]; then echo none
    elif [ -e ~/fleet/reported ]; then echo reported
    else echo ended; fi' 2>/dev/null || echo none
}

events() { # <issue> <type> — the newest events, without the many streaming events
  docker exec "$(container "$1")" bash -c 'grep -F "\"type\":\"$1\"" ~/fleet/log.jsonl | tail -n 40' events "$2" 2>/dev/null </dev/null || true
}

all_sessions() { # lines of: issue, state. Starts containers that were stopped, such as by a reboot.
  local number
  session_numbers | while read -r number; do
    docker start "$(container "$number")" >/dev/null || true
    printf '%s %s\n' "$number" "$(session "$number")"
  done
}

mark_reported() { # <issue>
  # shellcheck disable=SC2016 # expands in the container
  docker exec "$(container "$1")" bash -c 'touch ~/fleet/reported'
}

prepare() { # <issue> — create the container, or start an existing one
  local name key created=0 identity=.github/harness-identity.env
  name="$(container "$1")"
  if docker inspect "$name" >/dev/null 2>&1; then
    docker start "$name" >/dev/null || return 1
    # shellcheck disable=SC2016 # expands in the container
    case "$(docker exec "$name" bash -c '[ -d ~/fleet ] && echo complete || echo incomplete')" in
      complete) return 0 ;;
      incomplete) docker rm -f "$name" >/dev/null || return 1 ;;
      *) return 1 ;; # Docker did not answer: never delete work on a guess.
    esac
  fi
  [ -f "$identity" ] || identity=/dev/null
  if ! docker image inspect "$IMAGE" >/dev/null 2>&1 && [ -z "${FLEET_IMAGE:-}" ]; then
    log "building the image ${IMAGE}"
    docker build --build-arg NPM_CONFIG_REGISTRY -t "$IMAGE" "$FLEET_DIR" >"${STATE}/$1.setup.log" 2>&1 || return 1
  fi
  if key="$(secret "$REPO_KEY")" && [ -n "$key" ] \
    && docker run -d --init --name "$name" --label "$LABEL" --cap-drop ALL \
      --security-opt no-new-privileges --pids-limit 4096 --shm-size 512m "$IMAGE" sleep infinity >/dev/null \
    && created=1 \
    && docker cp -q "${FLEET_DIR}/setup.sh" "${name}:/tmp/fleet-setup.sh" \
    && { printf '%s\n' "$key"; cat "$identity"; } | docker exec -i "$name" bash /tmp/fleet-setup.sh \
      "$REPO" "$(git config user.name)" "$(git config user.email)" >"${STATE}/$1.setup.log" 2>&1; then
    return 0
  fi
  if [ "$created" -eq 1 ]; then docker rm -f "$name" >/dev/null 2>&1 || true; fi
  return 1
}

start() { # <issue> <prompt> — start or continue a session; it outlives this launcher
  local name token
  due "setup-$1" || return 1
  name="$(container "$1")"
  if ! token="$(secret "$COPILOT_KEY")" || [ -z "$token" ] || ! prepare "$1"; then
    later "setup-$1"
    log "#$1 container setup failed; it is tried again later. See ${STATE}/$1.setup.log"
    return 1
  fi
  rm -f "${STATE}/setup-$1.retry"
  # shellcheck disable=SC2016 # expands in the container
  docker exec "$name" bash -c 'rm -f ~/fleet/reported' || return 1
  # shellcheck disable=SC2016 # expands in the container
  COPILOT_GITHUB_TOKEN="$token" docker exec -d -e COPILOT_GITHUB_TOKEN "$name" bash -c '
    cd ~/repo
    if [ -s ~/fleet/log.jsonl ]; then set -- --continue "$@"; fi
    exec flock -n -o ~/fleet/lock copilot "$@" >>~/fleet/log.jsonl 2>>~/fleet/errors.log </dev/null' \
    fleet -p "$2" "${COPILOT_ARGS[@]}" --secret-env-vars COPILOT_GITHUB_TOKEN || return 1
  log "#$1 session started"
}

remove() { # <issue> — save the session log, then remove the container if its session has ended
  local name saved="${STATE}/$1.log.jsonl"
  name="$(container "$1")"
  # The free lock is proof. An earlier answer can be missing or old.
  if ! docker exec "$name" bash -c 'flock -n ~/fleet/lock true && cat ~/fleet/log.jsonl' >"${saved}.new" 2>/dev/null || ! mv "${saved}.new" "$saved"; then
    later "cleanup-$1"
    log "#$1 container stays: its session runs, or its log was not saved"
  elif ! docker rm -f "$name" >/dev/null; then
    later "cleanup-$1"
    log "#$1 container was not removed"
  else
    log "#$1 container removed; log: ${saved}"
  fi
}

clean_up() { # <sessions> <children> — the parent is finished
  local number
  { echo "$PARENT"; jq -r '.[] | select(.state == "closed") | .number' <<<"$2"; } | while read -r number; do
    if grep -q "^${number} " <<<"$1"; then remove "$number"; fi
  done
  if [ -z "${FLEET_IMAGE:-}" ] && docker image inspect "$IMAGE" >/dev/null 2>&1; then
    if [ -n "$(docker ps -aq --filter "ancestor=${IMAGE}")" ]; then log "The image ${IMAGE} stays: a container uses it"
    elif docker image rm "$IMAGE" >/dev/null; then log "The image ${IMAGE} was removed"
    else log "The image ${IMAGE} was not removed"; fi
  fi
}

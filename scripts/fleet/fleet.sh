#!/usr/bin/env bash
# fleet.sh — deliver the children of a parent issue in containers.
# Usage: ./scripts/fleet.sh run <parent>      start ready children until the parent closes
#        ./scripts/fleet.sh status <parent>   show what each session is doing
# Settings and preparation: docs/parent-issues.md.
#
# The containers hold the state, so `run` can be stopped and started again:
#   ~/fleet/lock       is locked while a session runs
#   ~/fleet/log.jsonl  exists after the first session started
#   ~/fleet/reported   exists after the orchestrator was told that the session ended
set -euo pipefail

FLEET_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$#" -ne 2 ] || [[ "$1" != run && "$1" != status ]] || ! [[ "$2" =~ ^[1-9][0-9]*$ ]]; then
  echo "usage: ./scripts/fleet.sh run|status <parent-issue-number>" >&2
  exit 1
fi
PARENT="$2"
cd "${FLEET_DIR}/../.."
if [ -f scripts/lib/github-identity-lib.sh ]; then
  # shellcheck source=scripts/lib/github-identity-lib.sh
  source scripts/lib/github-identity-lib.sh
  harness_identity_activate "$PWD"
fi
REPO="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"
LABEL="fleet.parent=${REPO}#${PARENT}"
IMAGE="${FLEET_IMAGE:-harness-fleet}" # a FLEET_IMAGE belongs to the project: it is never built or removed here
REPO_KEY="${FLEET_REPO_KEY:-fleet-${REPO#*/}}"
COPILOT_KEY="${FLEET_COPILOT_KEY:-fleet-copilot}"
STATE=".copilot-tracking/fleet/${PARENT}"
mkdir -p "$STATE"
echo '*' >"${STATE%/*}/.gitignore" # session logs must never be committed

log() { printf '%s  %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" | tee -a "${STATE}/events.log"; }
container() { printf 'fleet-%s-%s' "${REPO#*/}" "$1"; }

secret() { # <keychain item>
  if command -v security >/dev/null 2>&1; then security find-generic-password -s "$1" -w
  else secret-tool lookup service "$1"; fi
}

# Wait longer after every failure of <name>: 1, 2, 4 ... at most 30 minutes.
later() {
  local count=0 wait
  if [ -f "${STATE}/$1.retry" ]; then read -r count _ <"${STATE}/$1.retry"; fi
  wait=$((60 * (1 << (count < 5 ? count : 5))))
  if [ "$wait" -gt 1800 ]; then wait=1800; fi
  printf '%s %s\n' "$((count + 1))" "$(($(date +%s) + wait))" >"${STATE}/$1.retry"
}
due() {
  local until=0
  if [ -f "${STATE}/$1.retry" ]; then read -r _ until <"${STATE}/$1.retry"; fi
  [ "$(date +%s)" -ge "$until" ]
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
  local name
  docker ps -a --filter "label=${LABEL}" --format '{{.Names}}' | while read -r name; do
    docker start "$name" >/dev/null || true
    printf '%s %s\n' "${name##*-}" "$(session "${name##*-}")"
  done
}

last_message() { # <issue>
  events "$1" assistant.message \
    | jq -Rrs '[split("\n")[] | fromjson? | select(.agentId == null)
        | .data.content // "" | select(length > 0)] | last // "no message" | .[0:1500]' || true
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
    fleet -p "$2" --autopilot --max-autopilot-continues 60 --allow-all --no-ask-user \
    --secret-env-vars COPILOT_GITHUB_TOKEN --output-format json --no-auto-update \
    ${FLEET_MODEL:+--model "$FLEET_MODEL"} || return 1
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

update_board() { # <changed children> — lines of: number, status, url
  local owner="${REPO%%/*}" project field number status url item option
  project="$(gh project view "$FLEET_BOARD" --owner "$owner" --format json --jq .id)" || return 1
  field="$(gh project field-list "$FLEET_BOARD" --owner "$owner" --format json \
    --jq '.fields[] | select(.name == "Status")')" || return 1
  while IFS=$'\t' read -r number status url; do
    # "in-progress" matches the option "In progress".
    option="$(jq -er --arg status "$status" 'def plain: ascii_downcase | gsub("[^a-z]"; "");
      .options[] | select((.name | plain) == ($status | plain)) | .id' <<<"$field")" \
      || { log "The board has no status for: ${status}"; return 1; }
    item="$(gh project item-add "$FLEET_BOARD" --owner "$owner" --url "$url" --format json --jq .id)" || return 1
    gh project item-edit --id "$item" --project-id "$project" --field-id "$(jq -r .id <<<"$field")" \
      --single-select-option-id "$option" >/dev/null || return 1
  done <<<"$1"
}

run() {
  local parent children statuses shown="" changed nudged=0 nudge
  local sessions number state ready blockers session running waiting finishing events ended
  rm -f "${STATE}"/*.retry
  gh label create ready --description "The fleet launcher can start this child" >/dev/null 2>&1 || true
  log "launcher started for parent #${PARENT}"
  while :; do
    # Sessions first: what a session did before it ended is then in GitHub's answer.
    if ! sessions="$(all_sessions)"; then
      log "Docker did not answer; waiting 1 minute"
      sleep 60
      continue
    fi
    # Two requests per round. GitHub's limit is shared by everything the account does.
    if ! parent="$(gh api "repos/${REPO}/issues/${PARENT}" --jq .state)" \
      || ! children="$(gh api "repos/${REPO}/issues/${PARENT}/sub_issues?per_page=100")"; then
      log "GitHub did not answer; waiting 2 minutes"
      sleep 120
      continue
    fi

    if [ -n "${FLEET_BOARD:-}" ]; then
      statuses="$(jq -r '.[] | [.number, (if .state == "closed" then "done" else
        ([.labels[].name | select(startswith("status:")) | ltrimstr("status:")] | first // "todo") end), .html_url] | @tsv' <<<"$children")"
      changed="$(grep -Fxv -f <(printf '%s\n' "$shown") <<<"$statuses" || true)"
      if [ -n "$changed" ] && due board; then
        if update_board "$changed"; then shown="$statuses"; rm -f "${STATE}/board.retry"
        else later board; log "The board was not updated; work continues"; fi
      fi
    fi

    waiting=0 finishing=0 events="" ended=""
    running="$(awk -v parent="$PARENT" '$1 != parent && $2 == "running" { n++ } END { print n + 0 }' <<<"$sessions")"
    while IFS=$'\t' read -r number state ready blockers; do
      [ -n "$number" ] || continue
      session="$(awk -v n="$number" '$1 == n { print $2 }' <<<"$sessions")"
      if [ "$state" = open ] && [ "$ready" = true ] && [ "$parent" = open ]; then
        if [ "$session" != running ]; then
          if [ "$blockers" -gt 0 ]; then continue; fi
          waiting=1
          if [ "$running" -ge "${FLEET_MAX_WORKERS:-1000}" ]; then continue; fi
          start "$number" "Deliver issue #${number} as the worker in docs/parent-issues.md. If it was started before, keep the finished work and continue. Nobody can answer questions. In a private repository, this login cannot use 'gh pr checks': wait for CI with 'gh run list --commit <sha>', at most every 30 seconds, then use merge-pr.sh." || continue
          running=$((running + 1))
        elif [ "$(session "$number")" != running ]; then
          # It ended a moment ago, so the label can be a new request.
          waiting=1
          continue
        fi
        # After the start, so that a restart of the launcher cannot lose the child.
        gh issue edit "$number" --remove-label ready >/dev/null || log "#${number} label ready was not removed"
      elif [ "$session" = ended ]; then
        ended="${ended} ${number}"
        if [ "$state" = closed ]; then events="${events}Child #${number} is closed. "
        else events="${events}The worker for #${number} stopped before the issue was closed. Its last message: $(last_message "$number") "; fi
      elif [ "$session" = running ] && [ "$state" = closed ]; then
        finishing=$((finishing + 1))
      elif [ "$session" = reported ] && [ "$state" = closed ] && [ "$parent" = open ]; then
        if due "cleanup-$number"; then remove "$number"; fi
      fi
    done < <(jq -r '.[] | [.number, .state, any(.labels[]; .name == "ready"),
      (.issue_dependencies_summary.blocked_by // 0)] | @tsv' <<<"$children")

    session="$(awk -v n="$PARENT" '$1 == n { print $2 }' <<<"$sessions")"
    if [ "$session" != running ]; then
      if [ "$parent" = closed ]; then
        if [ "$finishing" -gt 0 ]; then sleep 30; continue; fi
        log "Parent #${PARENT} is closed"
        clean_up "$sessions" "$children"
        return 0
      fi
      nudge=0
      if [ -z "$session" ] || [ "$session" = none ]; then events="The owner approved the plan. ${events}"; fi
      if [ -n "$events" ] || [ "$running" -gt 0 ]; then nudged=0
      elif [ "$waiting" -eq 0 ]; then
        if [ "$nudged" -eq 1 ]; then
          log "STUCK: nothing is running and nothing can start. Last message: $(last_message "$PARENT")"
          return 1
        fi
        nudge=1
        events="Nothing is running and the parent is still open. Check every child and continue. "
      fi
      if [ -n "$events" ] && start "$PARENT" "You are the orchestrator for parent issue #${PARENT}. Follow docs/parent-issues.md, including 'Run the children in containers'. ${events}End your turn when you only wait for workers. Nobody can answer questions."; then
        nudged="$nudge"
        for number in $ended; do
          log "#${number} reported to the orchestrator"
          # shellcheck disable=SC2016 # expands in the container
          docker exec "$(container "$number")" bash -c 'touch ~/fleet/reported' || true
        done
      fi
    fi
    sleep 30
  done
}

status() {
  local name number
  docker ps -a --filter "label=${LABEL}" --format '{{.Names}}' | sort | while read -r name; do
    number="${name##*-}"
    printf '#%s %s\n' "$number" "$(session "$number")"
    events "$number" tool.execution_start | jq -Rrs '
      [split("\n")[] | fromjson?] | (last | select(. != null) | "  \(.timestamp[11:19]) \(.data.toolName) \(.data.arguments | objects | .description // .command // .path // "" | tostring | .[0:100] | gsub("\n"; " "))")' || true
    printf '  %s\n' "$(last_message "$number" | tr '\n' ' ' | cut -c1-250)"
  done
}

"$1"

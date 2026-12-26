#!/usr/bin/env bash
# fleet.sh — deliver the children of a parent issue in parallel sessions.
# Usage: ./scripts/fleet.sh run <parent>      start ready children until the parent closes
#        ./scripts/fleet.sh status <parent>   show what each session is doing
# Settings and preparation: docs/parent-issues.md.
#
# Sessions are processes on this computer (processes.sh) or run in containers
# (containers.sh). Both files define the same functions. The sessions outlive this
# launcher, so `run` can be stopped and started again.
set -euo pipefail

FLEET_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ "$#" -ne 2 ] || [[ "$1" != run && "$1" != status ]] || ! [[ "$2" =~ ^[1-9][0-9]*$ ]]; then
  echo "usage: ./scripts/fleet.sh run|status <parent-issue-number>" >&2
  exit 1
fi
PARENT="$2"
# The main checkout, also when this runs in a linked worktree: the state must be shared.
cd "${FLEET_DIR}/../.."
cd "$(git rev-parse --git-common-dir)/.."
if [ -f scripts/lib/github-identity-lib.sh ]; then
  # shellcheck source=scripts/lib/github-identity-lib.sh
  source scripts/lib/github-identity-lib.sh
  harness_identity_activate "$PWD"
fi
STATE=".copilot-tracking/fleet/${PARENT}"
mkdir -p "$STATE"
echo '*' >"${STATE%/*}/.gitignore" # session logs must never be committed
log() { printf '%s  %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*" | tee -a "${STATE}/events.log"; }

# Run in the launcher shell so a verified replacement survives the next poll.
gh_output="$(mktemp "${STATE}/gh.XXXXXX")"
trap 'rm -f "$gh_output"' EXIT
github() { # <output variable> <gh arguments...>
  local destination="$1" diagnostic attempt
  shift
  invalid_login=0
  for attempt in 1 2; do
    if declare -F harness_identity_activate >/dev/null && [ -z "${GH_TOKEN:-}" ]; then
      harness_identity_activate "$PWD" 2>/dev/null || break
    fi
    if diagnostic="$(gh "$@" 2>&1 >"$gh_output")"; then
      printf -v "$destination" '%s' "$(<"$gh_output")"
      return 0
    fi
    [[ "$diagnostic" =~ HTTP[[:space:]]+401([^0-9]|$) ]] || return 1
    if [ "$attempt" = 2 ] || ! declare -F harness_identity_activate >/dev/null; then break; fi
    unset GH_TOKEN
  done
  invalid_login=1
  log "Invalid GitHub login; run gh auth login --hostname github.com for the project's account" >&2
  return 1
}
github REPO repo view --json nameWithOwner --jq .nameWithOwner || {
  echo "error: cannot identify the GitHub repository" >&2
  exit 1
}

# A parent keeps the runtime it started with: a second one could start a child twice.
used=""
if [ -f "${STATE}/runtime" ]; then read -r used <"${STATE}/runtime"
elif [ -f "${STATE}/events.log" ]; then used=container; fi # started before there was a choice
RUNTIME="${FLEET_RUNTIME:-${used:-process}}"
FLEET_MAX_WORKERS="${FLEET_MAX_WORKERS:-5}"
FLEET_WAIT_MINUTES="${FLEET_WAIT_MINUTES:-20}"
if ! [[ "$FLEET_WAIT_MINUTES" =~ ^[1-9][0-9]*$ ]]; then
  echo "error: FLEET_WAIT_MINUTES must be a positive integer" >&2
  exit 1
fi
FLEET_MODEL="${FLEET_MODEL-gpt-6.3-astra}"
FLEET_REVIEW_MODEL="${FLEET_REVIEW_MODEL-claude-opus-5.6}"
REVIEW_NOTE="For initial and repair reviews only, invoke code-review-subagent: model=${FLEET_REVIEW_MODEL:-current session}."
if [ -n "$FLEET_REVIEW_MODEL" ]; then
  REVIEW_NOTE+=" Pass that model in the task call. If unavailable, run the review with the current session's model instead and record the fallback and actual model in the review_verdict summary."
else
  REVIEW_NOTE+=" Pass the current session's actual model ID in the task call."
fi
if [ -n "$used" ] && [ "$RUNTIME" != "$used" ]; then
  echo "error: parent #${PARENT} started with FLEET_RUNTIME=${used}; finish it that way" >&2
  exit 1
fi

batch_worker_count() { # <batch issue>
  local batch="$1" directory number previous_state="$STATE"
  local count=0 marker numbers
  for directory in .copilot-tracking/fleet/*; do
    [ -f "${directory}/batch-parent" ] || continue
    marker="$(cat "${directory}/batch-parent")"
    [ "$marker" = "$batch" ] || continue
    STATE="$directory"
    if ! numbers="$(session_numbers)"; then
      STATE="$previous_state"
      return 1
    fi
    while IFS= read -r number; do
      [ -n "$number" ] || continue
      [ "$number" = "${directory##*/}" ] && continue
      [ "$(session "$number")" = running ] && count=$((count + 1))
    done <<<"$numbers"
  done
  STATE="$previous_state"
  printf '%s\n' "$count"
}

large_launcher_running() { # <issue> — saved PID belongs to this issue's launcher
  local pid_file="${STATE}/$1.launcher.pid" pid command
  [ -s "$pid_file" ] || return 1
  IFS= read -r pid <"$pid_file"
  command="$(ps -o command= -p "$pid" 2>/dev/null)" || return 1
  [[ "$command" == *"fleet.sh run $1"* ]]
}

start_large_launcher() { # <issue> <batch>
  local issue="$1" batch="$2" pid_file="${STATE}/$1.launcher.pid"
  if [ -s "$pid_file" ] && ! large_launcher_running "$issue"; then
    log "launcher for #${issue} stopped; last output: $(tail -n 10 "${STATE}/$issue.launcher.log" 2>/dev/null || true)"
  fi
  FLEET_BATCH_PARENT="$batch" nohup "${FLEET_DIR}/../fleet.sh" run "$issue" \
    >>"${STATE}/$issue.launcher.log" 2>&1 </dev/null &
  printf '%s\n' "$!" >"$pid_file"
  log "#${issue} parent launcher started"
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

COPILOT_ARGS=(--autopilot --max-autopilot-continues 60 --allow-all --no-ask-user
  --output-format json --no-auto-update ${FLEET_MODEL:+--model "$FLEET_MODEL"})

case "$RUNTIME" in
  process)
    # shellcheck source=scripts/fleet/processes.sh
    source "${FLEET_DIR}/processes.sh" ;;
  container)
    # shellcheck source=scripts/fleet/containers.sh
    source "${FLEET_DIR}/containers.sh" ;;
  *) echo "error: FLEET_RUNTIME must be process or container" >&2; exit 1 ;;
esac

last_message() { # <issue>
  events "$1" assistant.message \
    | jq -Rrs '[split("\n")[] | fromjson? | select(.agentId == null)
        | .data.content // "" | select(length > 0)] | last // "no message" | .[0:1500]' || true
}

report_wait() { # <issue> <run|status>
  local file="${STATE}/$1.wait" since reason now elapsed previous=0 reported=0 last=0 latest gate=false
  local saved="" done_waiting=false
  if [ -s "$file" ]; then read -r previous last reported gate done_waiting saved <"$file" || return 0; fi
  # Keep the start across the rolling event window. Any intervening work
  # starts a new episode, even if the agent waits again before the next poll.
  IFS=$'\t' read -r since latest gate done_waiting reason < <(events "$1" 'tool.execution_(start|complete)' | jq -Rnr \
    --argjson previous "$previous" --argjson last "$last" --argjson gate "$gate" \
    --argjson completed "$done_waiting" --arg saved "$saved" '
    reduce (inputs | fromjson? | select(.agentId == null)) as $event
      ({since:$previous,latest:$last,gate:$gate,reason:$saved,done:$completed};
        ($event.timestamp | strings | sub("\\.[0-9]+Z$";"Z") | fromdateiso8601?) as $time |
        ($event.data.arguments // {}) as $args |
        ($args.description // "") as $desc |
        ($args.command // "") as $cmd |
        if $event.type == "tool.execution_complete" then
          if .id != null and .id == $event.data.toolCallId then .done = true else . end
        elif $time < $last then .
        elif ($cmd | test("run-sensors.sh +--gate|validation/validate.sh")) then
          {since:$time,reason:"final validation",gate:true}
        elif $event.data.toolName == "read_bash" and .since != 0 then .
        elif ($cmd | test("^\\s*sleep\\s+[0-9]")) or
             ($desc | test("^wait(ing)? (for|until) "; "i")) then
          if .since == 0 then .since = $time else . end |
          .reason = (if $desc != "" then $desc else "sleep" end)
        else {since:0} end |
        if $event.type == "tool.execution_start" and $time >= $last then
          .latest = $time | .id = $event.data.toolCallId | .done = false
        else . end)
    | [.since,.latest,(.gate // false),(.done // false),
      ((.reason // "") | gsub("[[:cntrl:]]";" ") | .[0:120])] | join("\t")') || return 0
  if [ "$since" = 0 ]; then
    if [ "$2" = run ] && [ -f "$file" ]; then rm -f "$file"; fi
    return 0
  fi
  if [ "$since" != "$previous" ]; then reported=0; fi
  now="$(date +%s)"
  elapsed=$((now - since))
  if [ "$done_waiting" = false ] && [ -n "$reason" ] &&
    { [ "$reported" = 1 ] || [ "$elapsed" -gt "$((60 * FLEET_WAIT_MINUTES))" ]; } &&
    { [ "$gate" != true ] || [ "$elapsed" -gt 900 ]; }; then
    if [ "$2" = status ]; then
      printf '#%s waiting %s min: %s\n' "$1" "$((elapsed / 60))" "$reason"
    elif [ "$reported" = 0 ]; then
      log "#$1 waiting $((elapsed / 60)) min: $reason"
      reported=1
    fi
  fi
  if [ "$2" = run ]; then
    printf '%s %s %s %s %s %s\n' "$since" "$latest" "$reported" "$gate" "$done_waiting" "$reason" >"$file"
  fi
}

update_board() { # <changed children> — lines of: number, status, url
  local number
  local -a args=(sync --tool github --owner "${REPO%%/*}" --repo "$REPO" --project "$FLEET_BOARD")
  while IFS=$'\t' read -r number _; do
    [[ "$number" =~ ^[1-9][0-9]*$ ]] || return 1
    args+=(--issue "$number")
  done <<<"$1"
  python3 "${FLEET_DIR}/../lifecycle/project_status" "${args[@]}" >/dev/null
}

waiting_children() { # <children JSON>
  local number state ready issue_status blockers url blocker_issues blocker_names open_count=0
  while IFS=$'\t' read -r number state ready issue_status blockers url; do
    [ "$state" = open ] || continue
    open_count=$((open_count + 1))
    if [ "$issue_status" = blocked ]; then
      printf '#%s waits for your answer: %s\n' "$number" "$url"
    fi
    if [ "$blockers" -gt 0 ]; then
      if ! github blocker_issues api "repos/${REPO}/issues/${number}/dependencies/blocked_by"; then
        printf '#%s waits for %s open blocked-by issue(s), but their details could not be fetched: %s\n' \
          "$number" "$blockers" "$url"
        continue
      fi
      if ! blocker_names="$(jq -r '[.[] | select(.state == "open") | ("#" + (.number | tostring))] | join(", ")' \
        <<<"$blocker_issues")"; then
        printf '#%s waits for %s open blocked-by issue(s), but their details could not be parsed: %s\n' \
          "$number" "$blockers" "$url"
      elif [ -n "$blocker_names" ]; then
        printf '#%s waits for %s: %s\n' "$number" "$blocker_names" "$url"
      else
        printf '#%s reports %s open blocked-by issue(s), but none could be resolved: %s\n' \
          "$number" "$blockers" "$url"
      fi
    fi
    if [ "$issue_status" != blocked ] && [ "$blockers" -eq 0 ] && [ "$ready" != true ]; then
      printf '#%s is open but not marked ready: %s\n' "$number" "$url"
    fi
  done < <(jq -r '.[] | [.number, .state, any(.labels[]?; .name == "ready"),
    ([.labels[]?.name | select(startswith("status:")) | ltrimstr("status:")] | first // "todo"),
    (.issue_dependencies_summary.blocked_by // 0), .html_url] | @tsv' <<<"$1")
  if [ "$open_count" -eq 0 ]; then printf 'No open child issues remain.\n'; fi
}

run() {
  local parent_issue parent batch children statuses shown="" changed nudged=0 nudge
  local sessions number state ready issue_status blockers session running waiting finishing events ended top_large
  local worker_prompt orchestrator_prompt has_large wait_message
  # Only one launcher can create the file. The command line shows if its owner still
  # runs, because a process number can be reused.
  until (set -o noclobber; echo "$$" >"${STATE}/launcher") 2>/dev/null; do
    if [[ "$(ps -o command= -p "$(cat "${STATE}/launcher")" 2>/dev/null)" == *"fleet.sh run ${PARENT}" ]]; then
      echo "error: a launcher for parent #${PARENT} already runs; see ./scripts/fleet.sh status ${PARENT}" >&2
      return 1
    fi
    rm "${STATE}/launcher"
  done
  rm -f "${STATE}"/*.retry
  echo "$RUNTIME" >"${STATE}/runtime"
  # Local observations must not wait for GitHub retries or long-running API calls.
  if [ "$RUNTIME" = process ]; then
    python3 "$FLEET_DIR/activity" "$STATE" "$$" &
    observer=$!
    trap 'kill "$observer" 2>/dev/null || true; wait "$observer" 2>/dev/null || true; rm -f "$gh_output"' EXIT
  fi
  github ignored label create ready --description "The fleet launcher can start this child" || true
  log "launcher started for parent #${PARENT}; FLEET_RUNTIME=${RUNTIME}; FLEET_MAX_WORKERS=${FLEET_MAX_WORKERS}; FLEET_MODEL=${FLEET_MODEL:-Copilot chooses}"
  if ! "${FLEET_DIR}/../status.sh" --no-open; then
    printf 'Warning: local status page unavailable; continuing without it.\n' >&2
  fi
  if [ "$RUNTIME" = container ]; then
    if ! github parent_issue api "repos/${REPO}/issues/${PARENT}" \
      || ! batch="$(jq -r 'any(.labels[]?; .name == "batch")' <<<"$parent_issue")"; then
      log "error: cannot verify container compatibility before session recovery"
      return 1
    fi
    if [ "$batch" = true ]; then
      if ! github has_large api "repos/${REPO}/issues/${PARENT}/sub_issues?per_page=100" \
        --jq 'any(.[]; any(.labels[]?; .name == "large"))'; then
        log "error: cannot verify container compatibility before session recovery"
        return 1
      fi
      if [ "$has_large" = true ]; then
        log "error: large issues in a batch require FLEET_RUNTIME=process"
        return 1
      fi
    fi
  fi
  while :; do
    # Sessions first: what a session did before it ended is then in GitHub's answer.
    if ! sessions="$(all_sessions)"; then
      log "The state of the sessions is unknown; waiting 1 minute"
      sleep 60
      continue
    fi
    while read -r number session; do
      if [ "$session" = running ]; then report_wait "$number" run
      elif [ -f "${STATE}/${number}.wait" ]; then rm -f "${STATE}/${number}.wait"; fi
    done <<<"$sessions"
    # Two requests per round. GitHub's limit is shared by everything the account does.
    if ! github parent_issue api "repos/${REPO}/issues/${PARENT}" \
      || ! parent="$(jq -er '.state | select(. == "open" or . == "closed")' <<<"$parent_issue")" \
      || ! batch="$(jq -r 'any(.labels[]?; .name == "batch")' <<<"$parent_issue")" \
      || ! github children api "repos/${REPO}/issues/${PARENT}/sub_issues?per_page=100"; then
      if [ "$invalid_login" = 0 ]; then log "GitHub did not answer; waiting 2 minutes"; fi
      sleep 120
      continue
    fi
    if [ "$batch" = true ] || [ -n "${FLEET_BATCH_PARENT:-}" ]; then
      printf '%s\n' "${FLEET_BATCH_PARENT:-$PARENT}" >"${STATE}/batch-parent"
    fi
    if [ -n "${FLEET_BATCH_PARENT:-}" ] \
      && jq -e 'any(.[]; (.sub_issues_summary.total // 0) > 0 or any(.labels[]?; .name == "large"))' \
        <<<"$children" >/dev/null; then
      log "error: a batch-launched parent cannot split a child issue (fourth issue level)"
      return 1
    fi
    if [ "$batch" = true ] && [ "$RUNTIME" = container ] \
      && jq -e 'any(.[]; any(.labels[]?; .name == "large"))' <<<"$children" >/dev/null; then
      log "error: large issues in a batch require FLEET_RUNTIME=process"
      return 1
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
    : >"${STATE}/waiting.next"
    running="$(awk -v parent="$PARENT" '$1 != parent && $2 == "running" { n++ } END { print n + 0 }' <<<"$sessions")"
    while IFS=$'\t' read -r number state ready issue_status blockers top_large; do
      [ -n "$number" ] || continue
      [ "$batch" = true ] || top_large=false
      session="$(awk -v n="$number" '$1 == n { print $2 }' <<<"$sessions")"
      if [ "$state" = open ] && { [ "$ready" = true ] || \
        { [ "$top_large" = true ] && [ -s "${STATE}/${number}.launcher.pid" ]; }; } \
        && [ "$issue_status" != blocked ] && [ "$parent" = open ]; then
        if [ "$session" != running ]; then
          if [ "$blockers" -gt 0 ]; then continue; fi
          waiting=1
          if [ "$top_large" = true ]; then
            if ! large_launcher_running "$number"; then
              if [ -s "${STATE}/${number}.launcher.pid" ]; then
                events="${events}The launcher for #${number} stopped and will resume. "
              fi
              start_large_launcher "$number" "$PARENT"
            fi
          else
            if [ "$batch" = true ] || [ -n "${FLEET_BATCH_PARENT:-}" ]; then
              running="$(batch_worker_count "${FLEET_BATCH_PARENT:-$PARENT}")"
            fi
            if [ "$running" -ge "$FLEET_MAX_WORKERS" ]; then
              wait_message="#${number} is ready and waits for a free place (${running} of ${FLEET_MAX_WORKERS} workers)"
              if [ ! -f "${STATE}/waiting" ] || ! grep -q "^#${number} " "${STATE}/waiting"; then
                log "$wait_message"
              fi
              printf '%s\n' "$wait_message" >>"${STATE}/waiting.next"
              continue
            fi
            worker_prompt="Deliver issue #${number} as the worker in docs/parent-issues.md. If it was started before, keep the finished work and continue. Nobody can answer questions. When you finish or are blocked, call task_complete. ${WORKER_NOTE}"
            if [ "$batch" = true ]; then
              worker_prompt="${worker_prompt} This is a batch issue with no parent branch; start from main."
            fi
            start "$number" "$worker_prompt $REVIEW_NOTE" || continue
            running=$((running + 1))
          fi
        elif [ "$(session "$number")" != running ]; then
          # It ended a moment ago, so the label can be a new request.
          waiting=1
          continue
        fi
        # After the start, so that a restart of the launcher cannot lose the child.
        if [ "$ready" = true ]; then
          github ignored issue edit "$number" --remove-label ready || log "#${number} label ready was not removed"
        fi
      elif [ "$session" = ended ]; then
        ended="${ended} ${number}"
        if [ "$state" = closed ]; then events="${events}Child #${number} is closed. "
        else events="${events}The worker for #${number} stopped before the issue was closed. Its last message: $(last_message "$number") "; fi
      elif [ "$session" = running ] && [ "$state" = closed ]; then
        finishing=$((finishing + 1))
      elif [ "$top_large" = true ] && [ "$state" = closed ] && large_launcher_running "$number"; then
        finishing=$((finishing + 1))
      elif [ "$session" = reported ] && [ "$state" = closed ] && [ "$parent" = open ]; then
        if due "cleanup-$number"; then remove "$number"; fi
      fi
    done < <(jq -r '.[] | [.number, .state, any(.labels[]?; .name == "ready"),
      ([.labels[]?.name | select(startswith("status:")) | ltrimstr("status:")] | first // "todo"),
      (.issue_dependencies_summary.blocked_by // 0), any(.labels[]?; .name == "large")] | @tsv' <<<"$children")

    mv "${STATE}/waiting.next" "${STATE}/waiting"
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
          log "STUCK: nothing is running and nothing can start. These issues wait:"
          while IFS= read -r reason; do log "  ${reason}"; done < <(waiting_children "$children")
          log "Last message: $(last_message "$PARENT") Logs: ${STATE}"
          return 1
        fi
        nudge=1
        events="Nothing is running and the parent is still open. Check every child and continue. "
      fi
      orchestrator_prompt="You are the orchestrator for parent issue #${PARENT}. Follow docs/parent-issues.md, including 'Run the children with the launcher'. The launcher already runs: do not start it. ${events}When you only wait for workers, call task_complete at once: without it, this session continues and the launcher cannot wake you. Nobody can answer questions."
      if [ "$batch" = true ]; then
        orchestrator_prompt="${orchestrator_prompt} This is a batch issue with no parent branch; start from main."
      fi
      if [ -n "$events" ] && start "$PARENT" "$orchestrator_prompt $REVIEW_NOTE"; then
        nudged="$nudge"
        for number in $ended; do
          log "#${number} reported to the orchestrator"
          mark_reported "$number" || true
        done
      fi
    fi
    sleep 30
  done
}

status() {
  local number parent_issue children nested_status state
  if [ "$RUNTIME" = process ]; then
    python3 "$FLEET_DIR/activity" "$STATE"
  else
    echo "Reviewer activity unknown: no local process event stream."
  fi
  if [ -f "${STATE}/waiting" ]; then cat "${STATE}/waiting"; fi
  session_numbers | sort -n | while read -r number; do
    state="$(session "$number")"
    printf '#%s %s\n' "$number" "$state"
    if [ "$state" = running ]; then report_wait "$number" status; fi
    events "$number" tool.execution_start | jq -Rrs '
      [split("\n")[] | fromjson?] | (last | select(. != null) | "  \(.timestamp[11:19]) \(.data.toolName) \(.data.arguments | objects | .description // .command // .path // "" | tostring | .[0:100] | gsub("\n"; " "))")' || true
    printf '  %s\n' "$(last_message "$number" | tr '\n' ' ' | cut -c1-250)"
  done
  github parent_issue api "repos/${REPO}/issues/${PARENT}" || return 1
  if jq -e 'any(.labels[]?; .name == "batch")' <<<"$parent_issue" >/dev/null; then
    github children api "repos/${REPO}/issues/${PARENT}/sub_issues?per_page=100" || return 1
    while IFS= read -r number; do
      printf '#%s (large child launcher)\n' "$number"
      nested_status="$("${FLEET_DIR}/../fleet.sh" status "$number")" || return 1
      nested_status="${nested_status//$'\n'/$'\n'  }"
      printf '  %s\n' "$nested_status"
    done < <(jq -r '.[] | select(any(.labels[]?; .name == "large")) | .number' <<<"$children")
  fi
}

"$1"

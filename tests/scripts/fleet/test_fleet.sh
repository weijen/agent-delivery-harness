#!/usr/bin/env bash
# fleet.sh starts ready children once, wakes the orchestrator, survives restarts
# and failures, and updates the board (issue #645). Docker, GitHub, the keychain
# and the clock are replaced; commands "in a container" run in a local folder.
# Workers without containers (issue #656) are real processes of a fake copilot.
# harness-sensor-trigger: relevant
# harness-sensor-depends: scripts/fleet.sh scripts/fleet/* scripts/lifecycle/project_status scripts/lifecycle/status_core scripts/lifecycle/status_report scripts/lifecycle/status.html scripts/lifecycle/boards/* scripts/lib/* scripts/validation/* profiles/* tests/src/test_fleet_*.py tests/scripts/fleet/lib/* tests/conftest.py pyproject.toml uv.lock .github/harness-identity.env
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
if [ "$#" -eq 0 ]; then
  # shellcheck source=tests/scripts/fleet/lib/run-parts.sh
  source "$ROOT/tests/scripts/fleet/lib/run-parts.sh"
  # shellcheck disable=SC2329 # called by fleet_run_parts
  fleet_python() {
    cd "$ROOT"
    exec env UV_FROZEN=1 UV_OFFLINE=1 uv run pytest -q \
      tests/src/test_fleet_activity.py tests/src/test_fleet_recovery.py
  }
  # shellcheck disable=SC2329 # called by fleet_run_parts
  fleet_containers() { exec bash "${BASH_SOURCE[0]}" --containers; }
  # shellcheck disable=SC2329 # called by fleet_run_parts
  fleet_processes() { exec bash "${BASH_SOURCE[0]}" --processes; }
  fleet_run_parts fleet_python fleet_containers fleet_processes
  echo "fleet checks passed"
  exit 0
fi
case "$*" in
  --containers|--processes) ;;
  *) echo "Invalid Fleet test part" >&2; exit 2 ;;
esac
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT
export W="${TMP_DIR}/world" REAL_DATE
REAL_DATE="$(command -v date)"
export FLEET_RUNTIME=container
unset FLEET_WAIT_MINUTES FLEET_RECOVER_ONCE
unset FLEET_BOARD FLEET_MAX_WORKERS FLEET_IMAGE FLEET_MODEL FLEET_REVIEW_MODEL FLEET_REPO_KEY FLEET_COPILOT_KEY COPILOT_GITHUB_TOKEN GH_TOKEN

fail() {
  cat "${W}/out" "${W}/sessions" "${W}/board" >&2 || true
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

mkdir -p "${TMP_DIR}/bin" "${TMP_DIR}/repo/scripts"
export W_ROOT="${TMP_DIR}/repo"
cp -R "${ROOT}/scripts/fleet" "${ROOT}/scripts/fleet.sh" "${TMP_DIR}/repo/scripts/"
cat >"${TMP_DIR}/repo/scripts/status.sh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[ "$*" = --no-open ] || exit 1
echo "file:///synthetic/status.html"
SH
chmod +x "${TMP_DIR}/repo/scripts/status.sh"
mkdir -p "${TMP_DIR}/repo/scripts/lifecycle"
cp -R "${ROOT}/scripts/lifecycle/"{project_status,status_core,boards} "${TMP_DIR}/repo/scripts/lifecycle/"
git -C "${TMP_DIR}/repo" init -q
git -C "${TMP_DIR}/repo" config user.name 'Harness Test'
git -C "${TMP_DIR}/repo" config user.email 'harness-test@example.invalid'
export FLEET_SETUP="${ROOT}/scripts/fleet/setup.sh"
mkdir "${TMP_DIR}/repo/.github"
echo 'HARNESS_GH_ACCOUNT=fixture' >"${TMP_DIR}/repo/.github/harness-identity.env"

cat >"${TMP_DIR}/bin/docker" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
echo "docker $*" >>"$W/calls"
case "$1" in
  inspect) [ -d "$W/box/$2" ] ;;
  start) [ -d "$W/box/$2" ] ;;
  ps)
    if [[ "$*" == *ancestor=* ]]; then cat "$W/image-users" 2>/dev/null || true; fi
    ls "$W/box" ;;
  image)
    case "$2" in
      inspect) [ -e "$W/image" ] ;;
      rm) rm "$W/image" ;;
    esac ;;
  build) [ ! -e "$W/build-fails" ]; touch "$W/image" ;;
  rm) rm -rf "${W:?}/box/$3" ;;
  cp) ;;
  run)
    [ -e "$W/image" ] || [[ "$*" == *project-image* ]]
    while [ "$1" != --name ]; do shift; done
    mkdir "$W/box/$2" ;;
  exec)
    shift; input=/dev/null
    while [[ "$1" == -* ]]; do
      case "$1" in
        -e) [ -n "${!2:-}" ] || { echo "empty $2" >&2; exit 1; }; shift ;;
        -i) input=/dev/stdin ;;
      esac
      shift
    done
    export HOME="$W/box/$1"; name="$1"; shift
    if [ "${2:-}" = /tmp/fleet-setup.sh ]; then
      # The real setup, with a local repository in place of GitHub.
      export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0="url.${W}/origin.insteadOf" \
        GIT_CONFIG_VALUE_0=https://github.com/example/project.git
      bash "$FLEET_SETUP" "${@:3}" <"$input"
    else
      if [[ "$*" == *'echo running'* ]] && [ -e "$W/probe-fails" ]; then exit 126; fi
      if [[ "$*" == *'cat ~/fleet/log.jsonl'* ]] && [ -e "$W/save-fails" ]; then exit 1; fi
      BOX="$name" "$@" <"$input"
    fi ;;
esac
SH
# A session runs while the file "running" exists.
cat >"${TMP_DIR}/bin/flock" <<'SH'
#!/usr/bin/env bash
if [ "$2" != -o ]; then [ ! -e "$HOME/fleet/running" ]; exit; fi
touch "$HOME/fleet/running"
printf 'session %s %s\n' "$BOX" "${*:4}" | tr '\n' ' ' >>"$W/sessions"; echo >>"$W/sessions"
echo '{"type":"assistant.message","data":{"content":"I need a decision"}}'
# Real sessions write thousands of streaming events after a message.
for ((i = 0; i < 500; i++)); do echo '{"type":"assistant.message_delta"}'; done
SH
cat >"${TMP_DIR}/bin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
echo "gh $*" >>"$W/calls"
if [ "$1 $2" = "auth token" ]; then cat "$W/token"; exit; fi
if [ "$1 $2" = "api user" ]; then echo fixture; exit; fi
if [ "$1 $2" = "api repos/example/project/issues/1" ] && [ -f "$W/token" ] &&
  { [ "${GH_TOKEN:-}" != "$(cat "$W/token")" ] || [ -e "$W/rejected" ]; }; then
  echo "gh: Bad credentials (HTTP 401) ${GH_TOKEN:-}" >&2
  echo '{"message":"Bad credentials"}'
  exit 1
fi
if [ -e "$W/github-down" ]; then echo "API rate limit exceeded" >&2; exit 1; fi
case "$1 $2" in
  "auth login") [ "$(cat)" = secret-of-fleet-project ] ;;
  "auth setup-git") ;;
  "repo view") echo example/project ;;
  "api repos/example/project") echo '{"private":false}' ;;
  api\ repos/example/project/issues/*/parent) echo '{"html_url":"https://github.com/example/project/issues/1"}' ;;
  api\ repos/example/project/issues/*/timeline*) echo '[[]]' ;;
  "api repos/example/project/issues/1")
    labels='[]'
    [ ! -e "$W/batch" ] || labels='[{"name":"batch"}]'
    jq -nc --arg state "$(cat "$W/parent")" --argjson labels "$labels" \
      '{state:$state,labels:$labels}' ;;
  "api repos/example/project/issues/1/sub_issues?per_page=100")
    # Things can change just before and just after GitHub answers.
    source "$W/world.sh"
    if [ "${3:-}" = --jq ]; then
      jq -s . "$W"/issues/* | jq -r "$4"
      exit 0
    fi
    round="$(cat "$W/round")"
    if [ "$(type -t "before_$round")" = function ]; then "before_$round"; fi
    jq -s . "$W"/issues/*
    if [ "$(type -t "after_$round")" = function ]; then "after_$round"; fi ;;
  api\ repos/example/project/issues/*/sub_issues?per_page=100)
    path="${2#repos/example/project/issues/}"
    number="${path%%/sub_issues*}"
    if [ -d "$W/nested/$number" ] && [ -n "$(find "$W/nested/$number" -type f -print -quit)" ]; then
      jq -s . "$W/nested/$number"/*
    else
      echo '[]'
    fi ;;
  api\ repos/example/project/issues/*/dependencies/blocked_by)
    path="${2#repos/example/project/issues/}"
    number="${path%/dependencies/blocked_by}"
    if [ "${3:-}" = --paginate ]; then echo '[[]]'
    elif [ -f "$W/dependencies/$number" ]; then cat "$W/dependencies/$number"; else echo '[]'; fi ;;
  api\ repos/example/project/issues/*)
    path="${2#repos/example/project/issues/}"
    if [ "$path" = 1 ]; then
      labels='[]'
      [ ! -e "$W/batch" ] || labels='[{"name":"batch"}]'
      jq -nc --arg state "$(cat "$W/parent")" --argjson labels "$labels" \
        '{state:$state,labels:$labels}'
    elif [ -f "$W/issues/$path" ]; then cat "$W/issues/$path"
    else echo "missing issue #$path" >&2; exit 1; fi ;;
  "issue edit")
    [ "$4 $5" = "--remove-label ready" ]
    issue_file="$W/issues/$3"
    if [ ! -f "$issue_file" ]; then
      issue_file="$(find "$W/nested" -type f -name "$3" -print -quit)"
    fi
    jq -c '.labels |= map(select(.name != "ready"))' "$issue_file" >"$W/new"; mv "$W/new" "$issue_file" ;;
  "label create") ;;
  "api graphql")
    jq -s '[{data:{node:{fields:{totalCount:length,nodes:map(if .name == "Harness status" then .options=[
      {id:"opt-todo",name:"To do"},{id:"opt-progress",name:"In progress"},
      {id:"opt-done",name:"Done"},{id:"opt-review",name:"In review"},
      {id:"opt-blocked",name:"Blocked"}] else . end)}}}}]' "$W/fields" ;;
  "project "*)
    [ ! -e "$W/board-down" ] || exit 1
    case "$2" in
      view) echo '{"id":"PROJECT"}' ;;
      field-create) jq -nc --arg name "$7" '{id:$name,name:$name}' | tee -a "$W/fields" ;;
      item-list) jq -s '{totalCount:length,items:.}' "$W/items" ;;
      item-add) jq -nc --arg id "item-${7##*/}" --arg url "$7" '{id:$id,content:{url:$url}}' | tee -a "$W/items" ;;
      item-edit)
        if [ "$9" = --single-select-option-id ]; then echo "$4 ${10}" >>"$W/board"; fi
        jq -c --arg id "$4" --arg key "$8" --arg value "${10}" \
          'if .id == $id then .[$key]=$value else . end' "$W/items" >"$W/new"
        mv "$W/new" "$W/items" ;;
    esac ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
SH
# Like secret-tool on Linux, this prints no newline.
# shellcheck disable=SC2016 # written to the fake command
printf '#!/usr/bin/env bash\nprintf "secret-of-%%s" "$3"\n' >"${TMP_DIR}/bin/security"
# The clock moves only when the launcher sleeps; then the scenario's next step runs.
cat >"${TMP_DIR}/bin/date" <<'SH'
#!/usr/bin/env bash
if [ "$*" = +%s ]; then cat "$W/clock"; else exec "$REAL_DATE" "$@"; fi
SH
cat >"${TMP_DIR}/bin/sleep" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
command="$(ps -o command= -p "$PPID")"
case "$command" in
  *"fleet.sh run 1") ;;
  *) exec /bin/sleep 0.05 ;;
esac
echo $(($(cat "$W/clock") + $1)) >"$W/clock"
echo "sleep $1" >>"$W/calls"
round=$(($(cat "$W/round") + 1)); echo "$round" >"$W/round"
if [ "$round" -gt 60 ]; then echo "the launcher never stopped" >&2; kill "$PPID"; fi
source "$W/world.sh"
"step_$round" 2>/dev/null || [ "$(type -t "step_$round")" != function ]
SH
chmod +x "${TMP_DIR}/bin/"*
export PATH="${TMP_DIR}/bin:${PATH}"

stop_test_launchers() {
  local pid_file pid command
  for pid_file in "${TMP_DIR}/repo/.copilot-tracking/fleet/"*/*.launcher.pid; do
    [ -s "$pid_file" ] || continue
    read -r pid <"$pid_file"
    command="$(ps -o command= -p "$pid" 2>/dev/null || true)"
    if [[ "$command" == *"${TMP_DIR}/repo/"*fleet.sh\ run\ * ]]; then
      kill "$pid" 2>/dev/null || true
    fi
  done
}

stop_test_sessions() {
  local pid command
  while read -r pid command; do
    if [[ "$command" == *"${TMP_DIR}/bin/copilot"* ]]; then
      kill "$pid" 2>/dev/null || true
    fi
  done < <(ps -ax -o pid= -o command=)
}

trap 'stop_test_launchers; stop_test_sessions; rm -rf "${TMP_DIR}"' EXIT

new_world() {
  stop_test_launchers
  stop_test_sessions
  /bin/sleep 0.2
  rm -rf "$W" "${TMP_DIR}/repo/.copilot-tracking"
  mkdir -p "$W/box" "$W/issues"
  echo 1000 >"$W/clock"; echo 0 >"$W/round"; echo open >"$W/parent"
  touch "$W/sessions" "$W/board" "$W/calls" "$W/fields" "$W/items"
  git init -q "$W/origin"
  git -C "$W/origin" config maintenance.auto false # no background work while it is cloned
  mkdir "$W/origin/.github"; touch "$W/origin/.github/keep"
  git -C "$W/origin" add .
  git -C "$W/origin" -c user.name=T -c user.email=t@example.invalid -c commit.gpgsign=false commit -qm seed
  cat >"$W/world.sh" <<'SH'
issue() { # <number> <state> <open blockers> <labels...>
  local number="$1" state="$2" blockers="$3" target_dir="${ISSUE_DIR:-$W/issues}" nested_count=0
  shift 3
  if [ -d "$W/nested/$number" ]; then
    nested_count="$(find "$W/nested/$number" -type f -print | wc -l | tr -d ' ')"
  fi
  mkdir -p "$target_dir"
  jq -nc --argjson n "$number" --arg s "$state" --argjson b "$blockers" \
    --argjson nested "$nested_count" '{number:$n, state:$s, title:"Example \($n)",
    labels:($ARGS.positional | map({name:.})), html_url:"https://github.com/example/project/issues/\($n)",
    issue_dependencies_summary:{blocked_by:$b},
    sub_issues_summary:{total:$nested,completed:0,percent_completed:0}}' --args "$@" >"$target_dir/$number"
}
nested_issue() { # <parent> <number> <state> <open blockers> <labels...>
  local parent="$1" ISSUE_DIR="$W/nested/$1"
  shift
  issue "$@"
  local parent_file nested_count
  parent_file="$(find "$W/issues" "$W/nested" -type f -name "$parent" -print -quit)"
  if [ -n "$parent_file" ]; then
    nested_count="$(find "$W/nested/$parent" -type f -print | wc -l | tr -d ' ')"
    jq -c --argjson count "$nested_count" '.sub_issues_summary.total = $count' \
      "$parent_file" >"$W/new"
    mv "$W/new" "$parent_file"
  fi
}
ends() { rm "$W/box/fleet-project-$1/fleet/running"; }
SH
  # shellcheck source=/dev/null
  source "$W/world.sh"
}
# Later steps may use issue and ends, and run after each round of the launcher.
steps() { cat >>"$W/world.sh"; }
fleet() { "${TMP_DIR}/repo/scripts/fleet.sh" "$@" >>"$W/out" 2>&1; }
started() { grep -c "^session fleet-project-$1 " "$W/sessions" || true; }
expect_started() {
  [ "$(started "$1")" = "$2" ] || fail "#$1 started $(started "$1") times, not $2"
}
expect_review_model() {
  if grep -Fv -- "code-review-subagent: model=$1." "$W/sessions"; then
    fail "a session did not receive review model $1"
  fi
}

if [ "$1" = --containers ]; then
new_world
issue 2 open 0 ready; issue 3 open 0 ready; issue 4 open 0 ready
steps <<'SH'
tool() {
  jq -nc --arg t "$(cat "$W/clock")" --arg cmd "$2" --arg desc "$3" \
    '{type:"tool.execution_start",timestamp:($t|tonumber|todateiso8601),
      data:{toolCallId:$t,toolName:"bash",arguments:{command:$cmd,description:$desc}}}' >>"$W/box/fleet-project-$1/fleet/log.jsonl"
}
step_1() {
  tool 1 'sleep 600' 'Wait for workers'
  tool 2 'sleep 600' 'Wait for free CPU'
  tool 3 'sleep 60' 'Wait for tests'
  tool 4 './scripts/run-sensors.sh --gate pre-pr' 'Wait for final gate'
  echo 1100 >"$W/clock"
}
step_2() {
  tool 3 'git diff' 'Inspect work'
  echo '{"type":"tool.execution_complete","timestamp":"1970-01-01T00:18:49Z","data":{"toolCallId":"1030"}}' >>"$W/box/fleet-project-4/fleet/log.jsonl"
  tool 4 'sleep 900' 'Wait for final gate'
  echo '{"type":"tool.execution_complete","timestamp":"1970-01-01T00:18:49Z","data":{"toolCallId":"1030"}}' >>"$W/box/fleet-project-2/fleet/log.jsonl"
  echo '{"type":"tool.execution_start","timestamp":"1970-01-01T00:18:50Z","data":{"toolName":"read_bash","toolCallId":"read","arguments":{"delay":120}}}' >>"$W/box/fleet-project-2/fleet/log.jsonl"
  echo 1160 >"$W/clock"
}
step_3() {
  # Only the continuation is still in the event window.
  log="$W/box/fleet-project-2/fleet/log.jsonl"
  tail -n 1 "$log" >"$W/recent"; mv "$W/recent" "$log"
  "$W_ROOT/scripts/fleet.sh" status 1 >"$W/status"
}
step_4() { tool 2 'git status' 'Check changes'; tool 2 'sleep 300' 'Wait for CI'; echo 1330 >"$W/clock"; }
step_5() { cp "$W/out" "$W/early"; echo 1931 >"$W/clock"; }
step_6() { "$W_ROOT/scripts/fleet.sh" status 1 >"$W/late"; echo closed >"$W/parent"; ends 1; ends 2; ends 3; ends 4; }
SH
FLEET_WAIT_MINUTES=2 fleet run 1 || fail "wait reporting interrupted work"
grep -q 'file:///synthetic/status.html' "$W/out" || fail "launcher did not print the status link"
for output in "$W/early" "$W/status"; do
  grep -Ei '#1 .*2 min.*workers' "$output" >/dev/null || fail "missing orchestrator wait"
  grep -Ei '#2 .*2 min.*free CPU' "$output" >/dev/null || fail "missing worker wait"
  if grep -Ei '#[34] .* min.*(tests|gate)' "$output"; then fail "active work or budgeted gate reported"; fi
done
for output in "$W/out" "$W/late"; do
  grep -Eq '#4 waiting .*final gate' "$output" || fail "missing over-budget wait"
done
[ "$(grep -Ec '#[0-9]+ waiting ' "$W/out")" = 4 ] || fail "expected one report per wait episode"
grep -Eq '#2 waiting .*CI' "$W/out" || fail "new wait not reported"
expect_started 1 1; expect_started 2 1

new_world
mkdir -p "$W_ROOT/scripts/lib"
cp "$ROOT/scripts/lib/github-identity-lib.sh" "$W_ROOT/scripts/lib/"
echo HARNESS_GIT_EMAIL=fixture@example.invalid >>"$W_ROOT/.github/harness-identity.env"
echo synthetic-first >"$W/token"
issue 2 open 0 ready
steps <<'SH'
step_1() { echo synthetic-second >"$W/token"; }
step_2() { touch "$W/rejected"; }
step_3() { rm "$W/rejected"; ends 1; ends 2; echo closed >"$W/parent"; }
SH
fleet run 1 || fail "renewal interrupted launcher"
expect_started 2 1
[ "$(grep -c '^gh auth token ' "$W/calls")" = 3 ] || fail "expected startup and one refresh per rejection"
[ "$(grep -c '^gh api repos/example/project/issues/1$' "$W/calls")" = 7 ] || fail "expected one retry per 401"
grep -Ei 'invalid.*login.*gh auth login' "$W/out" >/dev/null || fail "missing login advice"
if grep -Eq 'synthetic-|GitHub did not answer' "$W/out" "$W_ROOT/.copilot-tracking/fleet/1/events.log"; then
  fail "credential disclosed or login mistaken for outage"
fi
rm "$W_ROOT/scripts/lib/github-identity-lib.sh"
echo HARNESS_GH_ACCOUNT=fixture >"$W_ROOT/.github/harness-identity.env"

# --- A complete parent: parallel, blocked, stopped, continued, closed --------------
new_world
issue 2 open 0 ready status:todo; issue 3 open 0 ready status:todo; issue 4 open 1 ready status:todo
steps <<'SH'
step_1() { issue 2 open 0 status:in-progress; cp "$W/box/fleet-project-2/repo/.github/harness-identity.env" "$W/identity"; cp "$W/sessions" "$W/first-sessions"; ends 1; }
step_2() { ends 3; }
step_3() { issue 3 open 0 ready status:in-progress; ends 1; }
step_4() { ends 2; issue 2 closed 0 status:done; issue 4 open 0 ready status:todo; }
step_5() { ends 3; ends 4; ends 1; issue 3 closed 0 status:done; issue 4 closed 0 status:done; }
step_7() { echo closed >"$W/parent"; ends 1; }
SH
FLEET_BOARD=7 fleet run 1 || fail "the launcher did not finish with the parent"
expect_review_model claude-opus-5.6
if grep -Fv -- ' --model gpt-6.3-astra ' "$W/sessions"; then
  fail "a new or continued session did not use the default model"
fi
grep -Fq 'FLEET_MODEL=gpt-6.3-astra' "${TMP_DIR}/repo/.copilot-tracking/fleet/1/events.log" \
  || fail "the startup log omitted the default model"
[ "$(cut -d' ' -f2 "$W/first-sessions" | sort | paste -sd' ' -)" = 'fleet-project-1 fleet-project-2 fleet-project-3' ] \
  || fail "the first round did not start the orchestrator and exactly the two free children"
if grep -Fq 'This is a batch issue' "$W/first-sessions"; then
  fail "an ordinary parent received batch instructions"
fi
expect_started 2 1; expect_started 3 2; expect_started 4 1
[ "$(cat "$W/identity")" = HARNESS_GH_ACCOUNT=fixture ] \
  || fail "the container did not get the identity file"
grep -Eq '^session fleet-project-3 copilot --continue ' "$W/sessions" || fail "the stopped worker did not continue"
grep -Fq 'The worker for #3 stopped before the issue was closed. Its last message: I need a decision' "$W/sessions" \
  || fail "the orchestrator was not told about the stopped worker"
[ "$(grep -o 'Child #2 is closed' "$W/sessions" | wc -l | tr -d ' ')" = 1 ] || fail "a closed child was not reported once"
grep -Fxq 'item-2 opt-progress' "$W/board" || fail "the board misses a running child"
grep -Fxq 'item-4 opt-done' "$W/board" || fail "the board misses a closed child"
[ "$(sort "$W/board" | uniq -d)" = '' ] || fail "the board was updated without a change"
if grep -Fq 'secret-of' "$W/calls" "$W/out" "$W/sessions" || grep -RFq 'secret-of' "${TMP_DIR}/repo/.copilot-tracking"; then
  fail "a secret appears in arguments or logs"
fi
# Nothing is left of a finished parent except the logs.
before_close="$(sed '/Parent #1 is closed/q' "$W/out")"
grep -Fq '#2 container removed' <<<"$before_close" || fail "a finished child stays until the end"
[ -z "$(ls "$W/box")" ] && [ ! -e "$W/image" ] || fail "containers or the image are left"
for i in 1 2 3 4; do grep -q 'I need a decision' "${TMP_DIR}/repo/.copilot-tracking/fleet/1/$i.log.jsonl" || fail "the log of #$i is not saved"; done
git -C "${TMP_DIR}/repo" check-ignore -q .copilot-tracking/fleet/1/2.log.jsonl || fail "a session log can be committed by accident"
docker_run_calls="$(grep '^docker run' "$W/calls" || true)"
if grep -Eq -- '-v|--volume|--mount|--privileged|docker.sock' <<<"$docker_run_calls"; then fail "a container can reach the host"; fi
if grep '^sleep' "$W/calls" | awk '$2 < 30 { bad=1 } END { exit !bad }'; then fail "GitHub is asked too often"; fi

# --- Batch: prompt both roles, respect dependencies, and resume without duplicates -----
new_world
issue 2 open 0 ready status:todo; issue 3 open 0 ready status:todo; issue 4 open 1 ready status:todo
touch "$W/batch"
steps <<'SH'
step_1() { cp "$W/sessions" "$W/batch-first-sessions"; kill "$PPID"; }
step_2() {
  cp "$W/sessions" "$W/batch-restart-sessions"
  ends 2; ends 3
  issue 2 closed 0 status:done; issue 3 closed 0 status:done
  issue 4 open 0 ready status:todo
}
step_3() {
  ends 4
  issue 4 closed 0 status:done
  echo closed >"$W/parent"
  ends 1
}
SH
if fleet run 1; then fail "the batch launcher was not interrupted"; fi
expect_started 2 1; expect_started 3 1; expect_started 4 0
parent_prompt="$(grep '^session fleet-project-1 ' "$W/batch-first-sessions" || true)"
worker_prompt="$(grep '^session fleet-project-2 ' "$W/batch-first-sessions" || true)"
[ -n "$parent_prompt" ] || fail "the batch orchestrator did not start"
[ -n "$worker_prompt" ] || fail "an independent batch worker did not start"
grep -Fq 'batch issue' <<<"$parent_prompt" || fail "the orchestrator was not told this is a batch"
grep -Fq 'no parent branch' <<<"$parent_prompt" || fail "the orchestrator was not told there is no parent branch"
grep -Fq 'from main' <<<"$parent_prompt" || fail "the orchestrator was not told to use main"
grep -Fq 'batch issue' <<<"$worker_prompt" || fail "the worker was not told this is a batch"
grep -Fq 'no parent branch' <<<"$worker_prompt" || fail "the worker was not told there is no parent branch"
grep -Fq 'from main' <<<"$worker_prompt" || fail "the worker was not told to use main"
fleet run 1 || fail "the batch launcher did not resume"
[ -z "$(grep '^session fleet-project-4 ' "$W/batch-restart-sessions" || true)" ] \
  || fail "the dependent issue started before its blocker closed"
expect_started 2 1; expect_started 3 1; expect_started 4 1

# --- Containers reject batches with large issues before starting sessions --------------
new_world
touch "$W/batch"
issue 2 open 0 ready large status:todo
# A previous container session may be stopped after a reboot. The runtime's
# all_sessions probe must not restart it before the large-child check rejects
# this unsupported combination.
mkdir -p "$W/box/fleet-project-99/fleet"
touch "$W/box/fleet-project-99/fleet/running"
if FLEET_RUNTIME=container fleet run 1; then fail "a container batch accepted a large issue"; fi
grep -Fq 'large issues in a batch require FLEET_RUNTIME=process' "$W/out" \
  || fail "container rejection did not explain the required runtime"
[ ! -s "$W/sessions" ] || fail "the container batch started a session before rejection"
if grep -q '^docker run ' "$W/calls"; then fail "the container batch started a container before rejection"; fi
if grep -q '^docker start fleet-project-99$' "$W/calls"; then
  fail "the container batch restarted a stopped session before rejection"
fi

# --- Stop reason: do not start blocked issues; report the answer and dependency ----
new_world
issue 2 open 0 ready status:blocked; issue 4 open 1 ready status:todo
touch "$W/batch"
mkdir -p "$W/dependencies"
jq -nc --arg url "https://github.com/example/project/issues/2" \
  '[{number:2,state:"open",html_url:$url}]' >"$W/dependencies/4"
steps <<'SH'
step_1() { ends 1; [ ! -e "$W/box/fleet-project-2/fleet/running" ] || ends 2; }
step_2() { ends 1; }
step_3() { ends 1; }
SH
if fleet run 1; then fail "the blocked batch did not stop"; fi
expect_started 2 0
expect_started 4 0
grep -Fq 'STUCK: nothing is running and nothing can start' "$W/out" \
  || fail "the stopped batch was not reported"
grep -Fq '#2 waits for your answer' "$W/out" || fail "the owner-answer blocker was not reported"
grep -Fq '#4 waits for #2' "$W/out" || fail "the open dependency was not reported"
grep -Fq '#2 waits for your answer: https://github.com/example/project/issues/2' "$W/out" \
  || fail "the owner-answer issue link was not reported"
grep -Fq '#4 waits for #2: https://github.com/example/project/issues/4' "$W/out" \
  || fail "the dependent issue link was not reported"
grep -Fq 'Logs:' "$W/out" || fail "the logs path was not reported"

# --- Restart: nothing starts twice, and nothing that happened is lost ---------------
new_world
issue 2 open 0 ready
steps <<'SH'
step_1() { kill "$PPID"; }
step_2() { ends 1; }
step_3() { echo closed >"$W/parent"; ends 1; }
SH
if fleet run 1; then fail "the launcher was not interrupted"; fi
issue 2 closed 0 ready
rm "$W/box/fleet-project-2/fleet/running"
fleet run 1 || fail "the restarted launcher failed"
expect_started 2 1
grep -Fq 'Child #2 is closed' "$W/sessions" || fail "an end during the restart was lost"
# A label that remained after a start does not start the child again.
new_world
issue 2 open 0 ready
mkdir -p "$W/box/fleet-project-2/fleet"; touch "$W/box/fleet-project-2/fleet/running"
steps <<'SH'
step_1() { echo closed >"$W/parent"; ends 1; }
SH
fleet run 1 || fail "the launcher failed with a running child"
expect_started 2 0
if grep -q ready "$W/issues/2"; then fail "the remaining label was not removed"; fi

# --- Changes while the launcher looks around ------------------------------------------
new_world
issue 2 open 0 ready
steps <<'SH'
step_1() { ends 1; }
after_2() { issue 2 closed 0; ends 2; }
step_4() { ends 1; }
step_5() { issue 3 open 0; }
after_6() { issue 3 open 0 ready; ends 1; }
before_8() { ends 3; issue 3 open 0 ready; }
step_10() { echo closed >"$W/parent"; }
SH
fleet run 1 || fail "the launcher stopped although a child was ready"
if grep -Fq 'worker for #2 stopped' "$W/sessions"; then fail "a closed child was reported as stopped"; fi
grep -Fq 'Child #2 is closed' "$W/sessions" || fail "a closed child was not reported"
expect_started 3 2

# --- What cleanup must not touch, and a cleanup that was interrupted -------------------
new_world
echo closed >"$W/parent"
issue 2 closed 0; issue 3 open 0; issue 4 closed 0
for i in 1 2 3 4; do mkdir -p "$W/box/fleet-project-$i/fleet"; echo '{}' >"$W/box/fleet-project-$i/fleet/log.jsonl"; done
touch "$W/image" "$W/box/fleet-project-4/fleet/running" "$W/save-fails"
steps <<'SH'
step_1() { ls "$W/box" >"$W/while-running"; ends 4; }
SH
fleet run 1 || fail "a failed cleanup made a finished parent fail"
[ "$(grep -c . "$W/while-running")" = 4 ] || fail "cleanup did not wait for a running session"
if [ "$(find "$W/box" -mindepth 1 -maxdepth 1 | wc -l | tr -d ' ')" != 4 ]; then fail "a container was removed without its log"; fi
grep -Fq '#2 container stays: its session runs, or its log was not saved' "$W/out" || fail "the failed cleanup was not reported"
rm "$W/save-fails"
# Docker does not answer the question whether the session runs.
touch "$W/probe-fails" "$W/box/fleet-project-1/fleet/running"
fleet run 1 || fail "an unanswered question made a finished parent fail"
[ -e "$W/box/fleet-project-1" ] || fail "a running session was deleted because Docker did not answer"
[ ! -e "$W/box/fleet-project-2" ] || fail "an earlier failure still delays the last cleanup"
mkdir -p "$W/box/fleet-project-2/fleet"; echo '{}' >"$W/box/fleet-project-2/fleet/log.jsonl"
rm "$W/probe-fails" "$W/box/fleet-project-1/fleet/running"
echo other-project >"$W/image-users"
touch "$W/box/fleet-project-2/fleet/reported"
: >"$W/out"
fleet run 1 || fail "the second cleanup failed"
[ "$(ls "$W/box")" = fleet-project-3 ] || fail "the second cleanup is wrong: $(ls "$W/box")"
[ -e "$W/image" ] || fail "an image in use was removed"
if grep -q 'container stays' "$W/out"; then fail "a removed container was reported as kept"; fi
rm -rf "$W/box/fleet-project-3" "$W/image-users"
FLEET_IMAGE=project-image fleet run 1 || fail "cleanup with a project image failed"
if grep -q 'docker image rm project-image' "$W/calls" || [ ! -e "$W/image" ]; then fail "a project image was removed"; fi

# --- Failures: setup, GitHub, the board, a limit, and nothing left to do -------------
new_world
issue 2 open 0 ready status:todo; issue 3 open 0 ready status:todo
touch "$W/build-fails" "$W/board-down"
steps <<'SH'
step_10() { rm "$W/build-fails"; }
step_20() { touch "$W/github-down"; }
step_22() { rm "$W/github-down"; }
step_29() { cp "$W/sessions" "$W/limited"; }
step_30() { ends 2; issue 2 closed 0; }
step_31() { ends 1; }
step_33() { ends 3; issue 3 closed 0; ends 1; }
step_36() { ends 1; }
step_37() { ends 1; }
SH
if FLEET_BOARD=7 FLEET_MAX_WORKERS=1 fleet run 1; then fail "a parent that cannot continue was reported as finished"; fi
[ "$(grep -c '#2 container setup failed' "$W/out")" -le 4 ] || fail "setup is retried without increasing waits"
expect_started 2 1; expect_started 3 1
if grep -q 'fleet-project-3 ' "$W/limited"; then fail "the limit was ignored"; fi
grep -Fq 'GitHub did not answer' "$W/out" || fail "GitHub's limit was not reported"
grep -Fq 'The board was not updated; work continues' "$W/out" || fail "the missing board was not reported"
[ "$(grep -c 'gh project view' "$W/calls")" -le 8 ] || fail "the board is retried too often"
grep -Fq 'STUCK: nothing is running and nothing can start' "$W/out" || fail "the end was not explained"

# The orchestrator does not take one of the five default worker slots.
new_world
for i in 2 3 4 5 6 7; do issue "$i" open 0 ready; done
steps <<'SH'
step_1() { cp "$W/sessions" "$W/first-sessions"; }
step_2() { "$W_ROOT/scripts/fleet.sh" status 1 >"$W/full"; ends 2; issue 2 closed 0; }
step_3() { "$W_ROOT/scripts/fleet.sh" status 1 >"$W/started"; echo closed >"$W/parent"; ends 1; }
SH
fleet run 1 || fail "the launcher failed at the default limit"
[ "$(cut -d' ' -f2 "$W/first-sessions" | sort | paste -sd' ' -)" = \
  'fleet-project-1 fleet-project-2 fleet-project-3 fleet-project-4 fleet-project-5 fleet-project-6' ] \
  || fail "the sixth ready worker must wait for a free slot"
expect_started 7 1
events="${TMP_DIR}/repo/.copilot-tracking/fleet/1/events.log"
grep -q 'launcher started .*FLEET_MAX_WORKERS=5' "$events" \
  || fail "the startup log omitted the default worker limit"
wait_message='#7 is ready and waits for a free place (5 of 5 workers)'
[ "$(grep -Fc "$wait_message" "$events")" = 1 ] || fail "the wait must be logged once across both rounds"
grep -Fxq "$wait_message" "$W/full" || fail "status omitted the waiting child"
if grep -Fq "$wait_message" "$W/started"; then fail "status still shows a running child as waiting"; fi

# The limit counts a running child that comes later in the list.
new_world
issue 2 open 0 ready; issue 3 open 0
mkdir -p "$W/box/fleet-project-3/fleet"; touch "$W/box/fleet-project-3/fleet/running"
steps <<'SH'
step_2() { echo closed >"$W/parent"; ends 1; }
SH
FLEET_MODEL='' FLEET_REVIEW_MODEL='' FLEET_MAX_WORKERS=1 fleet run 1 || fail "the launcher failed at its limit"
expect_review_model 'current session'
if grep -Fq -- ' --model' "$W/sessions"; then fail "an empty model did not leave the choice to Copilot"; fi
expect_started 2 0

fleet status 1 || fail "status failed"
recent_status="$(tail -4 "$W/out")"
grep -Fq '#3 ' <<<"$recent_status" || fail "status does not show the workers"

exit 0
fi

# --- Without containers: every session is a process on this computer ------------------
# Docker, the keychain and flock must not be needed.
for tool in docker security secret-tool flock; do
  # shellcheck disable=SC2016 # written to the fake command
  printf '#!/usr/bin/env bash\necho "%s $*" >>"$W/forbidden"; exit 1\n' "$tool" >"${TMP_DIR}/bin/$tool"
  chmod +x "${TMP_DIR}/bin/$tool"
done
unset FLEET_RUNTIME
# A session is a process that lives until its file in "alive" is gone.
cat >"${TMP_DIR}/bin/copilot" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
[ "$1" = --session-id ]
number="$(sed -E 's/.*(issue|parent issue) #([0-9]+).*/\2/' <<<"$(tr '\n' ' ' <<<"$4")")"
line="$(printf '%s %s token=%s %s' "$number" "$2" "${GH_TOKEN:-none}" "${*:4}" | tr '\n' ' ')"
echo "$line" >>"$W/sessions"
echo '{"type":"assistant.message","data":{"content":"I need a decision"}}'
touch "$W/alive/$number"
while [ -e "$W/alive/$number" ]; do /bin/sleep 0.05; done
SH
chmod +x "${TMP_DIR}/bin/copilot"
D="${TMP_DIR}/repo/.copilot-tracking/fleet/1"; export D
process_world() {
  new_world
  mkdir "$W/alive"
  steps <<'SH'
gone() {
  local id
  id="$(cat "$W_ROOT/.copilot-tracking/fleet/${2:-1}/$1/id")" || return 1
  [ -n "$id" ] || return 1
  for _ in {1..200}; do pgrep -f -- "--session-id $id" >/dev/null || return 0; /bin/sleep 0.05; done
  return 1
}
up() { for _ in {1..200}; do [ ! -e "$W/alive/$1" ] || return 0; /bin/sleep 0.05; done; return 1; }
ends() { up "$1" || return 1; rm "$W/alive/$1" || return 1; gone "$1" "${2:-1}"; }
SH
  # shellcheck source=/dev/null
  source "$W/world.sh"
}
trap 'stop_test_launchers; stop_test_sessions; rm -rf "${W}/alive"; /bin/sleep 0.2; rm -rf "${TMP_DIR}"' EXIT
sessions_of() { awk -v n="$1" '$1 == n { print $2 }' "$W/sessions"; }
expect_process_started() {
  local count
  count="$(sessions_of "$1" | wc -l | tr -d ' ')"
  [ "$count" = "$2" ] || fail "#$1 started $count times, not $2"
}

# The reviewer ends while both the delivering session and the coordinator are alive.
process_world
issue 2 open 0 ready status:in-review
steps <<'SH'
step_1() {
  up 1; up 2
  mkdir -p "$W_ROOT/.copilot-tracking/issues/issue-02"
  stamp="$("$REAL_DATE" -u '+%Y-%m-%dT%H:%M:%SZ')"
  echo "{\"timestamp\":\"$stamp\",\"harness.issue\":2,\"harness.commit\":\"abcdef1\",\"gen_ai.tool.name\":\"create-pr.prepare\",\"harness.outcome\":\"pass\"}" >"$W_ROOT/.copilot-tracking/issues/issue-02/trace.jsonl"
  cat >>"$D/2/log.jsonl" <<JSON
{"type":"subagent.started","timestamp":"$stamp","agentId":"a1","data":{"agentName":"code-review-subagent","toolCallId":"r1"}}
{"type":"subagent.failed","timestamp":"$stamp","agentId":"a1","data":{"toolCallId":"other","error":"unrelated"}}
{"type":"subagent.failed","timestamp":"$stamp","agentId":"a1","data":{"toolCallId":"r1","error":"private-message"}}
JSON
  for _ in {1..160}; do
    grep -q '#2.*Review interrupted' "$D/events.log" && break
    /bin/sleep 0.1
  done
  "$W_ROOT/scripts/fleet.sh" status 1 >"$W/review-status"
  grep -q '#2.*Review interrupted.*abcdef1' "$W/review-status" || return 1
  [ -f "$W/alive/2" ] || return 1
  tail -1 "$D/2/log.jsonl" >"$W/repeated"
  cat "$W/repeated" >>"$D/2/log.jsonl"
  kill "$PPID"
}
step_2() {
  up 2
  ends 2; ends 1; issue 2 closed 0; echo closed >"$W/parent"
}
SH
if fleet run 1; then fail "interrupted launcher did not stop"; fi
grep -q '#2.*Review interrupted.*abcdef1' "$W/review-status" || fail "missed the interrupted review"
fleet run 1 || fail "could not resume observation"
[ "$(grep -c '#2.*Review interrupted' "$D/events.log")" = 1 ] || fail "duplicate incident"
if grep -q 'private-message' "$D/events.log" "$D/activity.json"; then fail "review payload copied"; fi
expect_process_started 2 1

# --- Large batch parents share process workers and survive both launcher restarts -----
process_world
mkdir -p "$W/nested/2" "$W/nested/3"
nested_issue 2 5 open 0 ready status:todo
nested_issue 3 7 open 0 ready status:todo
issue 2 open 0 ready large status:todo; issue 3 open 0 large status:todo
touch "$W/batch"
steps <<'SH'
step_1() {
  for _ in {1..100}; do
    grep -q '^2 ' "$W/sessions" && grep -q '^5 ' "$W/sessions" && break
    /bin/sleep 0.05
  done
  cp "$W/sessions" "$W/nested-first-sessions"
  launcher="$(cat "$D/2.launcher.pid")"
  kill "$launcher"
  for _ in {1..100}; do
    ps -p "$launcher" >/dev/null 2>&1 || break
    /bin/sleep 0.05
  done
  issue 3 open 0 ready large status:todo
  kill "$PPID"
}
step_2() {
  for _ in {1..100}; do
    grep -q '^3 ' "$W/sessions" && break
    /bin/sleep 0.05
  done
  cp "$W/sessions" "$W/nested-restarted-sessions"
  "$W_ROOT/scripts/fleet.sh" status 1 >"$W/nested-status"
  ends 5 2 || return 1; nested_issue 2 5 closed 0 status:done
  issue 2 closed 0 large status:done; ends 2
  for _ in {1..100}; do
    grep -q '^7 ' "$W/sessions" && break
    /bin/sleep 0.05
  done
  cp "$W/sessions" "$W/nested-after-slot-saved"
  ends 7 3 || return 1; nested_issue 3 7 closed 0 status:done
  issue 3 closed 0 large status:done; ends 3
  for launcher in "$(cat "$D/2.launcher.pid")" "$(cat "$D/3.launcher.pid")"; do
    for _ in {1..100}; do
      ps -p "$launcher" >/dev/null 2>&1 || break
      /bin/sleep 0.05
    done
  done
  echo closed >"$W/parent"; ends 1
}
SH
if FLEET_MAX_WORKERS=1 fleet run 1; then fail "the batch launcher was not interrupted"; fi
grep -q '^2 .*parent issue #2' "$W/nested-first-sessions" \
  || fail "the large child did not start its orchestrator"
grep -q '^5 ' "$W/nested-first-sessions" \
  || fail "the large child's worker did not start"
if grep -q '^5 .*start from main' "$W/nested-first-sessions"; then
  fail "a child of a large issue was told to start from main"
fi
fleet status 1 || fail "status failed while the batch launcher was stopped"
grep -Fq '#2 (large child launcher)' "$W/out" || fail "status omitted the large child launcher"
grep -Fq '  #5 ' "$W/out" || fail "status omitted the nested worker"
FLEET_MAX_WORKERS=1 fleet run 1 || fail "the restarted batch launchers failed"
expect_process_started 2 1; expect_process_started 3 1
expect_process_started 5 1; expect_process_started 7 1
if grep -q '^7 ' "$W/nested-restarted-sessions"; then
  fail "the second large issue exceeded the shared worker limit"
fi
grep -q '^7 ' "$W/nested-after-slot-saved" \
  || fail "the second large issue did not start after the shared slot was free"

# --- A dependency on a large issue waits for its parent to close -----------------------
process_world
mkdir -p "$W/nested/2"
nested_issue 2 5 open 0 ready status:todo
issue 2 open 0 ready large status:todo; issue 3 open 1 ready status:todo
touch "$W/batch"
steps <<'SH'
step_1() {
  for _ in {1..100}; do
    grep -q '^5 ' "$W/sessions" && break
    /bin/sleep 0.05
  done
  cp "$W/sessions" "$W/dependency-before-close"
  ends 5 2 || return 1; nested_issue 2 5 closed 0 status:done
  issue 2 closed 0 large status:done; ends 2
  issue 3 open 0 ready status:todo
}
step_2() {
  up 3; cp "$W/sessions" "$W/dependency-after-close"
  ends 3; issue 3 closed 0 status:done
  for _ in {1..100}; do
    ps -p "$(cat "$D/2.launcher.pid")" >/dev/null 2>&1 || break
    /bin/sleep 0.05
  done
  echo closed >"$W/parent"; ends 1
}
SH
FLEET_MAX_WORKERS=1 fleet run 1 || fail "the large-issue dependency did not finish"
if grep -q '^3 ' "$W/dependency-before-close"; then
  fail "an issue depending on a large issue started before it closed"
fi
grep -q '^3 ' "$W/dependency-after-close" \
  || fail "the dependent issue did not start after its blocker closed"

# --- A blocked nested child does not stop independent batch work ----------------------
process_world
mkdir -p "$W/nested/2"
nested_issue 2 5 open 0 status:blocked
issue 2 open 0 ready large status:todo; issue 3 open 0 ready status:todo
touch "$W/batch"
steps <<'SH'
step_1() {
  for _ in {1..100}; do
    grep -q '^3 ' "$W/sessions" && break
    /bin/sleep 0.05
  done
  cp "$W/sessions" "$W/blocked-first-sessions"
  ends 3; issue 3 closed 0 status:done
  # Both orchestrators must write their session before the next case reuses $W.
  up 1 && up 2 || return 1
  touch "$W/continued"
  kill "$PPID"
}
SH
if FLEET_MAX_WORKERS=1 fleet run 1; then fail "the blocked-child batch did not stop after interruption"; fi
[ -e "$W/continued" ] || fail "independent batch work did not continue"
grep -q '^3 ' "$W/blocked-first-sessions" \
  || fail "independent work did not start beside the blocked child"
expect_process_started 3 1
expect_process_started 5 0

# --- A batch-launched parent rejects a fourth issue level before starting sessions -----
process_world
mkdir -p "$W/nested/2" "$W/nested/5"
nested_issue 5 9 open 0 ready status:todo
nested_issue 2 5 open 0 ready large status:todo
issue 2 open 0 ready large status:todo
if FLEET_BATCH_PARENT=1 fleet run 2; then fail "a batch-launched parent accepted a fourth level"; fi
grep -Fq 'fourth issue level' "$W/out" || fail "the fourth-level rejection was not explained"
[ ! -s "$W/sessions" ] || fail "the launcher started sessions before rejecting a fourth level"

process_world
issue 2 open 0 ready; issue 3 open 0 ready; issue 4 open 1 ready
steps <<'SH'
step_1() { up 1; up 2; up 3; cp "$W/sessions" "$W/first-sessions"; ends 1; ends 3; }
step_2() { issue 3 open 0 ready; ends 1; }
step_3() { up 3; ends 2; ends 3; issue 2 closed 0; issue 3 closed 0; issue 4 open 0 ready; }
step_4() { up 4; ends 4; issue 4 closed 0; ends 1; }
step_5() { echo closed >"$W/parent"; ends 1; }
SH
FLEET_MODEL=custom-model FLEET_REVIEW_MODEL=custom-review GH_TOKEN=token-of-the-launcher fleet run 1 || fail "the launcher did not finish with the parent"
expect_review_model custom-review
if grep -Fv -- ' --model custom-model' "$W/sessions"; then
  fail "a new or continued process did not use the configured model"
fi
[ "$(cut -d' ' -f1 "$W/first-sessions" | sort | paste -sd' ' -)" = '1 2 3' ] || fail "the first round did not start the orchestrator and the two free children"
[ "$(sessions_of 3 | wc -l | tr -d ' ')" = 2 ] && [ "$(sessions_of 3 | sort -u | wc -l | tr -d ' ')" = 1 ] \
  || fail "the stopped worker did not continue its own session"
[ "$(awk '{ print $2 }' "$W/sessions" | sort -u | wc -l | tr -d ' ')" = 4 ] || fail "two workers share a session"
[ "$(sessions_of 2 | wc -l | tr -d ' ')" = 1 ] || fail "a running worker was started again"
grep -Fq 'The worker for #3 stopped before the issue was closed. Its last message: I need a decision' "$W/sessions" \
  || fail "the orchestrator was not told about the stopped worker"
grep -Fq 'Child #2 is closed' "$W/sessions" || fail "the orchestrator was not told about the closed child"
if grep -q 'token-of-the-launcher' "$W/sessions"; then fail "a worker inherited the launcher's token"; fi
[ ! -e "$W/forbidden" ] || fail "processes still need: $(cat "$W/forbidden")"
for i in 1 2 3 4; do grep -q 'I need a decision' "$D/$i/log.jsonl" || fail "the log of #$i is not kept"; done
git -C "${TMP_DIR}/repo" check-ignore -q ".copilot-tracking/fleet/1/2/log.jsonl" || fail "a session log can be committed by accident"

# The worker outlives the launcher. The next launcher finds it and starts nothing twice.
process_world
issue 2 open 0 ready
steps <<'SH'
step_1() {
  up 2; up 1
  ps -o pgid= -p "$PPID" >"$W/launcher-group"; ps -o pgid= -p "$(pgrep -f -- "--session-id $(cat "$D/2/id")" | head -1)" >"$W/worker-group"
  kill "$PPID"
}
step_2() { pgrep -f -- "--session-id $(cat "$D/2/id")" >"$W/survivor"; ends 2; issue 2 closed 0; ends 1; }
step_4() { echo closed >"$W/parent"; ends 1; }
SH
if fleet run 1; then fail "the launcher was not interrupted"; fi
if cmp -s "$W/launcher-group" "$W/worker-group"; then fail "Ctrl+C in the launcher would also stop the worker"; fi
issue 2 open 0 ready # the label can remain after a start
# The next launcher runs from a linked worktree, such as the one of the parent.
git -C "${TMP_DIR}/repo" -c commit.gpgsign=false commit -q --allow-empty -m seed
git -C "${TMP_DIR}/repo" worktree add -q "${TMP_DIR}/linked"
cp -R "${TMP_DIR}/repo/scripts" "${TMP_DIR}/linked/"
"${TMP_DIR}/linked/scripts/fleet.sh" run 1 >>"$W/out" 2>&1 || fail "the restarted launcher failed"
[ -s "$W/survivor" ] || fail "the worker stopped with its launcher"
[ "$(sessions_of 2 | wc -l | tr -d ' ')" = 1 ] || fail "the restarted launcher started a worker twice"
grep -Fq 'Child #2 is closed' "$W/sessions" || fail "an end after the restart was lost"

# A second launcher, such as one that the orchestrator starts, could start a worker twice.
process_world
issue 2 open 0 ready
export LAUNCHER="${TMP_DIR}/repo/scripts/fleet.sh"
mkdir -p "$D"; echo "$$" >"$D/launcher" # left by a killed launcher; another process has its number now
steps <<'SH'
step_1() { up 2; if "$LAUNCHER" run 1 >"$W/second" 2>&1; then touch "$W/two-launchers"; fi; ends 2; issue 2 closed 0; ends 1; }
step_2() { up 1; echo closed >"$W/parent"; ends 1; }
SH
fleet run 1 || fail "an old launcher file stopped the launcher"
if [ -e "$W/two-launchers" ] || ! grep -Fq 'already runs' "$W/second"; then fail "a second launcher started for the same parent"; fi
grep -Fq 'The launcher already runs: do not start it.' "$W/sessions" || fail "the orchestrator can start a second launcher"

# If this computer cannot say what runs, nothing is started on a guess.
process_world
issue 2 open 0 ready
mkdir -p "$D/2"; echo 00000000-0000-4000-8000-000000000002 >"$D/2/id"; touch "$D/2/log.jsonl"; echo process >"$D/runtime"
# shellcheck disable=SC2016 # written to the fake command
printf '#!/usr/bin/env bash\n[ ! -e "$W/blind" ] || exit 3\nexec /usr/bin/pgrep "$@"\n' >"${TMP_DIR}/bin/pgrep"; chmod +x "${TMP_DIR}/bin/pgrep"
touch "$W/blind"
steps <<'SH'
step_1() { cp "$W/sessions" "$W/while-blind"; rm "$W/blind"; }
step_2() { up 2; ends 2; issue 2 closed 0; ends 1; }
step_4() { echo closed >"$W/parent"; ends 1; }
SH
fleet run 1 || fail "the launcher failed after an unanswered question"
[ ! -s "$W/while-blind" ] || fail "a worker was started although its state was unknown"
[ "$(sessions_of 2)" = 00000000-0000-4000-8000-000000000002 ] || fail "the worker lost its session"
fleet status 1 || fail "status failed"
recent_status="$(tail -4 "$W/out")"
grep -Fq '#2 ' <<<"$recent_status" || fail "status does not show the workers"

# A parent keeps its runtime: a second one could deliver a child twice.
if FLEET_RUNTIME=container fleet run 1; then fail "the runtime of a parent changed"; fi
rm "$D/runtime" # a parent from before issue #656
if FLEET_RUNTIME=process fleet run 1; then fail "a parent with containers started processes"; fi
if FLEET_RUNTIME=other fleet run 9; then fail "an unknown runtime was accepted"; fi
if FLEET_IMAGE=project-image fleet run 9; then fail "container settings were ignored without a message"; fi

echo "fleet process checks passed"

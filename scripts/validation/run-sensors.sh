#!/usr/bin/env bash
# run-sensors.sh — tiered sensor executor (issue #347, builds on #343).
#
# Usage:
#   scripts/run-sensors.sh green --diff <fixed-feature-base> [--declared <list>]
#   scripts/run-sensors.sh --gate pre-pr
#   scripts/run-sensors.sh --gate ci --diff <pull-request-base>
#   scripts/run-sensors.sh --gate release|maintenance
#
# The only execution shapes are `green` and `--gate`.
# Enforcement by construction: `green` runs declared + feature-affected sensors,
# never a FULL fallback. Capture the feature base before its first edit and keep
# it fixed across commits and repairs. Invalid selection fails, rather than
# silently widening coverage. Publication verifies evidence without execution.
# Real whole-suite wrappers are boundary-only; they remain in canonical full
# discovery and run at applicable final/CI boundaries, never feature greens.
# Cross-model evidence (2026-07-21/22 runs) shows agents over-comply with
# verification obligations regardless of prose doctrine; this runner removes
# the decision from the agent entirely.
#
# Output: one result line per sensor (PASS/FAIL <path>), then a summary line:
#   SENSORS <mode> head=<sha> scope=<scoped|applicable> ran=<n> failed=<m>
# The process exit is the authoritative gate result; scope/count are not copied
# into semantic trace spans.
# Exit: 0 all green · 1 failed/stale result · 2 usage error.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
# shellcheck source=scripts/lib/test-budget-lib.sh
source "${SCRIPT_DIR}/lib/test-budget-lib.sh"
if [ -z "${HARNESS_TEST_SESSION:-}" ]; then
  set -m
  budget_session bash "${BASH_SOURCE[0]}" "$@" &
  SESSION_PID=$!
  # Invoked indirectly by the INT/TERM trap.
  # shellcheck disable=SC2329
  runner_session_cleanup() {
    trap - INT TERM
    kill -TERM -- "-$SESSION_PID" 2>/dev/null || true
    budget_sleep 1
    kill -KILL -- "-$SESSION_PID" 2>/dev/null || true
    wait "$SESSION_PID" 2>/dev/null || true
    exit 130
  }
  trap 'runner_session_cleanup' INT TERM
  SESSION_STATUS=0
  wait "$SESSION_PID" || SESSION_STATUS=$?
  trap - INT TERM
  exit "$SESSION_STATUS"
fi
budget_valid || exit 1
[ ! -f "$HARNESS_TEST_SESSION/timeout" ] || exit 124

ACTIVE_GATE_PID=""
runner_gate_cleanup() {
  local cleanup_pid
  trap - INT TERM
  kill -TERM -- "-$ACTIVE_GATE_PID" 2>/dev/null || true
  (
    budget_sleep 5
    kill -KILL -- "-$ACTIVE_GATE_PID" 2>/dev/null || true
  ) &
  cleanup_pid=$!
  wait "$ACTIVE_GATE_PID" 2>/dev/null || true
  kill -TERM -- "-$cleanup_pid" 2>/dev/null || true
  wait "$cleanup_pid" 2>/dev/null || true
  exit 130
}

run_budgeted() {
  local rc=0
  set -m
  "$@" &
  ACTIVE_GATE_PID=$!
  trap 'runner_gate_cleanup' INT TERM
  wait "$ACTIVE_GATE_PID" || rc=$?
  trap - INT TERM
  ACTIVE_GATE_PID=""
  set +m
  return "$rc"
}

# Guarded source: evidence recording (issue #441) reuses the trace-lib issue
# and main-root resolution; a missing trace-lib.sh only disables recording.
if [ -f "${SCRIPT_DIR}/lib/trace-lib.sh" ]; then
  # shellcheck source=scripts/lib/trace-lib.sh
  source "${SCRIPT_DIR}/lib/trace-lib.sh"
fi

usage() { sed -n '2,25p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//' >&2; }

MODE=""
GATE=""
DECLARED=""
DIFF_BASE=""
while [ $# -gt 0 ]; do
  case "$1" in
    green)
      [ -z "$MODE" ] || { printf 'run-sensors.sh: choose one mode\n' >&2; exit 2; }
      MODE=green
      shift
      ;;
    --gate)
      [ -z "$MODE" ] || { printf 'run-sensors.sh: choose one mode\n' >&2; exit 2; }
      [ "$#" -ge 2 ] || { usage; exit 2; }
      GATE="${2:-}"
      MODE=gate
      shift 2
      ;;
    --declared|--diff)
      [ "$#" -ge 2 ] && [ -n "$2" ] \
        || { printf 'run-sensors.sh: %s requires a value\n' "$1" >&2; exit 2; }
      if [ "$1" = --declared ]; then DECLARED="$2"; else DIFF_BASE="$2"; fi
      shift 2
      ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'run-sensors.sh: unknown argument %s\n' "$1" >&2; usage; exit 2 ;;
  esac
done

if [ "$MODE" = "gate" ]; then
  case "$GATE" in
    pre-pr|release|maintenance)
      [ -z "$DIFF_BASE$DECLARED" ] \
        || { printf 'run-sensors.sh: %s does not accept narrower diff/declarations\n' "$GATE" >&2; exit 2; } ;;
    ci)
      [ -n "$DIFF_BASE" ] && [ -z "$DECLARED" ] \
        || { printf 'run-sensors.sh: ci requires --diff and forbids --declared\n' >&2; exit 2; } ;;
    pre-review)
      printf 'run-sensors.sh: pre-review execution is retired; use scoped feature checks, then --gate pre-pr after review approval\n' >&2
      exit 2 ;;
    *) printf 'run-sensors.sh: --gate must be pre-pr, ci, release or maintenance (got "%s")\n' "$GATE" >&2; exit 2 ;;
  esac
elif [ "$MODE" != "green" ]; then
  usage; exit 2
elif [ -z "$DIFF_BASE" ]; then
  printf 'run-sensors.sh: green requires --diff with the fixed feature base\n' >&2
  exit 2
fi

diagnostics_init() { # <scope> <mode>
  DIAGNOSTICS_DIR=""
  local root issue="" parent
  if ! declare -F trace_redact >/dev/null || ! declare -F trace_now_ms >/dev/null \
    || ! declare -F trace__main_root >/dev/null; then
    printf 'run-sensors.sh: diagnostics unavailable: trace helpers missing; output discarded, timing uses whole seconds\n' >&2
    return 0
  fi
  if ! root="$(trace__main_root)"; then
    printf 'run-sensors.sh: diagnostics unavailable: cannot resolve main checkout\n' >&2
    return 0
  fi
  parent="${root}/.copilot-tracking"
  if issue="$(trace__resolve_issue)"; then
    parent="${parent}/issues/issue-$(printf '%02d' "$issue")"
  fi
  parent="${parent}/sensor-runs"
  if ! DIAGNOSTICS_DIR="$(umask 077; mkdir -p "$parent" && mktemp -d "${parent}/run.XXXXXX")"; then
    printf 'run-sensors.sh: diagnostics unavailable: cannot create run directory under %s\n' "$parent" >&2
    DIAGNOSTICS_DIR=""
    return 0
  fi
  if ! {
    printf 'head\tmode\tscope\n%s\t%s\t%s\n' "$HEAD_SHA" "$2" "$1" >"${DIAGNOSTICS_DIR}/run.tsv" &&
    printf 'sensor\telapsed_ms\texit_status\tlog\n' >"${DIAGNOSTICS_DIR}/sensors.tsv"
  }; then
    printf 'run-sensors.sh: diagnostics unavailable: cannot write run metadata in %s\n' "$DIAGNOSTICS_DIR" >&2
    DIAGNOSTICS_DIR=""
    return 0
  fi
  printf 'DIAGNOSTICS %s/sensors.tsv\n' "$DIAGNOSTICS_DIR"
}

diagnostics_capture() { # <log> -- consume all input even when storage/redaction fails
  local log="$1"
  if [ -n "$log" ] && {
    # Frame raw quoted values and PEM blocks before the shared line redactor.
    awk '
      BEGIN {
        credential = "(secret|token|password|passwd|api_?key|credential|access_key)[[:alnum:]_.]*[\"\047]?[[:space:]]*[:=][[:space:]]*[\"\047]"
      }
      function quote_end(text, delimiter, i, escaped, character) {
        for (i = 1; i <= length(text); i++) {
          character = substr(text, i, 1)
          if (escaped) escaped = 0
          else if (character == "\\") escaped = 1
          else if (character == delimiter) return i
        }
        return 0
      }
      function open_quote(text, delimiter, ending) {
        while (match(tolower(text), credential)) {
          delimiter = substr(text, RSTART + RLENGTH - 1, 1)
          text = substr(text, RSTART + RLENGTH)
          ending = quote_end(text, delimiter)
          if (!ending) return delimiter
          text = substr(text, ending + 1)
        }
        return ""
      }
      { gsub(/\033\[[0-9;]*[A-Za-z]/, ""); gsub(/[[:cntrl:]]/, "") }
      quoted != "" {
        ending = quote_end($0, quoted)
        if (ending) quoted = open_quote(substr($0, ending + 1))
        next
      }
      /-----BEGIN .*PRIVATE KEY-----/ { private_key=1; print "[REDACTED private key]" }
      private_key { if (/-----END .*PRIVATE KEY-----/) private_key=0; next }
      match(tolower($0), credential) {
        quoted = open_quote($0)
        print "[REDACTED quoted credential]"; next
      }
      { print }
    ' | trace_redact >"$log"
  }; then
    return 0
  fi
  # Keep the producer alive to preserve its own exit code, including on disk full.
  cat >/dev/null
  return 1
}

diagnostics_now_ms() {
  if declare -F trace_now_ms >/dev/null; then trace_now_ms
  else printf '%s\n' "$((SECONDS * 1000))"
  fi
}

diagnostics_excerpt() { # <sensor> <sanitized-log>
  printf 'Failure output for %s (bounded; complete sanitized output: %s):\n' "$1" "$2" >&2
  LC_ALL=C awk '
    NR <= 10 { print "  | " substr($0, 1, 200); next }
    { last[NR % 10] = substr($0, 1, 200) }
    END {
      if (NR > 20) print "  | ... middle output omitted ..."
      start = NR > 20 ? NR - 9 : 11
      for (i = start; i <= NR; i++) print "  | " last[i % 10]
    }
  ' "$2" >&2 || printf 'run-sensors.sh: diagnostic excerpt unavailable for %s\n' "$1" >&2
}

run_list() { # run_list <scope-label> <mode-label> <sensor-path>...
  local scope="$1" label="$2"; shift 2
  local failed=0 ran=0 summary t log elapsed status concurrency
  local name
  local history latest rank result_dir raw status_file pid candidate
  local report remaining estimate report_rc=0
  local -a selected=("$@") ordered=() clean_env=() worker_pids=()
  # Lifecycle inputs belong to the caller's command, never to a sensor. The
  # runner keeps them because TRACE_ISSUE decides where evidence is recorded.
  while IFS= read -r name; do
    case "$name" in
      TRACE_*|RELEASE_*|REQUIRE_*|ARM_*|REVIEW_GATE_*|SKIP_*|POST_PR_*|CREATE_PR_*|HARNESS_BASE_BRANCH|HARNESS_SENSOR_CONCURRENCY|HARNESS_SENSOR_TEST_TIMEOUT|ABANDONED|FORCE|DELETE_BRANCH)
        clean_env+=(-u "$name") ;;
    esac
  done < <(compgen -e)
  diagnostics_init "$scope" "$label"
  concurrency="${HARNESS_SENSOR_CONCURRENCY:-}"
  if [ -z "$concurrency" ]; then
    local cores
    concurrency=1
    if cores="$(getconf _NPROCESSORS_ONLN 2>/dev/null)" && [[ "$cores" =~ ^[1-9][0-9]*$ ]]; then
      concurrency=$((cores / 2))
      if [ "$concurrency" -lt 1 ]; then concurrency=1; fi
      if [ "$concurrency" -gt 8 ]; then concurrency=8; fi
    fi
  fi
  if ! [[ "$concurrency" =~ ^[1-9][0-9]*$ ]]; then
    printf 'run-sensors.sh: invalid HARNESS_SENSOR_CONCURRENCY=%s (must be a positive integer)\n' "$concurrency" >&2
    return 2
  fi

  printf 'Sensor concurrency: %s\n' "$concurrency"

  history=""
  [ -z "$DIAGNOSTICS_DIR" ] || history="$(dirname "$DIAGNOSTICS_DIR")"
  latest=""
  if [ -n "$history" ]; then
    for candidate in "$history"/run.*; do
      [ -d "$candidate" ] || continue
      [ "$candidate" != "$DIAGNOSTICS_DIR" ] || continue
      if [ -z "$latest" ] || [ "$candidate" -nt "$latest" ]; then latest="$candidate"; fi
    done
  fi
  if [ -n "$latest" ] && [ -f "$latest/sensors.tsv" ]; then
    while IFS= read -r rank; do
      for t in "${selected[@]}"; do
        [ "$rank" = "$t" ] && ordered+=("$t")
      done
    done < <(awk -F '\t' 'NR > 1 { print $2 "\t" $1 }' "$latest/sensors.tsv" |
      sort -k1,1nr -k2,2 | cut -f2)
  fi
  for t in "${selected[@]}"; do
    found=0
    for rank in "${ordered[@]}"; do [ "$rank" = "$t" ] && found=1; done
    [ "$found" -eq 0 ] && ordered+=("$t")
  done

  report="$(budget_report "${label}-start" 2>&1)" || report_rc=$?
  printf '%s\n' "$report" >&2
  [ "$report_rc" -eq 0 ] || return "$report_rc"
  remaining="$(printf '%s\n' "$report" | sed -n 's/.*remaining_ms=\([0-9]*\).*/\1/p')"
  estimate=""
  if [ -n "$latest" ] && [ -f "$latest/sensors.tsv" ]; then
    # Replay the runner's FIFO admission at current concurrency, not summed CPU time.
    estimate="$(printf '%s\n' "${ordered[@]}" | awk -F '\t' -v workers="$concurrency" '
      NR == FNR {
        if (FNR > 1 && $2 ~ /^[0-9]+$/ && $3 == 0) duration[$1] = $2
        next
      }
      {
        if (!($0 in duration)) { missing = 1; next }
        i++
        if (i > workers && finish[i - workers] > start) start = finish[i - workers]
        finish[i] = start + duration[$0]
        if (finish[i] > total) total = finish[i]
      }
      END { if (!missing && i) printf "%.0f\n", total }
    ' "$latest/sensors.tsv" -)"
  fi
  if [[ "$estimate" =~ ^[0-9]+$ ]] && [[ "$remaining" =~ ^[0-9]+$ ]]; then
    printf 'TEST_BUDGET_ESTIMATE estimated_ms=%s remaining_ms=%s concurrency=%s\n' \
      "$estimate" "$remaining" "$concurrency" >&2
    if [ "$estimate" -gt "$remaining" ]; then
      printf 'WARNING: selected checks may exceed the shared test budget; all checks remain selected.\n' >&2
    fi
  else
    printf 'TEST_BUDGET_ESTIMATE unavailable: no complete successful prior timings for selected checks.\n' >&2
  fi

  result_dir="$(mktemp -d "${TMPDIR:-/tmp}/harness-sensors.XXXXXX")" \
    || { printf 'run-sensors.sh: cannot create parallel worker storage\n' >&2; return 2; }

  sensor_worker() ( # <index> <sensor>
    local index="$1"
    local t="$2"
    local raw="$result_dir/$index.raw"
    local status_file="$result_dir/$index.status"
    local elapsed_file="$result_dir/$index.elapsed"
    local sensor_pid="" timer_pid="" timeout_file="$result_dir/$index.timeout"
    local test_timeout="${HARNESS_SENSOR_TEST_TIMEOUT:-300}" start_ms status_code=0 worker_temp=""
    # Invoked indirectly by the INT/TERM trap.
    # shellcheck disable=SC2329
    worker_cleanup() {
      trap - INT TERM
      [ -z "$sensor_pid" ] || kill -TERM -- "-$sensor_pid" 2>/dev/null || true
      [ -z "$timer_pid" ] || kill -TERM -- "-$timer_pid" 2>/dev/null || true
      budget_sleep 1
      [ -z "$sensor_pid" ] || kill -KILL -- "-$sensor_pid" 2>/dev/null || true
      [ -z "$timer_pid" ] || kill -KILL -- "-$timer_pid" 2>/dev/null || true
      [ -z "$sensor_pid" ] || wait "$sensor_pid" 2>/dev/null || true
      [ -z "$timer_pid" ] || wait "$timer_pid" 2>/dev/null || true
      [ -z "$worker_temp" ] || rm -rf "$worker_temp"
      exit 130
    }
    trap worker_cleanup INT TERM
    set -m
    if ! [[ "$test_timeout" =~ ^[1-9][0-9]*$ ]]; then
      printf 'run-sensors.sh: invalid HARNESS_SENSOR_TEST_TIMEOUT=%s for %s\n' "$test_timeout" "$t" >&2
      printf '2\n' >"$status_file"
      printf '0\n' >"$elapsed_file"
      exit 2
    fi
    worker_temp="$(mktemp -d "${TMPDIR:-/tmp}/harness-sensor.XXXXXX")" || {
      printf 'run-sensors.sh: cannot isolate temporary storage for %s\n' "$t" >&2
      printf '2\n' >"$status_file"
      printf '0\n' >"$elapsed_file"
      exit 2
    }
    start_ms="$(diagnostics_now_ms)"
    set +e
    TMPDIR="$worker_temp" env ${clean_env[@]+"${clean_env[@]}"} bash "${REPO_ROOT}/${t}" >"$raw" 2>&1 &
    sensor_pid=$!
    printf '%s\n' "$sensor_pid" >"$result_dir/$index.sensor_pid"
    (
      budget_sleep "$test_timeout"
      : >"$timeout_file"
      kill -TERM -- "-$sensor_pid" 2>/dev/null || true
      budget_sleep 1
      kill -KILL -- "-$sensor_pid" 2>/dev/null || true
    ) &
    timer_pid=$!
    wait "$sensor_pid"
    status_code=$?
    set -e
    # After a timeout the leader can exit before its descendants. Let the
    # timer finish escalating against the owned group in that case.
    if [ ! -f "$timeout_file" ]; then
      kill -TERM -- "-$timer_pid" 2>/dev/null || true
    fi
    wait "$timer_pid" 2>/dev/null || true
    timer_pid=""
    sensor_pid=""
    elapsed="$(( $(diagnostics_now_ms) - start_ms ))"
    [ "$elapsed" -ge 0 ] || elapsed=0
    if [ -f "$timeout_file" ]; then
      status_code=124
      printf 'TIMEOUT test_timeout_seconds=%s sensor=%s\n' "$test_timeout" "$t" >>"$raw"
    fi
    rm -rf "$worker_temp"
    worker_temp=""
    printf '%s\n' "$status_code" >"$status_file"
    printf '%s\n' "$elapsed" >"$elapsed_file"
  )

  reap_worker() {
    local pid="$1"
    wait "$pid" || true
    budget_report "$label"
  }

  ran=0
  active=0
  worker_pids=()
  # Invoked indirectly by the INT/TERM trap.
  # shellcheck disable=SC2329
  runner_cleanup() {
    local worker_pid sensor_pid sensor_file
    trap - INT TERM
    for worker_pid in "${worker_pids[@]}"; do
      kill -TERM -- "-$worker_pid" 2>/dev/null || true
    done
    for sensor_file in "$result_dir"/*.sensor_pid; do
      [ -f "$sensor_file" ] || continue
      sensor_pid="$(cat "$sensor_file" 2>/dev/null || true)"
      [ -n "$sensor_pid" ] && kill -TERM -- "-$sensor_pid" 2>/dev/null || true
    done
    budget_sleep 1
    for worker_pid in "${worker_pids[@]}"; do
      kill -KILL -- "-$worker_pid" 2>/dev/null || true
      wait "$worker_pid" 2>/dev/null || true
    done
    for sensor_file in "$result_dir"/*.sensor_pid; do
      [ -f "$sensor_file" ] || continue
      sensor_pid="$(cat "$sensor_file" 2>/dev/null || true)"
      [ -n "$sensor_pid" ] && kill -KILL -- "-$sensor_pid" 2>/dev/null || true
    done
    [ -z "$result_dir" ] || rm -rf "$result_dir"
  }
  set -m
  trap 'runner_cleanup; exit 130' INT TERM
  for t in "${ordered[@]}"; do
    budget_phase "$t"
    ran=$((ran + 1))
    sensor_worker "$ran" "$t" &
    pid=$!
    worker_pids+=("$pid")
    active=$((active + 1))
    if [ "$active" -ge "$concurrency" ]; then
      reap_worker "${worker_pids[0]}"
      worker_pids=("${worker_pids[@]:1}")
      active=$((active - 1))
    fi
  done
  while [ "$active" -gt 0 ]; do
    reap_worker "${worker_pids[0]}"
    worker_pids=("${worker_pids[@]:1}")
    active=$((active - 1))
  done

  for i in "${!ordered[@]}"; do
    t="${ordered[$i]}"
    ran_index=$((i + 1))
    status="$(cat "$result_dir/$ran_index.status" 2>/dev/null || printf '2')"
    if [ ! -f "${REPO_ROOT}/${t}" ]; then
      status=1
    fi
    elapsed="$(cat "$result_dir/$ran_index.elapsed" 2>/dev/null || printf '0')"
    raw="$result_dir/$ran_index.raw"
    log=""
    [ -z "$DIAGNOSTICS_DIR" ] || log="${DIAGNOSTICS_DIR}/${ran_index}.log"
    if [ -f "$raw" ] && [ -n "$log" ]; then
      if ! diagnostics_capture "$log" <"$raw"; then
        printf 'run-sensors.sh: diagnostics unavailable for %s: capture/redaction/write failed; sensor exit=%s\n' "$t" "$status" >&2
        log="unavailable"
        [ -z "$log" ] || rm -f "${DIAGNOSTICS_DIR}/${ran_index}.log" 2>/dev/null || true
      fi
    elif [ -n "$log" ]; then
      log="unavailable"
    else
      log="unavailable"
    fi
    if [ "$status" -eq 0 ]; then
      printf 'PASS %s\n' "$t"
    else
      printf 'FAIL %s\n' "$t"
      failed=$((failed + 1))
    fi
    printf 'SENSOR %s elapsed_ms=%s exit_status=%s log=%s\n' "$t" "$elapsed" "$status" "$log"
    if [ "$status" -ne 0 ] && [ -f "$log" ] && [ "$log" != unavailable ]; then
      diagnostics_excerpt "$t" "$log"
    fi
    if [ -n "$DIAGNOSTICS_DIR" ]; then
      printf '%s\t%s\t%s\t%s\n' "$t" "$elapsed" "$status" "$log" \
        >>"${DIAGNOSTICS_DIR}/sensors.tsv" \
        || printf 'run-sensors.sh: diagnostic index write failed for %s (sensor exit=%s)\n' "$t" "$status" >&2
    fi
    if [ -f "$log" ] && [ "$log" != unavailable ]; then
      printf 'OUTPUT BEGIN %s\n' "$t"
      cat "$log"
      printf 'OUTPUT END %s\n' "$t"
    fi
  done
  rm -rf "$result_dir"
  trap - INT TERM
  set +m
  summary="SENSORS ${label} head=${HEAD_SHA} scope=${scope} ran=${ran} failed=${failed}"
  printf '%s\n' "$summary"
  [ "${HARNESS_TEST_SESSION:-}" = "" ] || [ ! -f "$HARNESS_TEST_SESSION/timeout" ] || return 124
  [ "$failed" -eq 0 ]
}

# --- Script-recorded evidence (issue #441) ------------------------------------
# A green summary (failed=0) is appended as one tamper-evident JSON row to
# <main-root>/.copilot-tracking/issues/issue-NN/sensor-evidence.jsonl, so the
# reviewer's gate_sensors evidence never depends on agent hand-copying.
# Every failure path warns and returns 0 — recording can never change the
# sensor result (the trace-lib guarantee, applied here).
evidence__warn() { printf 'run-sensors.sh: warning: %s\n' "$*" >&2; return 0; }

evidence__sha256() { # <canonical-string> → hex digest on stdout
  if command -v shasum >/dev/null 2>&1; then
    printf '%s' "$1" | shasum -a 256 | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    printf '%s' "$1" | sha256sum | awk '{print $1}'
  elif command -v openssl >/dev/null 2>&1; then
    printf '%s' "$1" | openssl dgst -sha256 | awk '{print $NF}'
  else
    return 1
  fi
}

record_evidence() { # <mode-label> <scope> <ran> <failed>
  local label="$1" scope="$2" ran="$3" failed="$4"
  [ "$failed" -eq 0 ] || return 0
  command -v jq >/dev/null 2>&1 \
    || { evidence__warn "jq unavailable — evidence row skipped"; return 0; }
  declare -F trace__resolve_issue >/dev/null 2>&1 \
    || { evidence__warn "trace-lib.sh unavailable — evidence row skipped"; return 0; }
  local issue="" main_root="" pad=""
  issue="$(trace__resolve_issue)" \
    || { evidence__warn "no issue context — evidence row skipped"; return 0; }
  main_root="$(trace__main_root)" \
    || { evidence__warn "cannot resolve the main checkout root — evidence row skipped"; return 0; }
  pad="$(printf '%02d' "$issue")"
  local ts="" row=""
  ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  local canonical="v1|${HEAD_SHA}|${label}|${scope}|${ran}|${failed}|${ts}"
  local checksum=""
  checksum="$(evidence__sha256 "$canonical")" \
    || { evidence__warn "no sha256 tool — evidence row skipped"; return 0; }
  row="$(jq -cn \
    --arg ts "$ts" --arg mode "$label" --arg head "$HEAD_SHA" --arg scope "$scope" \
    --argjson ran "$ran" --argjson failed "$failed" --arg checksum "sha256:${checksum}" \
    '{schema_version: 1, timestamp: $ts, mode: $mode, head: $head,
      scope: $scope, ran: $ran, failed: $failed, checksum: $checksum}')" \
    || { evidence__warn "jq failed to serialize the evidence row — skipped"; return 0; }
  local dir="${main_root}/.copilot-tracking/issues/issue-${pad}"
  mkdir -p "$dir" 2>/dev/null \
    || { evidence__warn "cannot create ${dir} — evidence row skipped"; return 0; }
  printf '%s\n' "$row" >> "${dir}/sensor-evidence.jsonl" 2>/dev/null \
    || evidence__warn "cannot append to ${dir}/sensor-evidence.jsonl — evidence row skipped"
  return 0
}

cd "$REPO_ROOT"
HEAD_SHA="$(git rev-parse HEAD)"

if [ "$MODE" = "gate" ]; then
  if [ "$GATE" = "pre-pr" ]; then
    if [ ! -x ./scripts/validation/check-shell.sh ]; then
      printf 'run-sensors.sh: restore executable scripts/validation/check-shell.sh before pre-pr\n' >&2
      exit 1
    fi
    ./scripts/validation/check-shell.sh all
  fi
  case "$GATE" in
    pre-pr)
      # The recorded parent branch, as in harness_base_branch; otherwise main.
      base_ref="origin/$(git config --get "branch.$(git symbolic-ref --quiet --short HEAD || true).gh-merge-base" || echo main)"
      if ! DIFF_BASE="$(git merge-base "$base_ref" HEAD)"; then
        printf 'run-sensors.sh: final applicability base discovery failed; prepare %s before final validation\n' "$base_ref" >&2
        exit 2
      fi
      RESOLVER_ARGS=(--gate pre-pr --diff "$DIFF_BASE")
      if [ -e .harness-lock ] || [ -L .harness-lock ] ||
        git cat-file -e "$DIFF_BASE:.harness-lock" 2>/dev/null ||
        grep -Fq 'Run installed harness sensors' .github/workflows/harness-smoke.yml 2>/dev/null; then
        RESOLVER_ARGS=(--adopter-lock .harness-lock --diff "$DIFF_BASE")
      fi ;;
    ci) RESOLVER_ARGS=(--gate pre-pr --diff "$DIFF_BASE") ;;
    *) RESOLVER_ARGS=(--gate "$GATE") ;;
  esac
  if ! selected_text="$("${SCRIPT_DIR}/validation/affected-sensors.sh" "${RESOLVER_ARGS[@]}")"; then
    printf 'run-sensors.sh: applicable resolver failed; no sensors executed\n' >&2
    exit 2
  fi
  if [ -z "$selected_text" ]; then
    if [ "${RESOLVER_ARGS[0]}" = --adopter-lock ] &&
      discovered="$("${SCRIPT_DIR}/validation/affected-sensors.sh" --list)" && [ -n "$discovered" ]; then
      printf 'run-sensors.sh: only unchanged installed sensors; publication requires a project sensor\n' >&2
      printf 'SENSORS pre-pr head=%s scope=applicable ran=0 failed=0\n' "$HEAD_SHA"
      exit 0
    fi
    printf 'run-sensors.sh: no applicable sensors found for %s\n' "$GATE" >&2
    exit 1
  fi
  mapfile -t ALL <<<"$selected_text"
  run_budgeted budget_run "sensors:${GATE}" run_list applicable "$GATE" "${ALL[@]}"
  record_evidence "$GATE" applicable "${#ALL[@]}" 0
  exit 0
fi

# green mode: resolver decides; the agent does not.
RESOLVER_ARGS=(--diff "$DIFF_BASE")
[ -n "$DECLARED" ] && RESOLVER_ARGS+=(--declared "$DECLARED")
set +e
RESOLVED="$("${SCRIPT_DIR}/validation/affected-sensors.sh" "${RESOLVER_ARGS[@]}")"
resolver_rc=$?
set -e
if [ "$resolver_rc" -ne 0 ]; then
  printf 'run-sensors.sh: resolver failed — feature verification stopped; no FULL fallback\n' >&2
  exit "$resolver_rc"
fi

if [ "$RESOLVED" = "FULL" ]; then
  printf 'run-sensors.sh: incompatible resolver requested FULL during green; update the resolver\n' >&2
  exit 2
fi

if [ -z "$RESOLVED" ]; then
  printf 'SENSORS green head=%s scope=scoped ran=0 failed=0\n' "$HEAD_SHA"
  printf 'run-sensors.sh: nothing to run — no declared sensors and no referencing sensors for this diff\n' >&2
  exit 0
fi

mapfile -t SCOPED <<< "$RESOLVED"
run_budgeted budget_run sensors:green run_list scoped green "${SCOPED[@]}"
record_evidence green scoped "${#SCOPED[@]}" 0

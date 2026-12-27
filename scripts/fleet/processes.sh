#!/usr/bin/env bash
# processes.sh — sessions as normal processes on this computer. Sourced by fleet.sh.
#
# .copilot-tracking/fleet/<parent>/<issue>/ holds the state of one session:
#   id         the Copilot session; the same ID starts and continues it
#   log.jsonl  exists after the first start
#   reported   exists after the orchestrator was told that the session ended

for name in FLEET_IMAGE FLEET_REPO_KEY FLEET_COPILOT_KEY; do
  if [ -n "${!name:-}" ]; then echo "error: ${name} needs FLEET_RUNTIME=container" >&2; exit 1; fi
done
for name in copilot pgrep; do
  command -v "$name" >/dev/null || { echo "error: ${name} is not installed" >&2; exit 1; }
done
case "${FLEET_RECOVER_ONCE:-0}" in
  0|1) ;;
  *) echo 'error: FLEET_RECOVER_ONCE must be 0 or 1' >&2; exit 1 ;;
esac
# shellcheck disable=SC2034 # used by fleet.sh
WORKER_NOTE="Other workers use this computer at the same time: use your own ports, test databases and temporary folders, and stop only processes that you started."
if [ "${FLEET_RECOVER_ONCE:-0}" = 1 ]; then
  WORKER_NOTE+=" You own reviewer handoffs. If the reviewer stops, check its result and the candidate. Respect cancellation. Escalate to the coordinator if you cannot confirm the state. Never start a duplicate."
fi

session_numbers() {
  local dir
  # shellcheck disable=SC2153 # set by fleet.sh
  for dir in "$STATE"/*/; do
    if [ -s "${dir}id" ]; then basename "$dir"; fi
  done
}

session() { # <issue> — print none, running, ended or reported; fail if it is unknown
  local dir="${STATE}/$1" answer=0
  if [ ! -s "${dir}/id" ]; then echo none; return 0; fi
  # The ID in its command line identifies the process; a process number can be reused.
  # -a includes the caller's own session on macOS; the brackets keep pgrep from finding itself.
  pgrep -af "[-]-session-id $(cat "${dir}/id")" >/dev/null || answer=$?
  if [ "$answer" -eq 0 ]; then echo running
  elif [ "$answer" -ne 1 ]; then return 1
  elif [ ! -e "${dir}/log.jsonl" ]; then echo none
  elif [ -e "${dir}/reported" ]; then echo reported
  else echo ended; fi
}

all_sessions() { # lines of: issue, state
  local number state
  for number in $(session_numbers); do
    state="$(session "$number")" || return 1
    printf '%s %s\n' "$number" "$state"
  done
}

events() { # <issue> <type> — the newest events, without the many streaming events
  grep -E "\"type\":\"$2\"" "${STATE}/$1/log.jsonl" 2>/dev/null | tail -n 40 || true
}

mark_reported() { touch "${STATE}/$1/reported"; }

start() { # <issue> <prompt> — start or continue a session; it outlives this launcher
  local dir="${STATE}/$1" state
  local runner=(copilot)
  mkdir -p "$dir"
  if [ "${FLEET_RECOVER_ONCE:-0}" = 1 ] && [ "$1" != "$PARENT" ] && \
    [ -e "$dir/id" ] && [ ! -s "$dir/log.jsonl" ]; then
    log "#$1 retained session without history; coordinator must verify authority"
    return 1
  fi
  if [ ! -s "${dir}/id" ]; then
    { uuidgen 2>/dev/null || cat /proc/sys/kernel/random/uuid; } | tr '[:upper:]' '[:lower:]' >"${dir}/id"
  fi
  state="$(session "$1")" || return 1
  if [ "$state" = running ]; then return 1; fi # another launcher was faster
  if [ -f "$dir/dispatch.claim" ]; then
    log "#$1 dispatch consumed; coordinator must verify fresh authority before continuing"
    return 1
  fi
  if [ "${FLEET_RECOVER_ONCE:-0}" = 1 ] && [ "$1" != "$PARENT" ]; then
    runner=(python3 "$FLEET_DIR/recovery" "$dir" "$REPO")
  fi
  rm -f "${dir}/reported"
  # Its own process group and no parent: closing the launcher does not stop it.
  # It uses the sign-ins of this computer, not the launcher's token.
  (
    set -m
    nohup env -u GH_TOKEN -u GITHUB_TOKEN "${runner[@]}" --session-id "$(cat "${dir}/id")" -p "$2" \
      "${COPILOT_ARGS[@]}" >>"${dir}/log.jsonl" 2>>"${dir}/errors.log" </dev/null &
  )
  log "#$1 session started"
}

# Logs stay, and worktrees belong to the lifecycle: nothing to remove here.
remove() { :; }
clean_up() { :; }

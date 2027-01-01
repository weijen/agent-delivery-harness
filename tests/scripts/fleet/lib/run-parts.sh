#!/usr/bin/env bash

fleet_run_parts() {
  local part pid index=0 status=0 directory
  local pids=()
  directory="$(mktemp -d)"
  trap 'for pid in ${pids[@]+"${pids[@]}"}; do [ -z "$pid" ] || kill "$pid" 2>/dev/null || true; done
    for pid in ${pids[@]+"${pids[@]}"}; do [ -z "$pid" ] || wait "$pid" 2>/dev/null || true; done
    rm -rf "$directory"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  for part in "$@"; do
    "$part" >"$directory/$index.log" 2>&1 &
    pids+=("$!")
    index=$((index + 1))
  done
  index=0
  for pid in ${pids[@]+"${pids[@]}"}; do
    wait "$pid" || status=1
    pids[index]=""
    cat "$directory/$index.log" || status=1
    index=$((index + 1))
  done
  rm -rf "$directory"
  trap - EXIT INT TERM
  return "$status"
}

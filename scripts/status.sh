#!/usr/bin/env bash
set -euo pipefail

scripts="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
# shellcheck source=scripts/lib/github-identity-lib.sh
source "$scripts/lib/github-identity-lib.sh"
root="$(harness_identity_repo_root "$scripts")"
cd "$root"
if [ "${1:-}" = --identify ]; then
  harness_identity_activate "$root"
  printf '%s\n' "$HARNESS_GH_ACCOUNT"
  gh repo view --json nameWithOwner --jq .nameWithOwner
  exit
fi
unset GH_TOKEN GITHUB_TOKEN
exec python3 "$scripts/lifecycle/status" "$@"

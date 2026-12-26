#!/usr/bin/env bash
# issue-status.sh — give an issue exactly one status label.
# Usage: ./scripts/issue-status.sh <issue-number> todo|in-progress|in-review|done|blocked
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: ./scripts/issue-status.sh <issue-number> todo|in-progress|in-review|done|blocked" >&2
  exit 1
fi
issue="$1" want="status:$2"
case "$2" in
  todo|in-progress|in-review|done|blocked) ;;
  *) echo "unknown status: $2" >&2; exit 1 ;;
esac

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
root="${SCRIPT_DIR}/.."
if [ -f "${SCRIPT_DIR}/lib/github-identity-lib.sh" ]; then
  # shellcheck source=scripts/lib/github-identity-lib.sh
  source "${SCRIPT_DIR}/lib/github-identity-lib.sh"
  root="$(harness_identity_repo_root)"
  harness_identity_activate "$root"
fi

labels="$(gh issue view "$issue" --json labels --jq '.labels[].name')"
# Usually the label exists and this fails. If it is really missing, the edit below fails.
gh label create "$want" >/dev/null 2>&1 || true

args=(--add-label "$want")
for name in todo in-progress in-review "done" blocked; do
  if [ "status:${name}" != "$want" ] && grep -Fxq "status:${name}" <<<"$labels"; then
    args+=(--remove-label "status:${name}")
  fi
done
gh issue edit "$issue" "${args[@]}" >/dev/null
if [ -n "${FLEET_BOARD:-}" ]; then
  if ! repo="$(gh repo view --json nameWithOwner --jq .nameWithOwner)" ||
    ! python3 "${SCRIPT_DIR}/lifecycle/project_status" sync --tool github \
      --owner "${repo%%/*}" --repo "$repo" --project "$FLEET_BOARD" --issue "$issue" \
      --state-dir "$root/.copilot-tracking/project-status" >/dev/null; then
    echo "Label updated, but the board was not updated. Run sync to retry." >&2
  fi
fi
echo "#${issue} ${want}"

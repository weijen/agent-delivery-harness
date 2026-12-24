#!/usr/bin/env bash
# issue-status.sh leaves exactly one status label on an issue (issue #643).
# Only GitHub is replaced: files hold the labels of the repository and the issue.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT
export REPO_LABELS="${TMP_DIR}/repo-labels" ISSUE_LABELS="${TMP_DIR}/issue-labels"

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

# Without the identity library, the script uses the fake gh directly.
mkdir -p "${TMP_DIR}/bin" "${TMP_DIR}/scripts/lifecycle"
cp "${ROOT}/scripts/lifecycle/issue-status.sh" "${TMP_DIR}/scripts/lifecycle/"
cat >"${TMP_DIR}/bin/gh" <<'SH'
#!/usr/bin/env bash
set -euo pipefail
known() { grep -Fxq -- "$1" "$REPO_LABELS" || { echo "'$1' not found" >&2; exit 1; }; }
case "$1 $2" in
  "label create")
    if grep -Fxq -- "$3" "$REPO_LABELS"; then echo "label already exists" >&2; exit 1; fi
    echo "$3" >>"$REPO_LABELS" ;;
  "issue view") [ "$3" = 42 ]; cat "$ISSUE_LABELS" ;;
  "issue edit")
    [ "$3" = 42 ]
    shift 3
    while [ "$#" -gt 0 ]; do
      known "$2"
      grep -Fxv -- "$2" "$ISSUE_LABELS" >"${ISSUE_LABELS}.new" || true
      if [ "$1" = --add-label ]; then echo "$2" >>"${ISSUE_LABELS}.new"; fi
      mv "${ISSUE_LABELS}.new" "$ISSUE_LABELS"
      shift 2
    done ;;
  *) echo "unexpected gh $*" >&2; exit 1 ;;
esac
SH
chmod +x "${TMP_DIR}/bin/gh"
export PATH="${TMP_DIR}/bin:${PATH}"

set_status() { "${TMP_DIR}/scripts/lifecycle/issue-status.sh" 42 "$1" >"${TMP_DIR}/out" 2>&1; }
expect_labels() {
  [ "$(sort "$ISSUE_LABELS")" = "$(printf '%s\n' "$@" | sort)" ] \
    || fail "expected labels: $*; got: $(tr '\n' ' ' <"$ISSUE_LABELS")"
}

# The repository has no status labels yet.
echo feature >"$REPO_LABELS"
echo feature >"$ISSUE_LABELS"
set_status todo || fail "missing label was not created: $(cat "${TMP_DIR}/out")"
expect_labels feature status:todo

# Existing labels, and an issue that wrongly has two statuses.
printf '%s\n' status:in-progress status:blocked >>"$REPO_LABELS"
echo status:blocked >>"$ISSUE_LABELS"
set_status in-progress || fail "status change failed: $(cat "${TMP_DIR}/out")"
expect_labels feature status:in-progress

if set_status finished; then fail "unknown status accepted"; fi
grep -Fq 'unknown status: finished' "${TMP_DIR}/out" || fail "unknown status not explained"
expect_labels feature status:in-progress

echo "issue status checks passed"

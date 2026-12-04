#!/usr/bin/env bash
# Shared responses for lifecycle fixtures invoking the merge wrapper.
merge_fixture_response() {
  local head
  head="$(git rev-parse --verify HEAD 2>/dev/null)" || return 1
  local synthetic=bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
  local tested="$head" identity='Harness smoke' path='.github/workflows/harness-smoke.yml'
  local status=completed conclusion=success run_conclusion=success
  case "${FAKE_EVIDENCE:-}" in
    synthetic) tested="$synthetic" ;;
    stale) tested=cccccccccccccccccccccccccccccccccccccccc ;;
    unrelated) path='.github/workflows/other.yml' ;;
    wrong-job) identity='Other job' ;;
    skipped|neutral|cancelled|failure) conclusion="$FAKE_EVIDENCE" ;;
    pending) status=in_progress; conclusion='' ;;
    run-failed) run_conclusion=failure ;;
  esac
  case "$1 $2" in
    'api graphql')
      local member=20
      [ "${FAKE_EVIDENCE:-}" != copied-link ] || member=99
      printf '[{"data":{"repository":{"pullRequest":{"headRefOid":"%s","statusCheckRollup":{"contexts":{"nodes":[{"databaseId":%d,"checkSuite":{"workflowRun":{"databaseId":10}}}]}}}}}}]\n' "$head" "$member" ;;
    'api repos/{owner}/{repo}/pulls/'*)
      printf '{"number":%d,"state":"open","head":{"sha":"%s"},"merge_commit_sha":"%s"}\n' "${2##*/}" "$head" "$synthetic" ;;
    'pr checks')
      [[ "$*" == *'--json name,state,link'* ]] || return 1
      case "${FAKE_EVIDENCE:-}" in
        project-*) echo '[{"name":"Harness smoke","state":"SUCCESS","link":"https://github.com/example/test/actions/runs/10/job/20"},{"name":"call / Validate","state":"SUCCESS","link":"https://github.com/example/test/actions/runs/11/job/21"}]' ;;
        malformed) echo 'not JSON' ;;
        missing) echo '[]' ;;
        other-pending) echo '[{"name":"Harness smoke","state":"SUCCESS","link":"https://github.com/example/test/actions/runs/10/job/20"},{"name":"Application tests","state":"IN_PROGRESS","link":""}]' ;;
        *) echo '[{"name":"Harness smoke","state":"SUCCESS","link":"https://github.com/example/test/actions/runs/10/job/20"}]' ;;
      esac ;;
    'api repos/{owner}/{repo}/actions/jobs/21')
      [ "${FAKE_EVIDENCE:-}" != project-stale ] || tested="$synthetic"
      [ "${FAKE_EVIDENCE:-}" != project-skipped ] || conclusion=skipped
      printf '{"id":21,"run_id":11,"run_attempt":1,"name":"call / Validate","status":"completed","conclusion":"%s","head_sha":"%s"}\n' "$conclusion" "$tested" ;;
    'api repos/{owner}/{repo}/actions/runs/11')
      printf '{"id":11,"run_attempt":1,"event":"pull_request","path":".github/workflows/application.yml","status":"completed","conclusion":"success","head_sha":"%s","pull_requests":[{"number":123,"head":{"sha":"%s"}}]}\n' "$head" "$head" ;;
    'api repos/{owner}/{repo}/actions/jobs/20')
      printf '{"id":20,"run_id":10,"run_attempt":1,"name":"%s","status":"%s","conclusion":"%s","head_sha":"%s"}\n' "$identity" "$status" "$conclusion" "$tested" ;;
    'api repos/{owner}/{repo}/actions/runs/10')
      if [[ "${FAKE_EVIDENCE:-}" == empty-association || "${FAKE_EVIDENCE:-}" == copied-link ]]; then
        printf '{"id":10,"run_attempt":1,"event":"pull_request","path":"%s","status":"completed","conclusion":"success","head_sha":"%s","pull_requests":[]}\n' "$path" "$tested"
        return
      fi
      printf '{"id":10,"run_attempt":1,"event":"pull_request","path":"%s","status":"completed","conclusion":"%s","head_sha":"%s","pull_requests":[{"number":%d,"head":{"sha":"%s"}}]}\n' "$path" "$run_conclusion" "$tested" "${FAKE_PR_NUMBER:-123}" "$head" ;;
    *) return 1 ;;
  esac
}

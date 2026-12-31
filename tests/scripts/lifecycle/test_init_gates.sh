#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
[ -x "${ROOT}/scripts/lifecycle/init.sh" ] || {
	echo "canonical lifecycle preflight implementation is missing" >&2
	exit 1
}
inventory="$("${ROOT}/scripts/validation/affected-sensors.sh" --list)"
if [ "$(grep -Fxc tests/scripts/lifecycle/test_init_gates.sh <<<"$inventory")" -ne 1 ] \
	|| grep -Fxq tests/scripts/test_init_gates.sh <<<"$inventory"; then
	echo "preflight sensor identity must exist exactly once at its canonical path" >&2
	exit 1
fi
TMP_DIR="$(mktemp -d "${ROOT}/.test-init-gates.XXXXXX")"
OUT="${TMP_DIR}/out"
trap 'rm -rf "${TMP_DIR}"' EXIT

cd "$ROOT"

copy_init() {
	local target="$1"
	mkdir -p "${target}/scripts/lifecycle"
	mkdir -p "${target}/scripts/lib"
	cp "${ROOT}/scripts/lib/test-budget-lib.sh" "${target}/scripts/lib/"
	cp "${ROOT}/scripts/init.sh" "${target}/scripts/init.sh"
	cp "${ROOT}/scripts/lifecycle/init.sh" "${target}/scripts/lifecycle/init.sh"
}

# The real-root invocation deliberately fails GitHub auth before gate execution.
# This keeps the smoke check bounded while still exercising init.sh's real
# surface detection and fail-closed "skip gates" path.
DOCSBIN="${TMP_DIR}/docsbin"
mkdir -p "$DOCSBIN"
cat > "${DOCSBIN}/gh" <<'SH'
#!/usr/bin/env bash
case "$1" in
	auth) [ "${GH_AUTH_OK:-0}" = "1" ] ;;
	api) printf 'fixture-user\n' ;;
esac
SH
cat > "${DOCSBIN}/az" <<'SH'
#!/usr/bin/env bash
exit 1
SH
cat > "${DOCSBIN}/terraform" <<'SH'
#!/usr/bin/env bash
touch "${GATE_SENTINEL}"
case "$1" in
	fmt|validate) exit 0 ;;
esac
exit 0
SH
cat > "${DOCSBIN}/uv" <<'SH'
#!/usr/bin/env bash
if [ "$*" != "sync --all-groups" ]; then
	touch "${GATE_SENTINEL}"
fi
exit 0
SH
cat > "${DOCSBIN}/pnpm" <<'SH'
#!/usr/bin/env bash
touch "${GATE_SENTINEL}"
exit 0
SH
cat > "${DOCSBIN}/node" <<'SH'
#!/usr/bin/env bash
touch "${GATE_SENTINEL}"
exit 0
SH
chmod +x "${DOCSBIN}"/*
if GH_AUTH_OK=0 ALLOW_GH_UNAUTH=0 REQUIRE_AZ=0 \
	GATE_SENTINEL="${TMP_DIR}/real-root-gate-ran" PATH="${DOCSBIN}:${PATH}" \
	./scripts/init.sh >"$OUT" 2>&1; then
	cat "$OUT"
	echo "real-root smoke must use the fail-closed preflight path"
	exit 1
fi

if [ -e "${TMP_DIR}/real-root-gate-ran" ]; then
	echo "real-root smoke must not execute quality gates"
	exit 1
fi

grep -q "skipping gates until earlier preflight failures are fixed" "$OUT" || { cat "$OUT"; exit 1; }
if grep -q "Terraform surface detected" "$OUT"; then
	echo "init.sh must not report Terraform after the repository stack is removed"
	cat "$OUT"
	exit 1
fi

# --- Docs-only path: release metadata alone is not a Python product ----------
mkdir -p "${TMP_DIR}/docsrepo/scripts/lib" "${TMP_DIR}/docsrepo/scripts/validation"
copy_init "${TMP_DIR}/docsrepo"
cp -R "${ROOT}/profiles" "${TMP_DIR}/docsrepo/profiles"
cat > "${TMP_DIR}/docsrepo/pyproject.toml" <<'TOML'
[project]
name = "release-only-fixture"
version = "0.1.0"
[tool.uv]
package = false
[dependency-groups]
dev = ["ruff", "mypy", "pytest"]
[tool.semantic_release]
version_toml = ["pyproject.toml:project.version"]
TOML
(
	cd "${TMP_DIR}/docsrepo"
	git init -q -b main
	git config commit.gpgsign false
	printf '# docs-only fixture\n' > README.md
	GH_AUTH_OK=1 ALLOW_GH_UNAUTH=0 REQUIRE_AZ=0 \
		PATH="${DOCSBIN}:${PATH}" ./scripts/init.sh >"$OUT"
)
grep -q "docs-only project" "$OUT" || { cat "$OUT"; exit 1; }
if grep -q "Python surface detected" "$OUT"; then
	echo "dormant release tooling must not activate Python product gates"
	cat "$OUT"
	exit 1
fi
grep -q "shellcheck" "$OUT" || { cat "$OUT"; exit 1; }
# markdownlint must NOT be presented as a required local gate in the docs-only flow.
if grep -q "markdownlint" "$OUT"; then
	echo "init.sh docs-only output must not recommend markdownlint as a required gate"
	cat "$OUT"
	exit 1
fi

mkdir -p "${TMP_DIR}/repo/scripts/lib" "${TMP_DIR}/repo/scripts/validation" "${TMP_DIR}/fakebin"
copy_init "${TMP_DIR}/repo"
cp "${ROOT}/scripts/validation/python-gates.sh" "${TMP_DIR}/repo/scripts/validation/python-gates.sh"
cp -R "${ROOT}/profiles" "${TMP_DIR}/repo/profiles"
cat > "${TMP_DIR}/fakebin/gh" <<'SH'
#!/usr/bin/env bash
printf 'gh %s\n' "$*" >> "$GATE_LOG"
if [ "$1 $2" = "auth token" ]; then echo fixture; exit 0; fi
case "$1" in
	auth) exit 0 ;;
	api) printf 'fixture-user\n' ;;
esac
SH
cat > "${TMP_DIR}/fakebin/az" <<'SH'
#!/usr/bin/env bash
if [ "$1" = "account" ] && [ "$2" = "show" ]; then
	printf 'az %s\n' "$*" >> "$GATE_LOG"
	printf 'fixture-sub\n'
	exit 0
fi
SH
cat > "${TMP_DIR}/fakebin/uv" <<'SH'
#!/usr/bin/env bash
printf 'uv %s\n' "$*" >> "${GATE_LOG}"
if [ "${CHECK_FEED:-0}" = 1 ]; then
	case " $* " in
	*" export "*)
		[ -z "${UV_DEFAULT_INDEX:-}" ] && [[ "$*" = *--offline*--locked*--all-groups* ]] || exit 1
		[ "${STALE_LOCK:-0}" != 1 ] || exit 1
		echo 'fixture==1 --hash=sha256:fixture'
		exit 0 ;;
	*" pip sync "*)
		for requirements in "$@"; do :; done
		[ "${UV_DEFAULT_INDEX:-}" = https://example.invalid/simple ] &&
			[[ "$*" = *--require-hashes*--only-binary=:all:* ]] &&
			grep -q 'fixture==1' "$requirements" && [ "${FAIL_FEED:-0}" != 1 ] || exit 1
		exit 0 ;;
	*" run "*) [ "${UV_OFFLINE:-}" = 1 ] && [ "${UV_FROZEN:-}" = 1 ] || exit 1 ;;
	*" venv "*) exit 0 ;;
	*) exit 1 ;;
	esac
fi
if [ "${STALE_LOCK:-0}" = 1 ] && [[ "$*" = 'lock --check' || "$*" = *--locked* ]]; then
	echo 'stale uv.lock' >&2
	exit 1
fi
if [ "$1 ${2:-}" = 'run python' ]; then shift 2; exec python3 "$@"; fi
case "$1 $2" in
	"sync --all-groups") exit 0 ;;
	"run ruff") exit 0 ;;
	"run mypy") exit 0 ;;
	"run pytest") exit 0 ;;
esac
exit 0
SH
cat > "${TMP_DIR}/fakebin/pnpm" <<'SH'
#!/usr/bin/env bash
printf 'pnpm %s\n' "$*" >> "${GATE_LOG}"
exit 0
SH
cat > "${TMP_DIR}/fakebin/node" <<'SH'
#!/usr/bin/env bash
exit 0
SH
cat > "${TMP_DIR}/fakebin/terraform" <<'SH'
#!/usr/bin/env bash
printf 'terraform %s\n' "$*" >> "${GATE_LOG}"
case "$1" in
	fmt|validate) exit 0 ;;
esac
exit 0
SH
chmod +x "${TMP_DIR}/fakebin"/*

cd "${TMP_DIR}/repo"
git init -q -b main
git config commit.gpgsign false
mkdir -p .github
cp "$ROOT/scripts/lib/github-identity-lib.sh" scripts/lib/
printf 'HARNESS_GH_ACCOUNT=fixture-user\nHARNESS_GIT_EMAIL=test@example.invalid\n' >.github/harness-identity.env
printf '[project]\nname = "fixture"\nversion = "0.1.0"\n' > pyproject.toml
printf '{"scripts":{"format":"true","lint":"true","test":"true"}}\n' > package.json
printf 'lockfileVersion: "9.0"\n' > pnpm-lock.yaml
printf '# fixture\n' > main.tf
mkdir -p tests
printf 'def test_fixture():\n    assert True\n' > tests/test_fixture.py

GH_AUTH_OK=0 ALLOW_GH_UNAUTH=0 REQUIRE_AZ=0 \
	GATE_LOG="${TMP_DIR}/gate.log" PATH="${TMP_DIR}/fakebin:${PATH}" ./scripts/init.sh >"$OUT"

grep -q "Python surface detected" "$OUT" || { cat "$OUT"; exit 1; }
grep -q "Node surface detected (package.json, pnpm)" "$OUT" || { cat "$OUT"; exit 1; }
grep -q "Terraform surface detected" "$OUT" || { cat "$OUT"; exit 1; }
grep -q "uv environment synced" "$OUT" || { cat "$OUT"; exit 1; }
grep -q "node tests passing" "$OUT" || { cat "$OUT"; exit 1; }
grep -q "terraform fmt clean" "$OUT" || { cat "$OUT"; exit 1; }
grep -qF "uv run pytest -q" "${TMP_DIR}/gate.log" || { cat "${TMP_DIR}/gate.log"; exit 1; }
grep -qF "pnpm run test" "${TMP_DIR}/gate.log" || { cat "${TMP_DIR}/gate.log"; exit 1; }
grep -qF "fmt -check" "${TMP_DIR}/gate.log" || { cat "${TMP_DIR}/gate.log"; exit 1; }

# Both paths must inspect their own checkout, even from an unrelated cwd.
cp "${ROOT}/uv.lock" uv.lock
mkdir -p .github/workflows
cp "${ROOT}/.github/workflows/python-ci.yml" .github/workflows/
if STALE_LOCK=1 REQUIRE_AZ=0 GATE_LOG="${TMP_DIR}/gate.log" PATH="${TMP_DIR}/fakebin:${PATH}" \
	./scripts/init.sh >"$OUT" 2>&1; then
	grep -Fq 'uv lock --check' "$OUT" || { echo 'local sync silently accepted stale uv.lock'; exit 1; }
else
	grep -Fq 'lock' "$OUT" || { cat "$OUT"; exit 1; }
fi
(
	unset CI UV_FROZEN UV_OFFLINE
	export CHECK_FEED=1 UV_DEFAULT_INDEX=https://example.invalid/simple
	export GATE_LOG="${TMP_DIR}/feed.log"
	feed_entry() { PATH="${TMP_DIR}/fakebin:${PATH}" "$entry"; }
	mv pyproject.toml fixture.toml
	cp "$ROOT/pyproject.toml" pyproject.toml
	touch tests/harness-dev-sensors.txt
	for entry in ./scripts/init.sh ./scripts/validation/python-gates.sh; do
		: > "$GATE_LOG"
		feed_entry >"$OUT" 2>&1 || { cat "$OUT" "$GATE_LOG"; exit 1; }
		grep -q 'pip sync' "$GATE_LOG" && grep -q 'run pytest' "$GATE_LOG" || exit 1
		: > "$GATE_LOG"
		if STALE_LOCK=1 feed_entry >"$OUT" 2>&1 || grep -q 'pip sync' "$GATE_LOG"; then
			echo "stale portable lock reached install: $entry"; exit 1
		fi
		if FAIL_FEED=1 feed_entry >"$OUT" 2>&1 || grep -Eq 'uv (run|sync)' "$GATE_LOG"; then
			echo "feed failure did not stop validation: $entry"; exit 1
		fi
	done
	rm tests/harness-dev-sensors.txt
	mv fixture.toml pyproject.toml
)
rm uv.lock .github/workflows/python-ci.yml
git config user.name "Harness Test"
git config user.email "harness-test@example.invalid"
git add scripts profiles pyproject.toml package.json pnpm-lock.yaml main.tf tests
git commit -qm 'test: preflight checkout fixture'
git worktree add -q -b feature/issue-07-preflight "${TMP_DIR}/linked"
for checkout in "${TMP_DIR}/repo" "${TMP_DIR}/linked"; do
	for entry in scripts/init.sh scripts/lifecycle/init.sh; do
		: > "${TMP_DIR}/gate.log"
		(cd "$TMP_DIR" && REQUIRE_AZ=0 GATE_LOG="${TMP_DIR}/gate.log" \
			PATH="${TMP_DIR}/fakebin:${PATH}" "${checkout}/${entry}") >"$OUT" 2>&1 \
			|| { cat "$OUT"; echo "cwd-independent preflight failed: ${entry}"; exit 1; }
		for probe in 'gh api user' 'gh auth status' 'az account show' 'uv run pytest'; do
			[ "$(grep -c "^$probe" "${TMP_DIR}/gate.log")" = 1 ] \
				|| { cat "${TMP_DIR}/gate.log"; echo "expected one fresh $probe per preflight"; exit 1; }
		done
		for surface in Python Node Terraform; do
			grep -q "${surface} surface detected" "$OUT" \
				|| { cat "$OUT"; echo "preflight inspected caller cwd instead of ${checkout}"; exit 1; }
		done
	done
done
mv scripts/lifecycle/init.sh scripts/lifecycle/init.disabled
if PATH="${TMP_DIR}/fakebin:${PATH}" ./scripts/init.sh >"$OUT" 2>&1; then
	echo "public preflight must not retain a duplicate implementation or source fallback"
	exit 1
fi
mv scripts/lifecycle/init.disabled scripts/lifecycle/init.sh

# --- Failed-gate reporting ---------------------------------------------------
# A failing quality gate must be REPORTED and turn the run into a hard failure
# (exit 1), not be swallowed. Use a Python-only repo with a fake uv whose
# `ruff format --check` gate fails while `sync` succeeds.
FAILBIN="${TMP_DIR}/failbin"
mkdir -p "${TMP_DIR}/failrepo/scripts/lib" "${TMP_DIR}/failrepo/scripts/validation" "$FAILBIN"
copy_init "${TMP_DIR}/failrepo"
cp "${ROOT}/scripts/validation/python-gates.sh" "${TMP_DIR}/failrepo/scripts/validation/python-gates.sh"
cp -R "${ROOT}/profiles" "${TMP_DIR}/failrepo/profiles"
cat > "${FAILBIN}/gh" <<'SH'
#!/usr/bin/env bash
case "$1" in
	auth) exit 0 ;;
	api) printf 'fixture-user\n' ;;
esac
SH
cat > "${FAILBIN}/uv" <<'SH'
#!/usr/bin/env bash
case "$*" in
	"sync --all-groups") exit 0 ;;
	"run ruff format --check .") exit 1 ;;
	*) exit 0 ;;
esac
SH
chmod +x "${FAILBIN}"/*

cd "${TMP_DIR}/failrepo"
git init -q -b main
git config user.name "Harness Test"
git config user.email "harness-test@example.invalid"
printf '[project]\nname = "fixture"\nversion = "0.1.0"\n' > pyproject.toml

if GH_AUTH_OK=0 ALLOW_GH_UNAUTH=0 REQUIRE_AZ=0 \
	PATH="${FAILBIN}:${PATH}" ./scripts/init.sh >"$OUT" 2>&1; then
	cat "$OUT"
	echo "init.sh must hard-fail when a quality gate fails"
	exit 1
fi
grep -qi "ruff format would reformat" "$OUT" || { cat "$OUT"; echo "failed gate was not reported"; exit 1; }
grep -qi "Preflight FAILED" "$OUT" || { cat "$OUT"; echo "failed gate did not surface a preflight failure"; exit 1; }

printf 'init gates smoke passed\n'
(

cd "$ROOT"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

# --- Restricted bin: real coreutils + git, plus controllable fake gh / az -----
BIN="${TMP_DIR}/bin"
mkdir -p "$BIN"
for tool in bash sh env git basename dirname find grep sed tr cut head cat rm mkdir ls uname awk sleep printf mktemp perl rmdir mv mkfifo; do
  p="$(command -v "$tool" || true)"
  [ -n "$p" ] && ln -sf "$p" "${BIN}/${tool}"
done

# gh: `auth status` succeeds only when GH_AUTH_OK=1 (default 1); api user prints a login.
cat > "${BIN}/gh" <<'SH'
#!/usr/bin/env bash
case "$1 ${2:-}" in
  "auth status") [ "${GH_AUTH_OK:-1}" = "1" ] ; exit ;;
  "api user")    printf 'fixture-user\n' ; exit 0 ;;
esac
exit 1
SH
chmod +x "${BIN}/gh"

# az: `account show` succeeds only when AZ_OK=1 (default 1).
cat > "${BIN}/az" <<'SH'
#!/usr/bin/env bash
if [ "$1" = "account" ] && [ "$2" = "show" ]; then
  [ "${AZ_OK:-1}" = "1" ] || exit 1
  printf 'fixture-sub\n'
  exit 0
fi
exit 0
SH
chmod +x "${BIN}/az"

# new_repo <name> — a fresh docs-only git repo carrying a copy of init.sh.
new_repo() {
  local dir="${TMP_DIR}/$1"
  mkdir -p "${dir}/scripts/lib" "${dir}/scripts/validation"
  copy_init "$dir"
  cp -R "${ROOT}/profiles" "${dir}/profiles"
  git -C "$dir" init -q -b main
  git -C "$dir" config user.name "Harness Test"
  git -C "$dir" config user.email "harness-test@example.invalid"
  git -C "$dir" config commit.gpgsign true   # signing ON unless a test turns it off
  printf 'fixture\n' > "${dir}/README.md"
  printf '%s' "$dir"
}

# run_init <repo> — run init.sh under the restricted PATH; capture output + status.
# Extra VAR=VAL args are exported for the run. Echoes the exit code; writes
# combined output to $OUT.
OUT="${TMP_DIR}/out.txt"
run_init() {
  local dir="$1"; shift
  ( cd "$dir"
    for kv in "$@"; do export "${kv?}"; done
    PATH="${BIN}" ./scripts/init.sh
  ) >"$OUT" 2>&1
}

# --- 1. GitHub auth failure is HARD ------------------------------------------
r="$(new_repo gh-hard)"
if run_init "$r" GH_AUTH_OK=0; then
  cat "$OUT"; fail "gh auth failure must be a hard failure (exit 1)"
fi
grep -qi "gh not authenticated" "$OUT" || { cat "$OUT"; fail "missing gh-not-authenticated message"; }

# --- 2a. Azure optional by default (warn, exit 0) ----------------------------
r="$(new_repo az-default)"
if ! run_init "$r" AZ_OK=0; then
  cat "$OUT"; fail "az failure must NOT block by default (expected exit 0 warning)"
fi
grep -qi "az not authenticated" "$OUT" || { cat "$OUT"; fail "missing az optional warning"; }

# --- 2b. Azure hard with REQUIRE_AZ=1 ----------------------------------------
r="$(new_repo az-required)"
if run_init "$r" AZ_OK=0 REQUIRE_AZ=1; then
  cat "$OUT"; fail "REQUIRE_AZ=1 with az down must be a hard failure"
fi
grep -qi "REQUIRE_AZ=1" "$OUT" || { cat "$OUT"; fail "missing REQUIRE_AZ hard-fail message"; }

# Required Terraform preflight must inspect each source directory, not $PWD.
r="$(new_repo terraform)"
deep="infra/stacks/deep/example stack"
mkdir -p "$r/$deep/.terraform" "$r/infra/other" "$r/.worktrees/unrelated"
printf 'output "bad" { value = var.not_declared }\n' >"$r/$deep/main.tf"
printf '{}\n' >"$r/infra/other/main.tf.json"
printf 'invalid\n' >"$r/.worktrees/unrelated/main.tf"
if run_init "$r" REQUIRE_AZ=1; then fail "required Terraform CLI missing but preflight passed"; fi
grep -qi 'terraform.*not installed' "$OUT" || { cat "$OUT"; fail "missing tool not diagnosed"; }
run_init "$r" REQUIRE_AZ=0 || fail "optional missing Terraform should warn"
cat >"$BIN/terraform" <<'SH'
#!/usr/bin/env bash
set -eu
case "$1" in
  -chdir=*) cd "${1#-chdir=}"; shift ;;
esac
printf '%s|%s\n' "$PWD" "$*" >>"$TF_LOG"
case "$1" in
  fmt) [ "$*" = "fmt -check" ];;
  init) [[ " $* " == *' -backend=false '* && " $* " == *' -input=false '* && " $* " == *' -lockfile=readonly '* ]] &&
    [ "${BREAK_INIT:-0}" = 0 ] && printf '%s\n' "$PWD" >"$TF_DATA_DIR/proof";;
  validate) [ "$(cat "$TF_DATA_DIR/proof")" = "$PWD" ] && ! grep -qs 'var.not_declared' main.tf;;
  *) exit 1;;
esac
SH
chmod +x "$BIN/terraform"
if run_init "$r" REQUIRE_AZ=1 TF_LOG="$r/log"; then fail "empty root hid invalid nested variable"; fi
grep -Fq "$deep|validate" "$r/log" || fail "did not validate deep configuration"
printf 'output "good" { value = 1 }\n' >"$r/$deep/main.tf"
run_init "$r" REQUIRE_AZ=1 TF_LOG="$r/log" || { cat "$OUT"; fail "independent roots failed"; }
grep -Fq 'infra/other|validate' "$r/log" || fail "second JSON configuration not validated"
if grep -Fq '.worktrees/' "$r/log"; then fail "validated unrelated worktree"; fi
if run_init "$r" REQUIRE_AZ=1 TF_LOG="$r/log" BREAK_INIT=1; then fail "failed init passed"; fi
grep -qi 'terraform init failed' "$OUT" || fail "failed init not diagnosed"
rm "$BIN/terraform"
if command -v terraform >/dev/null 2>&1; then
  ln -s "$(command -v terraform)" "$BIN/terraform"
  # Terraform loads linked source files too; this must remain a selected root.
  mv "$r/$deep/main.tf" "$r/shared-source.hcl"
  ln -s ../../../../shared-source.hcl "$r/$deep/main.tf"
  printf 'output "bad" { value = var.not_declared }\n' >"$r/$deep/main.tf"
  if run_init "$r" REQUIRE_AZ=1 CHECKPOINT_DISABLE=1; then fail "real Terraform accepted invalid nested root"; fi
  grep -qi 'undeclared input variable' "$OUT" || { cat "$OUT"; fail "wrong Terraform failure"; }
  printf 'output "good" { value = 1 }\n' >"$r/$deep/main.tf"
  run_init "$r" REQUIRE_AZ=1 CHECKPOINT_DISABLE=1 || { cat "$OUT"; fail "valid provider-free Terraform failed"; }
  rm "$BIN/terraform"
fi
mv "$BIN/find" "$BIN/real-find"
cat >"$BIN/find" <<'SH'
#!/usr/bin/env bash
case "$*" in *'*.tf.json'*) exit 1;; esac
exec real-find "$@"
SH
chmod +x "$BIN/find"
if run_init "$r" REQUIRE_AZ=1; then fail "failed discovery treated as empty"; fi
grep -qi 'Terraform configuration discovery failed' "$OUT" || fail "missing discovery failure diagnostic"
mv -f "$BIN/real-find" "$BIN/find"

# --- 3. Commit signing disabled is a WARNING ---------------------------------
r="$(new_repo signing)"
git -C "$r" config commit.gpgsign false
if ! run_init "$r"; then
  cat "$OUT"; fail "disabled commit signing must warn, not fail"
fi
grep -qi "commit signing not enabled" "$OUT" || { cat "$OUT"; fail "missing commit-signing warning"; }

# --- 4. Detected surface whose tool is absent is a WARNING -------------------
# package.json present but `node` is not on the restricted PATH -> warn, exit 0.
r="$(new_repo node-missing)"
printf '{"name":"fixture"}\n' > "${r}/package.json"
if ! run_init "$r"; then
  cat "$OUT"; fail "missing language tool must warn, not fail"
fi
grep -qi "Node surface detected" "$OUT" || { cat "$OUT"; fail "missing Node surface detection"; }
grep -qi "node is not installed" "$OUT" || { cat "$OUT"; fail "missing 'node not installed' warning"; }

printf 'init preflight checks passed\n'
)

(

cd "$ROOT"
TMP_DIR="$(mktemp -d)"
OUT="$(mktemp)"
trap 'rm -rf "${TMP_DIR}"; rm -f "${OUT}"' EXIT

cd "$ROOT"

make_gh() {
  mkdir -p "$1"
  cat > "$1/gh" <<'SH'
#!/usr/bin/env bash
case "$1" in
	auth) exit 0 ;;
	api) printf 'fixture-user\n' ;;
esac
SH
  chmod +x "$1/gh"
}

# --- Case (a): wiring — init.sh must read the descriptor, not a hard-coded string
a="${TMP_DIR}/a"
mkdir -p "$a/scripts/lib" "$a/scripts/validation" "$a/profiles" "$a/bin"
copy_init "$a"
cat > "$a/profiles/python.profile.sh" <<'SH'
# shellcheck shell=bash
# shellcheck disable=SC2034
PROFILE_ID="python"
PROFILE_DETECT="pyproject.toml"
PROFILE_TOOL_REQUIREMENTS="uv"
PROFILE_INSTRUCTIONS="x"
PROFILE_FRAMEWORKS="x"
PROFILE_SURFACE_LABEL="STUB-PY-SURFACE"
profile_detect() { [ -f "$PWD/pyproject.toml" ]; }
PROFILE_SYNC_OK="STUB-SYNC-OK"
PROFILE_SYNC_FAIL="x"
PROFILE_SYNC_FIX="x"
PROFILE_TOOL_MISSING="x"
PROFILE_TOOL_MISSING_FIX="x"
PROFILE_SYNC_SKIP_MSG="x"
profile_sync() { uv sync --all-groups; }
PROFILE_GATES=(test)
profile_gate_test() { uv run pytest -q; }
PROFILE_GATE_test_OK="STUB-TEST-OK"
PROFILE_GATE_test_FAIL="x"
PROFILE_GATE_test_FIX="x"
SH
make_gh "$a/bin"
cat > "$a/bin/uv" <<'SH'
#!/usr/bin/env bash
exit 0
SH
chmod +x "$a/bin/uv"
( cd "$a" && git init -q -b main && printf '[project]\nname="x"\n' > pyproject.toml
  PATH="$a/bin:${PATH}" ./scripts/init.sh >"$OUT" 2>&1 ) || { cat "$OUT"; echo "case-a init.sh failed"; exit 1; }
grep -q "STUB-PY-SURFACE" "$OUT" || { cat "$OUT"; echo "case-a: surface label not read from descriptor"; exit 1; }
grep -q "STUB-SYNC-OK" "$OUT" || { cat "$OUT"; echo "case-a: sync OK not read from descriptor"; exit 1; }
grep -q "STUB-TEST-OK" "$OUT" || { cat "$OUT"; echo "case-a: gate OK not read from descriptor"; exit 1; }

# --- Case (b): Python parity with the REAL descriptor ------------------------
b="${TMP_DIR}/b"
mkdir -p "$b/scripts/lib" "$b/scripts/validation" "$b/bin"
copy_init "$b"
cp "${ROOT}/scripts/validation/python-gates.sh" "$b/scripts/validation/python-gates.sh"
cp -R "${ROOT}/profiles" "$b/profiles"
make_gh "$b/bin"
cat > "$b/bin/uv" <<'SH'
#!/usr/bin/env bash
if [ "$1 ${2:-}" = 'run python' ]; then shift 2; exec python3 "$@"; fi
exit 0
SH
chmod +x "$b/bin/uv"
printf 'def fixture() -> int:\n    return 1\n' >"$b/product.py"
( cd "$b" && git init -q -b main && printf '[project]\nname="x"\n' > pyproject.toml
  PATH="$b/bin:${PATH}" ./scripts/init.sh >"$OUT" 2>&1 ) || { cat "$OUT"; echo "case-b init.sh failed"; exit 1; }
for s in "Python surface detected (source or product configuration)" "uv environment synced" \
         "ruff format clean" "ruff clean" "mypy clean" "pytest passing"; do
  grep -qF "$s" "$OUT" || { cat "$OUT"; echo "case-b: missing parity string: $s"; exit 1; }
done

# --- Case (c): a failing gate hard-fails -------------------------------------
c="${TMP_DIR}/c"
mkdir -p "$c/scripts/lib" "$c/scripts/validation" "$c/bin"
copy_init "$c"
cp "${ROOT}/scripts/validation/python-gates.sh" "$c/scripts/validation/python-gates.sh"
cp -R "${ROOT}/profiles" "$c/profiles"
make_gh "$c/bin"
cat > "$c/bin/uv" <<'SH'
#!/usr/bin/env bash
case "$*" in
	"sync --all-groups") exit 0 ;;
	"run ruff format --check .") exit 1 ;;
	*) exit 0 ;;
esac
SH
chmod +x "$c/bin/uv"
if ( cd "$c" && git init -q -b main && printf '[project]\nname="x"\n' > pyproject.toml
     PATH="$c/bin:${PATH}" ./scripts/init.sh >"$OUT" 2>&1 ); then
  cat "$OUT"; echo "case-c: init.sh must hard-fail on a failing gate"; exit 1
fi
grep -qF "ruff format would reformat" "$OUT" || { cat "$OUT"; echo "case-c: failing gate not reported"; exit 1; }
grep -qi "Preflight FAILED" "$OUT" || { cat "$OUT"; echo "case-c: no preflight failure surfaced"; exit 1; }

# --- Case (d): docs-only parity ----------------------------------------------
d="${TMP_DIR}/d"
mkdir -p "$d/scripts/lib" "$d/scripts/validation" "$d/bin"
copy_init "$d"
cp -R "${ROOT}/profiles" "$d/profiles"
make_gh "$d/bin"
( cd "$d" && git init -q -b main
  PATH="$d/bin:${PATH}" ./scripts/init.sh >"$OUT" 2>&1 ) || { cat "$OUT"; echo "case-d init.sh failed"; exit 1; }
grep -q "docs-only project surface detected" "$OUT" || { cat "$OUT"; echo "case-d: docs-only label missing"; exit 1; }
grep -q "shellcheck" "$OUT" || { cat "$OUT"; echo "case-d: shellcheck advisory missing"; exit 1; }

printf '\nprofile_detect() { return 2; }\n' >>"$a/profiles/python.profile.sh"
if (cd "$a" && PATH="$a/bin:${PATH}" ./scripts/init.sh >"$OUT" 2>&1); then
	cat "$OUT"; echo "surface discovery error must not pass as docs-only"; exit 1
fi
grep -q "surface discovery failed" "$OUT" || { cat "$OUT"; exit 1; }

printf 'init profile wiring/parity passed\n'
)

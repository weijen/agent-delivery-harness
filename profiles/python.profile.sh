# Python profile descriptor — issue #35.
#
# Bash-sourced profile descriptor. scripts/init.sh sources this file and drives
# the Python surface label, dependency sync, and quality gates from the values
# and functions declared here, instead of hard-coding them. See profiles/README.md
# for the descriptor contract.
#
# shellcheck shell=bash
# These PROFILE_* variables are consumed by scripts/init.sh after sourcing, not
# within this file, so shellcheck cannot see their use.
# shellcheck disable=SC2034

# --- Metadata (Profile Interface fields) -------------------------------------
PROFILE_ID="python"
PROFILE_DETECT="pyproject.toml"
PROFILE_VARIANTS=""                                   # single package manager (uv); no variants
PROFILE_TOOL_REQUIREMENTS="uv"
PROFILE_INSTRUCTIONS=".github/instructions/python.instructions.md"
PROFILE_FRAMEWORKS="FastAPI Django Flask"
PROFILE_SURFACE_LABEL="Python surface detected (source or product configuration)"
# Advisory workflow text signatures for preflight, not evidence of execution.
PROFILE_CI_SIGNATURES="python-gates\\.sh"

# --- Detection ---------------------------------------------------------------
profile_python_sources() {
	find . -type d \( -name .git -o -name .venv -o -name venv \
		-o -name node_modules -o -name .worktrees -o -name .copilot-tracking \) -prune -o \
		-type f \( -name '*.py' -o -name '*.pyi' \) -print
}

profile_detect() {
	local config sources
	for config in setup.py setup.cfg pytest.ini tox.ini mypy.ini .mypy.ini ruff.toml .ruff.toml; do
		[ ! -f "$config" ] || return 0
	done
	if [ -f pyproject.toml ]; then
		if awk '
			/^[[:space:]]*\[/ &&
			$0 !~ /^[[:space:]]*\[(project|dependency-groups|tool\.(uv|semantic_release)(\.[^]]+)?)\][[:space:]]*(#.*)?$/ { found=1 }
			END { exit !found }
		' pyproject.toml; then
			return 0
		fi
		# A non-package uv tool environment is not itself a Python product.
		if ! awk '
			/^[[:space:]]*\[/ { uv = ($0 ~ /^[[:space:]]*\[tool\.uv\][[:space:]]*(#.*)?$/) }
			uv && /^[[:space:]]*package[[:space:]]*=[[:space:]]*false[[:space:]]*(#.*)?$/ { found=1 }
			END { exit !found }
		' pyproject.toml; then
			return 0
		fi
	fi
	if ! sources="$(profile_python_sources)"; then
		printf 'Python profile: source discovery failed\n' >&2
		return 2
	fi
	[ -n "$sources" ]
}

# --- Dependency sync ---------------------------------------------------------
PROFILE_SYNC_OK="uv environment synced"
PROFILE_SYNC_FAIL="uv sync failed"
PROFILE_SYNC_FIX="inspect: uv sync --all-groups"
PROFILE_TOOL_MISSING="uv not installed but pyproject.toml present"
PROFILE_TOOL_MISSING_FIX="install: curl -LsSf https://astral.sh/uv/install.sh | sh"
PROFILE_SYNC_SKIP_MSG="no pyproject.toml yet — skipping uv sync (will become a hard check once code lands)"

# Only the harness's non-package tool environment has a single portable index.
PROFILE_LOCAL_TOOLS=0
if [ -z "${CI:-}" ] && [ -f tests/harness-dev-sensors.txt ] && [ -f pyproject.toml ] &&
	grep -Fxq 'name = "agent-delivery-harness-trace-tools"' pyproject.toml; then
	PROFILE_LOCAL_TOOLS=1
	PROFILE_SYNC_FIX="check uv.lock, the installed Python and your configured uv feed"
fi

profile_export_tools() (
	# --no-config alone still reads index overrides from the environment.
	unset UV_DEFAULT_INDEX UV_INDEX UV_INDEX_URL UV_EXTRA_INDEX_URL UV_NO_INDEX UV_FIND_LINKS UV_CONFIG_FILE
	UV_FROZEN=0 uv --no-config --offline --no-python-downloads export --locked --all-groups \
		--no-emit-project --format requirements-txt
)

profile_install_tools() (
	local requirements
	requirements="$(mktemp)" || return 1
	trap 'rm -f "$requirements"' EXIT
	profile_export_tools >"$requirements" || return 1
	if [ ! -x .venv/bin/python ]; then
		uv --no-python-downloads venv .venv || return 1
	fi
	uv --no-python-downloads pip sync --python .venv/bin/python \
		--require-hashes --only-binary=:all: "$requirements"
)

profile_sync() {
	if [ "$PROFILE_LOCAL_TOOLS" != 1 ]; then
		uv sync --all-groups
	elif [ "${UV_FROZEN:-}" = 1 ] && [ "${UV_OFFLINE:-}" = 1 ]; then
		profile_export_tools >/dev/null && UV_PROJECT_ENVIRONMENT=.venv uv sync --all-groups
	else
		profile_install_tools
	fi
}

# --- Quality gates -----------------------------------------------------------
# Ordered gate slots. Each slot <g> has a profile_gate_<g> command function and
# PROFILE_GATE_<g>_OK / _FAIL / _FIX message strings. A language without a given
# gate simply omits the slot from PROFILE_GATES (empty slots are valid).
PROFILE_GATES=(format_check lint typecheck test)

profile_gate_format_check() { ./scripts/validation/python-gates.sh format_check; }
PROFILE_GATE_format_check_OK="ruff format clean"
PROFILE_GATE_format_check_FAIL="ruff format would reformat"
PROFILE_GATE_format_check_FIX="uv run ruff format ."

profile_gate_lint() { ./scripts/validation/python-gates.sh lint; }
PROFILE_GATE_lint_OK="ruff clean"
PROFILE_GATE_lint_FAIL="ruff failed"
PROFILE_GATE_lint_FIX="uv run ruff check"

profile_gate_typecheck() { ./scripts/validation/python-gates.sh typecheck; }
PROFILE_GATE_typecheck_OK="mypy clean"
PROFILE_GATE_typecheck_FAIL="mypy failed"
PROFILE_GATE_typecheck_FIX="./scripts/validation/python-gates.sh typecheck"

profile_gate_test() { ./scripts/validation/python-gates.sh test; }
PROFILE_GATE_test_OK="pytest passing"
PROFILE_GATE_test_FAIL="pytest failed"
PROFILE_GATE_test_FIX="uv run pytest"
PROFILE_GATE_test_SKIP="pytest skipped — no Python tests collected"

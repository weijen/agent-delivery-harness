"""Share successful profile cases with status sensors in one validation run."""

import json
import os
import shutil
import subprocess
import sys
from hashlib import sha256
from importlib.metadata import distributions
from pathlib import Path

import pytest

_session = os.environ.get("HARNESS_TEST_SESSION")
_phase = os.environ.get("HARNESS_PYTEST_PHASE")
_passed: set[str] = set()
_start: str | None = None


def _evidence(config: pytest.Config) -> Path:
    # Nested fixture checkouts share the budget, not their test results.
    root = sha256(os.fsencode(config.rootpath)).hexdigest()
    return Path(os.environ["HARNESS_TEST_SESSION"]) / f"pytest-{root}.json"


def _inputs(config: pytest.Config) -> str | None:
    # Only clean candidates can be identified by HEAD. Never persist environment values.
    root = config.rootpath
    uv = shutil.which("uv")
    if not uv:
        return None
    try:
        head = subprocess.check_output(
            ["git", "rev-parse", "--verify", "HEAD"],
            cwd=root,
            stderr=subprocess.DEVNULL,
        )
        if subprocess.check_output(
            ["git", "status", "--porcelain", "--untracked-files=normal"], cwd=root
        ):
            return None
        tools = []
        for name in (sys.executable, uv):
            stat = Path(name).stat()
            tools.append((name, stat.st_dev, stat.st_ino, stat.st_ctime_ns))
        packages = sorted((d.name, d.version) for d in distributions())
    except OSError, subprocess.CalledProcessError:
        return None
    # These describe the shell, budget worker and its private scratch directory.
    transient = {
        "_",
        "SHLVL",
        "OLDPWD",
        "HARNESS_PYTEST_PHASE",
        "HARNESS_TEST_ACTIVE",
        "HARNESS_SENSOR_CONCURRENCY",
        "TMPDIR",
    }
    env = sorted((k, v) for k, v in os.environ.items() if k not in transient)
    return sha256(head + json.dumps([tools, packages, env]).encode()).hexdigest()


def _digest(inputs: str, cases: list[str]) -> str:
    return sha256((inputs + json.dumps(cases)).encode()).hexdigest()


def pytest_sessionstart(session: pytest.Session) -> None:
    global _start
    if not _session:
        return
    if _phase == "profile":
        _evidence(session.config).unlink(missing_ok=True)
        _passed.clear()
        _start = None
    if os.getenv("PROJECT_STATUS_LIVE_TARGET"):
        return
    # Offline cases run with synthetic identities, never the login exported by init.
    for key in (
        "GH_TOKEN",
        "GITHUB_TOKEN",
        "HARNESS_GH_ACCOUNT",
        "HARNESS_GIT_NAME",
        "HARNESS_GIT_EMAIL",
    ):
        os.environ.pop(key, None)
    if (
        not os.getenv("CI")
        and (session.config.rootpath / "tests/harness-dev-sensors.txt").is_file()
    ):
        # Match the harness profile's local tool policy for child processes too.
        os.environ.setdefault("UV_PROJECT_ENVIRONMENT", ".venv")
        os.environ.setdefault("UV_FROZEN", "1")
        os.environ.setdefault("UV_OFFLINE", "1")
    if _phase == "profile":
        _start = _inputs(session.config)


def pytest_runtest_logreport(report: pytest.TestReport) -> None:
    if _phase == "profile" and report.when == "call" and report.passed:
        _passed.add(report.nodeid)


def pytest_sessionfinish(session: pytest.Session, exitstatus: int) -> None:
    if (
        _start
        and exitstatus == pytest.ExitCode.OK
        and _start == _inputs(session.config)
    ):
        cases = sorted(_passed)
        _evidence(session.config).write_text(
            json.dumps([_digest(_start, cases), cases])
        )


def pytest_collection_modifyitems(
    config: pytest.Config, items: list[pytest.Item]
) -> None:
    if not _session or _phase == "profile" or os.getenv("PROJECT_STATUS_LIVE_TARGET"):
        return
    path = _evidence(config)
    try:
        record = json.loads(path.read_bytes())
    except OSError, ValueError:
        return
    if not isinstance(record, list) or len(record) != 2:
        return
    digest, cases = record
    if not isinstance(cases, list) or not all(isinstance(case, str) for case in cases):
        return
    current = _inputs(config)
    if not current or digest != _digest(current, cases):
        return
    passed = set(cases)
    for item in items:
        if item.nodeid in passed:
            item.add_marker(
                pytest.mark.skip(reason="passed in this gate's Python profile")
            )

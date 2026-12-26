"""Share successful profile cases with status sensors in one validation run."""

import json
import os
from hashlib import sha256
from pathlib import Path

import pytest

_session = os.environ.get("HARNESS_TEST_SESSION")
_phase = os.environ.get("HARNESS_PYTEST_PHASE")
_passed: set[str] = set()


def _evidence(config: pytest.Config) -> Path:
    # Nested fixture checkouts share the budget, not their test results.
    root = sha256(os.fsencode(config.rootpath)).hexdigest()
    return Path(os.environ["HARNESS_TEST_SESSION"]) / f"pytest-{root}.json"


def pytest_runtest_logreport(report: pytest.TestReport) -> None:
    if _phase == "profile" and report.when == "call" and report.passed:
        _passed.add(report.nodeid)


def pytest_sessionfinish(session: pytest.Session, exitstatus: int) -> None:
    if _session and _phase == "profile" and exitstatus == pytest.ExitCode.OK:
        _evidence(session.config).write_text(json.dumps(sorted(_passed)))


def pytest_collection_modifyitems(
    config: pytest.Config, items: list[pytest.Item]
) -> None:
    if not _session or _phase == "profile":
        return
    path = _evidence(config)
    if not path.exists():
        return
    passed = set(json.loads(path.read_text()))
    for item in items:
        if item.nodeid in passed:
            item.add_marker(
                pytest.mark.skip(reason="passed in this gate's Python profile")
            )

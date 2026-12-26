"""Offline input-validation tests for project-status."""

from __future__ import annotations

import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts" / "lifecycle" / "project_status"


def test_rejects_non_numeric_project_before_github(tmp_path: Path) -> None:
    fake_bin = tmp_path / "bin"
    fake_bin.mkdir()
    gh_log = tmp_path / "gh.log"
    fake_gh = fake_bin / "gh"
    fake_gh.write_text('#!/usr/bin/env bash\nprintf "called\\n" >>"${GH_LOG:?}"\n')
    fake_gh.chmod(0o755)

    env = os.environ.copy()
    env["PATH"] = f"{fake_bin}{os.pathsep}{env['PATH']}"
    env["GH_LOG"] = str(gh_log)
    result = subprocess.run(
        [
            sys.executable,
            str(SCRIPT),
            "sync",
            "--owner",
            "owner",
            "--repo",
            "repo",
            "--project",
            "../../outside",
            "--issue",
            "1",
        ],
        check=False,
        capture_output=True,
        text=True,
        env=env,
    )

    assert result.returncode == 1
    assert "project must be a positive number" in result.stderr
    assert not gh_log.exists()

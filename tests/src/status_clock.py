"""Run a status fixture with short subprocess deadlines and no retry delays."""

import os
import runpy
import subprocess
import sys
from typing import Any
from unittest.mock import patch

run = subprocess.run


def short_deadline(
    command: list[str], *, timeout: float, **kwargs: Any
) -> subprocess.CompletedProcess[str]:
    assert command[0] == "gh" and timeout > 0
    return run(command, timeout=0.05, **kwargs)


if __name__ == "__main__":
    sys.argv.pop(0)
    if os.getenv("GH_SLOW") == "1":
        with patch.object(subprocess, "run", short_deadline):
            runpy.run_path(sys.argv[0], run_name="__main__")
    else:
        with patch("time.sleep"):
            runpy.run_path(sys.argv[0], run_name="__main__")

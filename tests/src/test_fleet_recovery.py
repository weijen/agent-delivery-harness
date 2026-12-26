"""Exercise the real process launcher with disposable Git, worker and GitHub stand-ins."""

import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]


@pytest.fixture
def launcher(tmp_path: Path) -> Path:
    scripts = tmp_path / "scripts"
    shutil.copytree(ROOT / "scripts/fleet", scripts / "fleet")
    shutil.copy(ROOT / "scripts/fleet.sh", scripts)
    (scripts / "lib").mkdir()
    (scripts / "lib/github-identity-lib.sh").write_text(
        "harness_identity_activate() { return 0; }\n"
    )
    binary = tmp_path / "bin"
    binary.mkdir()
    for path, script in {
        scripts / "status.sh": "pass",
        binary / "gh": """
import json,sys
from pathlib import Path
args=sys.argv[1:]
if args[0]=='repo':print('example/demo')
elif args[0]=='api':
    url=args[1]
    if Path('outage').exists():sys.exit(1)
    if 'comments' in url:print('[]')
    elif 'sub_issues' in url:print(json.dumps([json.loads(Path('2').read_text())]))
    else:print(Path(url.split('/')[-1]).read_text())
elif args[0]=='pr':print('[]')
elif args[:2]==['issue','edit']:
    obj=json.loads(Path('2').read_text())
    obj['labels']=[{'name':'status:in-progress'}]
    Path('2').write_text(json.dumps(obj))
elif args[:2]!=['label','create']:sys.exit(2)
""",
        binary / "copilot": """
import datetime,json,os,resource,signal,sys,time
from pathlib import Path
if 'worker in' not in sys.argv[4]:sys.exit(0)
root=Path.cwd()
def record(kind):
    print(json.dumps(dict(type=kind,timestamp=datetime.datetime.now(datetime.timezone.utc).isoformat(),data={'sessionId':sys.argv[2]})),flush=True)
resuming=Path('starts').exists()
if resuming and Path('refuse').exists():sys.exit(2)
with open('starts','a') as f:print(sys.argv[2],time.monotonic(),file=f)
assert 'GH_TOKEN' not in os.environ
record('session.resume' if resuming else 'session.start')
while not (root/'end').exists():time.sleep(.02)
if (root/'cancel').exists():record('abort')
resource.setrlimit(resource.RLIMIT_CORE,(0,0))
os.kill(os.getpid(),signal.SIGABRT)
""",
        binary / "sleep": """
from pathlib import Path
import time
if Path('finish').exists():raise SystemExit(1)
time.sleep(.12)
""",
    }.items():
        path.write_text(f"#!{sys.executable}\n" + script)
        path.chmod(0o700)
    for n in (1, 2):
        labels = [] if n == 1 else [{"name": "ready"}]
        (tmp_path / str(n)).write_text(
            json.dumps(
                dict(
                    number=n,
                    state="open",
                    title="Test",
                    body="Ship",
                    labels=labels,
                    issue_dependencies_summary={"blocked_by": 0},
                )
            )
        )

    def git(*args: str) -> None:
        subprocess.run(
            [
                "git",
                "-c",
                "user.name=Fixture",
                "-c",
                "user.email=test@example.invalid",
                "-c",
                "commit.gpgsign=false",
                *args,
            ],
            cwd=tmp_path,
            check=True,
            capture_output=True,
        )

    git("init", "-q")
    git("commit", "--allow-empty", "-qm", "seed")
    git("worktree", "add", "-q", "-b", "feature/issue-02-test", ".worktrees/issue-02")
    return tmp_path


def wait_for(path: Path, count: int = 1) -> list[str]:
    deadline = time.monotonic() + 12
    while time.monotonic() < deadline:
        if path.exists() and len(data := path.read_text().splitlines()) >= count:
            return data
        time.sleep(0.05)
    raise AssertionError(f"missing {count} records in {path.name}")


@pytest.mark.parametrize(
    "scenario",
    [
        "crash",
        "cancel",
        "owner_change",
        "outage",
        "refuse",
        "dirty",
        "pause",
        "duplicate",
    ],
)
def test_opted_in_worker_recovery(launcher: Path, scenario: str) -> None:
    env = dict(
        PATH=f"{launcher}/bin:{os.environ['PATH']}",
        HOME=str(launcher),
        FLEET_RECOVER_ONCE="1",
        GH_TOKEN="synthetic",
    )
    worker = launcher / ".copilot-tracking/fleet/1/2"
    with subprocess.Popen(
        ["./scripts/fleet.sh", "run", "1"],
        cwd=launcher,
        env=env,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    ) as process:
        try:
            first = wait_for(launcher / "starts")[0]
            if scenario == "owner_change":
                path = launcher / "2"
                path.write_text(
                    json.dumps(dict(json.loads(path.read_text()), body="Pause"))
                )
            elif scenario == "dirty":
                (launcher / ".worktrees/issue-02/retained.txt").write_text(
                    "keep this edit"
                )
            elif scenario == "pause":
                (worker / "pause").touch()
            elif scenario == "duplicate":
                (worker / "recovery.claim").write_text("previously dispatched")
            elif scenario != "crash":
                (launcher / scenario).touch()
            stopped = time.monotonic()
            (launcher / "end").touch()
            if scenario == "crash":
                second = wait_for(launcher / "starts", 2)[1]
                assert first.split()[0] == second.split()[0]
                assert 0 <= float(second.split()[1]) - stopped <= 120
            evidence = wait_for(
                worker / "recovery.jsonl", 2 if scenario == "crash" else 1
            )
            assert json.loads(evidence[-1])["action"] == "escalate"
            if scenario == "dirty":
                assert (
                    launcher / ".worktrees/issue-02/retained.txt"
                ).read_text() == "keep this edit"
            if scenario == "crash":
                assert json.loads(evidence[0])["action"] == "resumed"
            assert len((launcher / "starts").read_text().splitlines()) == (
                2 if scenario == "crash" else 1
            )
        finally:
            (launcher / "end").touch()
            (launcher / "finish").touch()
            process.wait(timeout=10)

"""Exercise the real process launcher with disposable Git, worker and GitHub stand-ins."""

import hashlib
import json
import os
import re
import runpy
import shutil
import subprocess
import sys
import time
from contextlib import ExitStack
from datetime import UTC, datetime
from pathlib import Path
from uuid import uuid4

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
    elif 'sub_issues' in url:
        if Path('restart').exists():Path('reconciled').write_text('ready')
        print(json.dumps([json.loads(Path('2').read_text())]))
    else:print(Path(url.split('/')[-1]).read_text())
elif args[0]=='pr':
    print(Path('pull.json').read_text() if Path('pull.json').exists() else '[]')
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
if resuming:Path("resume-prompt").write_text(sys.argv[4])
with open('starts','a') as f:print(sys.argv[2],time.monotonic(),file=f)
assert 'GH_TOKEN' not in os.environ
def foreign_without_time():
    print(json.dumps(dict(type='session.start',data={'sessionId':'00000000-0000-4000-8000-000000000003'})),flush=True)
if resuming and (root/'bad-confirmation').exists():foreign_without_time()
record('session.resume' if resuming else 'session.start')
def message(text):
    print(json.dumps(dict(type='user.message',timestamp=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                          data={'content':text})),flush=True)
message(sys.argv[4])
while not (root/'end').exists():time.sleep(.02)
if (root/'finish').exists():sys.exit(0)
if (root/'new-pause').exists():message('Pause now. Do not resume.')
if (root/'cancel').exists():record('abort')
if (root/'untimed-abort').exists():
    print(json.dumps(dict(type='abort',data={'reason':'user'})),flush=True)
if (root/'ambiguous').exists():
    record('abort')
    record('user.message')
if (root/'partial').exists():
    print(json.dumps(dict(type='abort',timestamp=datetime.datetime.now(datetime.timezone.utc).isoformat(),data=None)),flush=True)
if (root/'untimed-foreign').exists():foreign_without_time()
if (root/'foreign').exists():
    print(json.dumps(dict(type='session.start',timestamp=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                          data={'sessionId':'00000000-0000-4000-8000-000000000003'})),flush=True)
if (root/'handoff').exists() or (root/'reviewer').exists():
    def reviewer(kind):
        print(json.dumps(dict(type='subagent.'+kind,timestamp=datetime.datetime.now(datetime.timezone.utc).isoformat(),
                              agentId='a',data={'agentName':'code-review-subagent','toolCallId':'one'})),flush=True)
    reviewer('started')
    if (root/'handoff').exists():reviewer('completed')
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


def signal_worker(worker: Path, kind: str, **data: object) -> None:
    row = dict(type=kind, timestamp=datetime.now(UTC).isoformat(), data=data)
    with (worker / "log.jsonl").open("a") as log:
        print(json.dumps(row), file=log)


def test_reviewer_exit_reaches_live_status(launcher: Path) -> None:
    config = launcher / "projects.json"
    config.write_text(
        json.dumps({"Trial": {"file": "issues", "fleet": ".copilot-tracking/fleet"}})
    )
    issue = dict(
        number=2,
        title="Trial",
        status="In review",
        url="https://example.org/issues/2",
        parent="",
        pull_request="",
        waits_for=[],
    )
    (launcher / "issues").write_text(
        json.dumps({"managed_by": "agent-delivery-harness", "items": [issue]})
    )
    page = launcher / "status.html"
    worker = launcher / ".copilot-tracking/fleet/1/2"
    env = dict(
        PATH=f"{launcher}/bin:{os.environ['PATH']}",
        HOME=str(launcher),
        FLEET_RECOVER_ONCE="1",
    )
    with (
        subprocess.Popen(
            ["./scripts/fleet.sh", "run", "1"],
            cwd=launcher,
            env=env,
            stdout=subprocess.DEVNULL,
        ) as process,
        subprocess.Popen(
            [
                sys.executable,
                ROOT / "scripts/lifecycle/status_report",
                config,
                "--watch",
            ],
            cwd=launcher,
            env=env,
        ) as report,
    ):
        try:
            wait_for(launcher / "starts")
            wait_for(page)
            assert "Review interrupted" not in page.read_text()
            reviewer = dict(agentName="code-review-subagent", toolCallId="review")
            signal_worker(worker, "subagent.started", **reviewer)
            changed = time.time()
            signal_worker(worker, "subagent.failed", **reviewer)
            while time.time() - changed < 60:
                html = page.read_text()
                if "Review interrupted" in html:
                    break
                assert report.poll() is None and process.poll() is None
                time.sleep(0.1)
            rendered = time.time()
            assert "Review interrupted" in html
            refresh = re.search(r'http-equiv="refresh" content="(\d+)"', html)
            assert refresh and rendered - changed + int(refresh[1]) <= 60
            alerts = (worker.parent / "events.log").read_text().splitlines()
            (alert,) = [line for line in alerts if "#2 Review interrupted" in line]
            detected = datetime.fromisoformat(alert.split()[0]).timestamp()
            assert changed <= detected <= rendered
            assert len((launcher / "starts").read_text().splitlines()) == 1
            assert not (worker / "recovery.claim").exists()
            print("reviewer-exit", changed, detected, rendered)
        finally:
            report.terminate()
            (launcher / "finish").touch()
            (launcher / "end").touch()
            process.wait(timeout=10)


def prepare_gates(launcher: Path, sha: str, scenario: str) -> None:
    scripts = launcher / "scripts"
    (launcher / "profiles").symlink_to(ROOT / "profiles", target_is_directory=True)
    shutil.copytree(ROOT / "scripts/validation", scripts / "validation")
    shutil.copytree(
        ROOT / "scripts/lib",
        scripts / "lib",
        dirs_exist_ok=True,
        ignore=shutil.ignore_patterns("github-identity-lib.sh"),
    )
    tracking = launcher / ".copilot-tracking"
    issue = tracking / "issues/issue-02"
    issue.mkdir(parents=True, exist_ok=True)
    feature = dict(
        id="one", title="Example", steps=[], passes=True, verification="Fixture"
    )
    (issue / "feature_list.json").write_text(json.dumps({"features": [feature]}))
    verdict = {
        "timestamp": "2026-01-01T00:00:01Z",
        "span": "agent",
        "harness.issue": 2,
        "harness.lifecycle_step": "review_verdict",
        "harness.outcome": "pass",
        "harness.feature_id": "one",
        "harness.reviewed_sha": sha,
    }
    prepared = {
        "timestamp": "2026-01-01T00:00:00Z",
        "gen_ai.tool.name": "create-pr.prepare",
        "harness.issue": 2,
        "harness.commit": sha,
        "harness.outcome": "pass",
    }
    with (issue / "trace.jsonl").open("w") as trace:
        print(json.dumps(prepared), file=trace)
        if scenario != "no-verdict-ci":
            print(json.dumps(verdict), file=trace)
    if scenario != "no-approval-ci":
        marker = tracking / "review-gate/issue-02/approved-head"
        marker.parent.mkdir(parents=True)
        marker.write_text(("b" * 40 if scenario == "old-approval-ci" else sha) + "\n")
    if scenario != "no-validation-ci":
        head = "b" * 40 if scenario == "old-validation-ci" else sha
        stamp = "2026-01-01T00:00:00Z"
        fields = f"v1|{head}|pre-pr|applicable|1|0|{stamp}"
        row = dict(
            schema_version=1,
            head=head,
            mode="pre-pr",
            scope="applicable",
            ran=1,
            failed=0,
            timestamp=stamp,
            checksum="sha256:" + hashlib.sha256(fields.encode()).hexdigest(),
        )
        (issue / "sensor-evidence.jsonl").write_text(json.dumps(row) + "\n")


@pytest.mark.parametrize(
    "scenario",
    [
        "crash",
        "cancel",
        "untimed-abort",
        "retained-cancel",
        "new-pause",
        "ambiguous",
        "partial",
        "foreign",
        "untimed-foreign",
        "bad-confirmation",
        "branch-drift",
        "prepared-drift",
        "owner_change",
        "outage",
        "refuse",
        "dirty",
        "pause",
        "duplicate",
        "stale-ci",
        "rejected",
        "pending-ci",
        "green-ci",
        "handoff-ci",
        "no-approval-ci",
        "old-approval-ci",
        "no-validation-ci",
        "old-validation-ci",
        "no-verdict-ci",
        "dependency",
        "missing-count",
        "cleared",
        "handoff",
        "restart",
        "reviewer",
        "live-peer",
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
    if scenario == "retained-cancel":
        worker.mkdir(parents=True)
        sid = str(uuid4())
        (worker / "id").write_text(sid)
        (worker / "log.jsonl").write_text(
            "".join(
                json.dumps(
                    dict(
                        type=kind,
                        timestamp="2026-01-01T00:00:00Z",
                        data={"sessionId": sid},
                    )
                )
                + "\n"
                for kind in ("session.start", "abort")
            )
        )
        (launcher / "starts").write_text(f"{sid} 0\n")
    peer = None

    def launch() -> subprocess.Popen[bytes]:
        return subprocess.Popen(
            ["./scripts/fleet.sh", "run", "1"],
            cwd=launcher,
            env=env,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )

    with ExitStack() as stack:
        process = stack.enter_context(launch())
        try:
            first = wait_for(launcher / "starts")[0]
            expect_resume = scenario in (
                "crash",
                "green-ci",
                "handoff-ci",
                "pending-ci",
                "handoff",
                "restart",
                "cleared",
            )
            if scenario == "live-peer":
                peer = subprocess.Popen(
                    [
                        sys.executable,
                        "-c",
                        "import time; time.sleep(60)",
                        "--session-id",
                        first.split()[0],
                    ]
                )
            elif scenario == "restart":
                review = dict(agentName="code-review-subagent", toolCallId="first")
                signal_worker(worker, "subagent.started", **review)
                process.terminate()
                process.wait(timeout=10)
                signal_worker(worker, "subagent.completed", **review)
                (launcher / "restart").touch()
                process = stack.enter_context(launch())
                wait_for(launcher / "reconciled")
                assert len((launcher / "starts").read_text().splitlines()) == 1
            elif scenario == "owner_change":
                path = launcher / "2"
                path.write_text(
                    json.dumps(dict(json.loads(path.read_text()), body="Pause"))
                )
            elif scenario in ("dependency", "missing-count", "cleared"):
                path = launcher / "2"
                item = json.loads(path.read_text())
                blockers = item["issue_dependencies_summary"]
                blockers["blocked_by"] = None if scenario == "missing-count" else 1
                path.write_text(json.dumps(item))
                if scenario == "cleared":
                    signal_worker(
                        worker,
                        "tool.execution_start",
                        toolCallId="wait",
                        arguments={"description": "Wait for dependency"},
                    )
                    blockers["blocked_by"] = 0
                    path.write_text(json.dumps(item))
            elif scenario.endswith("-ci"):
                sha = subprocess.check_output(
                    ["git", "rev-parse", "HEAD"], cwd=launcher, text=True
                ).strip()
                if scenario not in ("pending-ci", "stale-ci"):
                    prepare_gates(launcher, sha, scenario)
                if scenario == "handoff-ci":
                    (launcher / "handoff").touch()
                check = (
                    {"status": "IN_PROGRESS"}
                    if scenario in ("pending-ci", "green-ci")
                    else {"status": "COMPLETED", "conclusion": "SUCCESS"}
                )
                pull = launcher / "pull.json"
                pr = {
                    "state": "OPEN",
                    "isCrossRepository": False,
                    "isDraft": False,
                    "headRefOid": sha if scenario != "stale-ci" else "a" * 40,
                    "statusCheckRollup": [check],
                }
                pull.write_text(json.dumps([pr]))
                if scenario == "green-ci":
                    # CI finishes with no coordinator to issue another dispatch.
                    process.terminate()
                    process.wait(timeout=10)
                    check.update(status="COMPLETED", conclusion="SUCCESS")
                    pull.write_text(json.dumps([pr]))
            elif scenario == "rejected":
                tracking = launcher / ".copilot-tracking/issues/issue-02"
                tracking.mkdir(parents=True)
                (tracking / "green-freeze").touch()
            elif scenario == "dirty":
                (launcher / ".worktrees/issue-02/retained.txt").write_text(
                    "keep this edit"
                )
            elif scenario == "branch-drift":
                subprocess.run(
                    ["git", "switch", "-qc", "feature/issue-02-other"],
                    cwd=launcher / ".worktrees/issue-02",
                    check=True,
                )
            elif scenario == "prepared-drift":
                tracking = launcher / ".copilot-tracking/issues/issue-02"
                tracking.mkdir(parents=True)
                (tracking / "trace.jsonl").write_text(
                    json.dumps(
                        {
                            "timestamp": "2026-01-01T00:00:00Z",
                            "harness.issue": 2,
                            "harness.commit": "abcdef1",
                            "gen_ai.tool.name": "create-pr.prepare",
                            "harness.outcome": "pass",
                        }
                    )
                    + "\n"
                )
            elif scenario == "pause":
                (worker / "pause").touch()
            elif scenario == "duplicate":
                (worker / "recovery.claim").write_text("previously dispatched")
            elif scenario != "crash":
                (launcher / scenario).touch()
            triggered = datetime.now(UTC).isoformat()
            stopped = time.monotonic()
            (launcher / "end").touch()
            expect_dispatch = expect_resume or scenario == "bad-confirmation"
            if expect_dispatch:
                second = wait_for(launcher / "starts", 2)[1]
                assert first.split()[0] == second.split()[0]
                assert 0 <= float(second.split()[1]) - stopped <= 120
            evidence = wait_for(worker / "recovery.jsonl", 2 if expect_resume else 1)
            assert json.loads(evidence[-1])["action"] == "escalate"
            action = json.loads(evidence[0])
            print(
                scenario,
                triggered,
                action["timestamp"],
                action["action"],
                action.get("step"),
                action.get("delay_seconds"),
            )
            if scenario == "bad-confirmation":
                assert not any(
                    json.loads(row)["action"] == "resumed" for row in evidence
                )
            if scenario == "cancel":
                process.wait(timeout=10)
                with (worker / "log.jsonl").open("a") as output:
                    replay = subprocess.run(
                        [
                            sys.executable,
                            "scripts/fleet/recovery",
                            str(worker),
                            "example/demo",
                            "--session-id",
                            first.split()[0],
                            "-p",
                            "worker in",
                        ],
                        cwd=launcher,
                        env={k: v for k, v in env.items() if k != "GH_TOKEN"},
                        stdout=output,
                        timeout=10,
                        check=False,
                    )
                assert replay.returncode != 0
            if scenario == "dirty":
                assert (
                    launcher / ".worktrees/issue-02/retained.txt"
                ).read_text() == "keep this edit"
            if expect_resume:
                assert json.loads(evidence[0])["action"] == "resumed"
                assert 0 <= action["delay_seconds"] <= 120
                elapsed = datetime.fromisoformat(
                    action["timestamp"]
                ) - datetime.fromisoformat(triggered)
                assert 0 <= elapsed.total_seconds() - action["delay_seconds"] <= 60
                if scenario == "crash":
                    activity = runpy.run_path(str(launcher / "scripts/fleet/activity"))
                    now = time.time()
                    snapshot = activity["observe"](worker.parent, {}, {}, now)
                    assert "Worker resumed" in activity["describe"](snapshot["2"], now)
                    (worker / "id").write_text(str(uuid4()))
                    later = activity["observe"](worker.parent, {}, snapshot, now)
                    assert "Worker resumed" not in activity["describe"](later["2"], now)
                if scenario in ("handoff", "handoff-ci", "restart"):
                    assert json.loads(evidence[0])["step"] == "handback"
                    assert (
                        "Next step (handback)"
                        in (launcher / "resume-prompt").read_text()
                    )
                elif scenario.endswith("-ci"):
                    expected = "wait-ci" if scenario == "pending-ci" else "verify-merge"
                    assert json.loads(evidence[0])["step"] == expected
                    assert expected in (launcher / "resume-prompt").read_text()
            assert len((launcher / "starts").read_text().splitlines()) == (
                2 if expect_dispatch else 1
            )
        finally:
            if peer is not None:
                peer.terminate()
                peer.wait(timeout=5)
            (launcher / "end").touch()
            (launcher / "finish").touch()
            process.wait(timeout=10)

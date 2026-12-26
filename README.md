# Agent Delivery Harness

Your coding agent says the feature is done. All the tests pass.
Then you try it, and it doesn't do what you asked.

**Agent Delivery Harness gives GitHub Copilot a workflow for taking an issue
from a failing test to a reviewed, merged change.** You describe the result
you need. The agent has to show how it checked that result.

[Try one issue](#try-one-issue) · [See a real delivery](https://github.com/weijen/agent-delivery-harness/issues/708) · [Follow the workflow](docs/HARNESS.md#lifecycle)

As a forward deployed engineer, I ran into this on projects at several
companies. I started by asking agents to write the tests first. I still
had to check what those tests covered and send the work back when they
missed something. That's why I built independent review and a repair loop
into the harness.

## What counts as done?

Imagine a shopping app that searches several shops at once. You search for
a red kettle. One shop times out, and the app drops every result.

![Before: a timeout hides every result. After: the kettle appears with a warning about the unavailable shop.](https://github.com/user-attachments/assets/e26c0a4e-51ba-4faf-9daa-a106c58d53ca)

*Fictional shop search · 15 seconds · Silent loop*

Instead of asking the agent to “fix search”, put two things you can check
in the GitHub issue:

- If Shop A times out, **show the kettle from Shop B**.
- Tell me which shop didn't reply. I need to know the results are incomplete.

The agent works in a separate Git folder called a *worktree*. It writes a
test for the first requirement and runs it before changing the code. The test
fails: it expected one kettle and got no results. Now the agent can reproduce
the problem without waiting for a real shop to go offline.

**What counts as done?** · 30 seconds · Narrated with captions

https://github.com/user-attachments/assets/a8cd17a0-e422-4ffc-ab37-3fcf74b66012

<details>
<summary>Read the transcript</summary>

Your coding agent says search is finished. So you look for a red kettle.
Shop A doesn't respond. Shop B has a match, but the whole search stops.
Write down both things you need. Show the kettle. Tell me which shop didn't reply.
The agent writes a test for the first requirement. A script runs it against
the old search. One result expected. None returned. Now the agent can
reproduce the bug before changing any code.

</details>

## What if the fix is wrong?

The kettle appears. The test passes. But the page says **“All shops replied.”**

A separate reviewer compares the change with the original issue. The first
test never checked the message. The reviewer sends the change back. The agent
adds a failing check for the warning, fixes the message, runs both checks and
shows the result in the running app. The reviewer checks the repair.
If the same fix keeps failing, the agent must
[rethink its approach or ask for help](docs/HARNESS.md#review-and-recovery).

**When a fix goes back** · 45 seconds · Narrated with captions

https://github.com/user-attachments/assets/aa01454b-3d77-48b2-817c-7dc8228b3346

<details>
<summary>Read the transcript</summary>

Here's the agent's first fix. One shop times out, but this time you get the
kettle. The test passes. Look at the message above the result. It says both
shops replied. An independent reviewer checks the original issue. The page
still needs to say which shop didn't reply.

The agent adds a test for that warning. It fails. Now the agent has a
specific problem to fix. After the repair, both tests pass. In the app,
you can see the kettle and the warning. The reviewer checks the repair and
the recorded run. A trace can flag gaps, but it can't judge the wording.
Before opening a pull request, the harness checks for approval and test
results for this exact version.

</details>

### How do I know the agent followed the steps?

The agent uses judgement to decide **what would prove the feature works**.
Scripts handle repeatable tasks such as creating the worktree, running tests
and checking the exact commit before publication.

- The [workflow contract](docs/harness-contract.yml) defines the rules.
  [Contract tests](tests/scripts/lifecycle/test_harness_contract.sh) check
  that the scripts still implement them.
- A [local trace](docs/observability-and-trace-schema.md) records what happened.
  The reviewer checks the available trace and the test runner's results.
  A gap in the trace can raise a warning; it isn't proof of a pass.
- The harness refuses to open a pull request without current approval and
  the required test evidence. It waits for GitHub's checks to pass before
  merging, then confirms the merge.

## Which jobs can run together?

For a large request, the agent proposes smaller issues for you to approve.
For a [batch of existing issues](docs/parent-issues.md#deliver-a-batch), it
checks dependencies and which files each change will touch.

In the search example, one worker can handle timeouts while another builds
the warning against an agreed response format. The combined search check
needs both changes. [Fleet](docs/parent-issues.md#run-the-children-with-the-launcher)
starts separate Copilot CLI sessions for independent work. Ask Copilot to
“show me the status” to see [what's waiting and why](docs/getting-started.md#show-the-status).

**Which job has to wait?** · 30 seconds · Narrated with captions

https://github.com/user-attachments/assets/ea547e4e-db0b-47c5-a1a3-563960823946

<details>
<summary>Read the transcript</summary>

One job handles timeouts. Another shows the warning. A third tests them
together. Agree on the response format first. These changes touch different
files, so both can start. Fleet opens a separate Copilot session for each
job. Here's the status page with example data.

The timeout fix is done. Follow the arrows. The combined check still needs
the warning. Now both changes are ready. The last worker checks the result
in the app.

</details>

We use the harness to build itself. In [batch #708](https://github.com/weijen/agent-delivery-harness/issues/708),
all five original issues closed. Two changed the same launcher code, so one
worker handled both in [one pull request](https://github.com/weijen/agent-delivery-harness/pull/714).
A coordinator still had to step in, including to split a task.

## Try one issue

Start in a trusted test repository. **The default delivery workflow can push
and merge changes.** If you only want a plan, say so. Unattended Fleet workers
run without tool prompts and can use your local account's access. Read the
[permissions and isolation options](docs/parent-issues.md#run-the-children-with-the-launcher)
before starting a fleet.

### Prerequisites

Use macOS or Linux, GitHub Copilot, an authenticated GitHub CLI, Git with
commit signing, Bash, jq and ShellCheck. Check the
[tools for your languages](docs/getting-started.md#3-choose-a-language).
Python and Node.js profiles ship with the harness. Go, Java and Ruby have
starter profiles. Azure isn't required for ordinary development.

1. [Install the harness](docs/getting-started.md#1-decide-how-to-adopt-the-harness).
   From a harness checkout, preview the changes first:

   ```sh
   ./scripts/install-harness.sh /path/to/your-project
   ```

   This lists proposed changes without installing them. Follow the guide
   to apply them and [bind your GitHub account](docs/getting-started.md#bind-the-repositorys-github-identity).
2. In your project's main checkout, run `./scripts/init.sh`.
   Fix any reported setup errors before continuing.
3. [Create a small issue](docs/getting-started.md#6-start-your-first-issue)
   with an observable result. In VS Code, run `/session-ritual` with its
   number, or use the [Copilot CLI instructions](docs/github-copilot.md#running-the-task-prompts).

## Working on the harness

Read [AGENTS.md](AGENTS.md) and the [source setup guide](docs/getting-started.md#5-run-preflight).
Keep credentials, private configuration and customer material out of Git.

[Language profiles](profiles/README.md) · [CI checks](docs/HARNESS.md#ci-boundary) · [Evaluation tools](docs/eval-tooling.md) · [Releases](docs/RELEASING.md) · [MIT licence](LICENSE)

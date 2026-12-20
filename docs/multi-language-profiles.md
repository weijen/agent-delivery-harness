# Language Profiles: Current Use

## Current profile workflow

Check each language in your project separately. Adding a profile file
alone does not make `scripts/init.sh` select it.

| Language | How preflight selects it | What you need |
| --- | --- | --- |
| Python | The descriptor checks source and project configuration. Dormant tool metadata alone is not enough. | Shipped profile |
| Node.js | `package.json` | Shipped profile |
| Go, Java, Ruby | `go.mod`, `pom.xml` or `build.gradle[.kts]`, `Gemfile`, respectively | Generate the matching skeleton and review its checks. |

Preview a missing profile with [`scripts/scaffold-language.sh`](../scripts/scaffold-language.sh)
and the language ID. Follow the [scaffolding procedure](getting-started.md#4-scaffold-the-profile-only-if-it-is-missing):
`--write` creates missing files; `--update` can overwrite local edits.
The generator produces a descriptor and an instruction file, not an
application or version pins.

Run `./scripts/init.sh` and check which gates ran or skipped. If the
wrong language appears, check its detection rule before editing gate
commands. Use [profiles/README.md](../profiles/README.md) for the descriptor
interface, dependency sync and individual checks.

[`docs/harness-contract.yml`](harness-contract.yml) already defines the frozen
lifecycle. [`tests/scripts/lifecycle/test_harness_contract.sh`](../tests/scripts/lifecycle/test_harness_contract.sh)
guards it; `tests/scripts/lifecycle/test_init_gates.sh` covers marker detection and gate
execution. Changes to profiles must preserve those contracts.
When checking a review, look for the current approval at
`.copilot-tracking/review-gate/issue-NN/approved-head`; the historical unscoped
marker is a read-only fallback, not the place to write new approvals.

## Design history

The original implementation initiative is preserved as
[historical design](https://github.com/weijen/agent-delivery-harness/blob/main/docs/archive/multi-language-profiles.md), not current interface authority.

# Releasing

Choose the [commit type](../AGENTS.md#commit-message-convention-conventional-commits)
that describes the change. Do not edit the version by hand. On each push
to `main`, [the release workflow](../.github/workflows/release.yml) asks
[python-semantic-release](https://python-semantic-release.readthedocs.io/)
(PSR) to evaluate the [Conventional Commits](https://www.conventionalcommits.org/)
since the last tag.

If you expected a release but see no tag, check the plan first. A successful
workflow can mean that no release was due. If a tag exists but the Python
lock check fails, see [Lock integrity](#lock-integrity).

## How an automatic release happens

| Commit type | Bump |
|---|---|
| `fix:` | patch |
| `feat:` | minor |
| `feat!:` / `BREAKING CHANGE:` | minor on `0.x`; major after `1.0.0` |
| Non-breaking `chore:`, `docs:`, `test:`, `refactor:`, `ci:`, `build:`, `style:` | None |

1. **Plan.** The pinned PSR action runs in `no_operation_mode`. It writes
   no version files, commits or tags. If no commit calls for a release,
   the workflow skips upgrade checks and publication.
2. **Validate.** For a planned release, CI runs
   `./scripts/validation/validate.sh ./scripts/run-sensors.sh --gate release`.
   A failed historical upgrade, release or retirement check stops the job
   before it writes a release.
3. **Publish.** `semantic-release version` updates `[project].version`
   in `pyproject.toml`. `scripts/maintenance/sync-version.sh` mirrors it
   into `VERSION`. PSR updates `CHANGELOG.md`, commits, tags `vX.Y.Z`
   and creates the GitHub Release.

The release checks do not establish that a PR was tested against every
later base commit. They do not change branch protection or permissions.

## The 1.0.0 policy — a manual decision

**Only a maintainer can approve 1.0.0.** It promises stability for the
lifecycle scripts, sensor contract and profile interface. The skill-eval
milestone is the planned decision point, not an automatic release trigger.

The configuration in `pyproject.toml` sets `allow_zero_version=true` and
`major_on_zero=false`: breaking changes bump the minor while on `0.x`.
A `BREAKING CHANGE:` footer does not override that policy. When the maintainer
decides the surface is stable, cut `1.0.0`
manually. Run the checks first. Stop if they fail.

```sh
# From a checkout of main, with python-semantic-release available:
./scripts/run-sensors.sh --gate release
```

Only after a successful gate and explicit maintainer approval, run:

```sh
semantic-release version --major
```

This explicit major override requires the maintainer's approval. Out of scope
for automation: PyPI publishing and backfilling historical tags.

## Lock integrity

[`scripts/maintenance/sync-version.sh`](../scripts/maintenance/sync-version.sh) mirrors the bumped
project version into `VERSION`. When `uv.lock` exists and `uv` is available,
it also runs `uv lock`; both files are PSR release assets. If `uv` is absent
(notably inside the PSR Docker action), it warns that the lock was not refreshed.
The source-only command operates on the caller's working directory, as required
by PSR, and is not installed in either adopter profile. There is no flat wrapper.

The post-release safety net in
[`release.yml`](../.github/workflows/release.yml) runs only when a release was
made. It pulls the released branch, checks `uv lock --check`, and refreshes and
commits `uv.lock` only if necessary. That follow-up commit may therefore appear
after the release tag; it is not another version bump.

[`python-ci.yml`](../.github/workflows/python-ci.yml) enforces
`uv lock --check` without repairing the lock. Its pinned `uv` version matches
the release safety net. A stale lock blocks PR validation: fix the release
refresh or commit a lock refresh with that same tool version, rather than
relying on an unlocked environment sync to hide the inconsistency.

## Operational notes

**If GitHub rejects the release push**, check whether `main` permits the
workflow to push `chore(release): X.Y.Z` and its tag. The default
`GITHUB_TOKEN` does not override branch protection. Its pushes also do not
retrigger this workflow.

If protection requires a different release identity, stop and consult the
repository owner. Any exception must be explicitly authorized. An approved
GitHub App token or PAT would need the required permissions for both
`actions/checkout` and PSR. Check retrigger behavior before changing credentials.

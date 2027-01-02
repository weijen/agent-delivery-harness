# CHANGELOG

<!-- version list -->

## v0.81.2 (2027-01-02)

### Bug Fixes

- **#762**: Make the test-budget lock exclusive
  ([#763](https://github.com/weijen/agent-delivery-harness/pull/763),
  [`09003f7`](https://github.com/weijen/agent-delivery-harness/commit/09003f73bc2cd823f721bf7a0af2acf4bfebc0c9))

### Chores

- **release**: Sync uv.lock for 0.81.1
  ([`48db7fd`](https://github.com/weijen/agent-delivery-harness/commit/48db7fd685d76b05bc3bb488944e6fe822c1ace6))

### Documentation

- **#762**: Diagnose red CI before a rerun
  ([#763](https://github.com/weijen/agent-delivery-harness/pull/763),
  [`09003f7`](https://github.com/weijen/agent-delivery-harness/commit/09003f73bc2cd823f721bf7a0af2acf4bfebc0c9))


## v0.81.1 (2027-01-02)

### Bug Fixes

- **#760**: Refuse unfilled markers in handbacks
  ([#761](https://github.com/weijen/agent-delivery-harness/pull/761),
  [`b70adff`](https://github.com/weijen/agent-delivery-harness/commit/b70adff5823a1142b8cb0030e1ef504b6609e868))

### Chores

- **release**: Sync uv.lock for 0.81.0
  ([`97c317c`](https://github.com/weijen/agent-delivery-harness/commit/97c317ca615277a2a3dfc183421a33010e935972))


## v0.81.0 (2027-01-01)

### Chores

- **release**: Sync uv.lock for 0.80.0
  ([`93ed930`](https://github.com/weijen/agent-delivery-harness/commit/93ed930f259e1121257b51079efa9b84d6fbe790))

### Features

- **#755**: Show shared test budget remaining
  ([#759](https://github.com/weijen/agent-delivery-harness/pull/759),
  [`47cafd6`](https://github.com/weijen/agent-delivery-harness/commit/47cafd67a42da9f7c43eccd0d660eac551dc9ffd))

- **#755**: Soften issue sizing through ten items
  ([#759](https://github.com/weijen/agent-delivery-harness/pull/759),
  [`47cafd6`](https://github.com/weijen/agent-delivery-harness/commit/47cafd67a42da9f7c43eccd0d660eac551dc9ffd))

### Testing

- **#755**: Cover queued budget forecasts
  ([#759](https://github.com/weijen/agent-delivery-harness/pull/759),
  [`47cafd6`](https://github.com/weijen/agent-delivery-harness/commit/47cafd67a42da9f7c43eccd0d660eac551dc9ffd))


## v0.80.0 (2027-01-01)

### Bug Fixes

- **#746**: Serialize evaluation reservations
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#750**: Align offline pytest environments
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#750**: Bind pytest reuse to current inputs
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#750**: Reuse only current preflight results
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

### Chores

- **release**: Sync uv.lock for 0.79.1
  ([`7303bb0`](https://github.com/weijen/agent-delivery-harness/commit/7303bb04f457cc8972f0aae72f87eff5e1b892c7))

### Documentation

- **#748**: Assess overlap in every issue plan
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

### Features

- **#747**: Plan proportionate evaluation evidence
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#747**: Replay controlled offline comparisons
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#747**: Reserve one bounded evaluation charge
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#747**: Select evaluation evidence and reserve bounded charges
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

### Performance Improvements

- **#750**: Reuse verified preflight lookups
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

### Testing

- **#747**: Verify the report is an object
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#749**: Parallelize complete Fleet checks
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#749**: Scope Fleet sensor selection
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))

- **#749**: Speed up complete Fleet checks
  ([#758](https://github.com/weijen/agent-delivery-harness/pull/758),
  [`03a2a80`](https://github.com/weijen/agent-delivery-harness/commit/03a2a805a304aefda323b8a692b2bd5a08cea043))


## v0.79.1 (2027-01-01)

### Bug Fixes

- **#754**: Check feature completion before review
  ([#756](https://github.com/weijen/agent-delivery-harness/pull/756),
  [`e8445cf`](https://github.com/weijen/agent-delivery-harness/commit/e8445cfe0414316f4148b9c78bfe0a951911b4e5))

- **#754**: Remove false scaffold completion target
  ([#756](https://github.com/weijen/agent-delivery-harness/pull/756),
  [`e8445cf`](https://github.com/weijen/agent-delivery-harness/commit/e8445cfe0414316f4148b9c78bfe0a951911b4e5))

- **#754**: Validate feature completion before prepare
  ([#756](https://github.com/weijen/agent-delivery-harness/pull/756),
  [`e8445cf`](https://github.com/weijen/agent-delivery-harness/commit/e8445cfe0414316f4148b9c78bfe0a951911b4e5))

### Chores

- **release**: Sync uv.lock for 0.79.0
  ([`3f3e3d6`](https://github.com/weijen/agent-delivery-harness/commit/3f3e3d677dc8b247a1d2149300c402d957459172))

### Testing

- **#754**: Prove prepare refuses before fetch
  ([#756](https://github.com/weijen/agent-delivery-harness/pull/756),
  [`e8445cf`](https://github.com/weijen/agent-delivery-harness/commit/e8445cfe0414316f4148b9c78bfe0a951911b4e5))


## v0.79.0 (2026-12-31)

### Chores

- **release**: Sync uv.lock for 0.78.1
  ([`05d4b40`](https://github.com/weijen/agent-delivery-harness/commit/05d4b40da359d9a459a23f73b17ec86127b43fa4))

### Documentation

- **#743**: Scope dead-code audit checks
  ([#745](https://github.com/weijen/agent-delivery-harness/pull/745),
  [`0391e53`](https://github.com/weijen/agent-delivery-harness/commit/0391e53eba2fa36066139f0cb7182c5a4ce579f5))

- **#743**: Scope docs-sync check reruns
  ([#745](https://github.com/weijen/agent-delivery-harness/pull/745),
  [`0391e53`](https://github.com/weijen/agent-delivery-harness/commit/0391e53eba2fa36066139f0cb7182c5a4ce579f5))

### Features

- **#743**: Add standalone Goal issue field
  ([#745](https://github.com/weijen/agent-delivery-harness/pull/745),
  [`0391e53`](https://github.com/weijen/agent-delivery-harness/commit/0391e53eba2fa36066139f0cb7182c5a4ce579f5))


## v0.78.1 (2026-12-27)

### Bug Fixes

- **#737**: Show quick recoveries and test ten failures
  ([#742](https://github.com/weijen/agent-delivery-harness/pull/742),
  [`e8ba79a`](https://github.com/weijen/agent-delivery-harness/commit/e8ba79a407afb06adbfa66ece00a1cf0caf997ad))

- **#737**: Show recoveries between polls
  ([#742](https://github.com/weijen/agent-delivery-harness/pull/742),
  [`e8ba79a`](https://github.com/weijen/agent-delivery-harness/commit/e8ba79a407afb06adbfa66ece00a1cf0caf997ad))

### Chores

- **release**: Sync uv.lock for 0.78.0
  ([`65474a8`](https://github.com/weijen/agent-delivery-harness/commit/65474a899e05ad8aa0579892aeefef97a4ff0e5b))

### Testing

- **#737**: Exercise Fleet recovery handoffs
  ([#742](https://github.com/weijen/agent-delivery-harness/pull/742),
  [`e8ba79a`](https://github.com/weijen/agent-delivery-harness/commit/e8ba79a407afb06adbfa66ece00a1cf0caf997ad))


## v0.78.0 (2026-12-27)

### Bug Fixes

- **#735**: Bind retries to retained candidates
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Consume the original dispatch once
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Hold on incomplete worker history
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Hold on new worker instructions
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Hold when a peer owns the session
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Prioritise review handbacks
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Reject retained worker dispatches
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Reject unknown dependency counts
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Require consistent session IDs
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Require merge handoff evidence
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Resume cleared dependency waits
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Retain cancellation across messages
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Verify every session transition
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

### Chores

- **release**: Sync uv.lock for 0.77.0
  ([`35218b4`](https://github.com/weijen/agent-delivery-harness/commit/35218b4e29f926ec32dd068f84011a64849b032e))

### Features

- **#735**: Bound process crash recovery
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Recover interrupted Fleet handoffs safely
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))

- **#735**: Resume the eligible handoff only
  ([#740](https://github.com/weijen/agent-delivery-harness/pull/740),
  [`dd7c80d`](https://github.com/weijen/agent-delivery-harness/commit/dd7c80d7a85fc5280858c55632e3603e0b282b35))


## v0.77.0 (2026-12-26)

### Bug Fixes

- **#736**: Expose contradictory review clocks
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Join calls by timestamped attempt
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Retain aborted review incidents
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Stop review time at reviewer abort
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Surface unmatched review terminals
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

### Chores

- **release**: Sync uv.lock for 0.76.0
  ([`adaae4a`](https://github.com/weijen/agent-delivery-harness/commit/adaae4adae3489dfad9c02e1b39199d3a9a0e81b))

### Features

- **#736**: Correlate local delivery intervals
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Measure delivery time from local evidence
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Reconcile observed wall time
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))

- **#736**: Report observed delivery signals
  ([#739](https://github.com/weijen/agent-delivery-harness/pull/739),
  [`04a82ee`](https://github.com/weijen/agent-delivery-harness/commit/04a82ee7b001817d68e4453bb561bf0191ddbf3e))


## v0.76.0 (2026-12-26)

### Bug Fixes

- **#734**: Flag missing review identity
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Preserve review stage while waiting
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Reject stale review handbacks
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Report exits before review handback
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Retain incidents between polls
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Show local alerts without GitHub
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

### Chores

- **release**: Sync uv.lock for 0.75.0
  ([`db34817`](https://github.com/weijen/agent-delivery-harness/commit/db348176168ad348451b056635dab55516bd2eca))

### Documentation

- **#732**: Show how the harness checks a fix
  ([#733](https://github.com/weijen/agent-delivery-harness/pull/733),
  [`bd2fbca`](https://github.com/weijen/agent-delivery-harness/commit/bd2fbca84a5baeeaddb001d9dcddcd0367863666))

### Features

- **#734**: Observe Fleet review interruptions
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Show handoffs on the local work map
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

- **#734**: Surface interrupted Fleet handoffs
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))

### Testing

- **#734**: Type the session map in exit checks
  ([#738](https://github.com/weijen/agent-delivery-harness/pull/738),
  [`6e6bc78`](https://github.com/weijen/agent-delivery-harness/commit/6e6bc78a851fbfe4d921d7e959348c38e3e15de0))


## v0.75.0 (2026-12-26)

### Bug Fixes

- **#724**: Discover finished groups by default
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

- **#724**: Protect the report template
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

- **#724**: Separate phone arrow endpoints
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

### Chores

- **release**: Sync uv.lock for 0.74.0
  ([`86bbe6b`](https://github.com/weijen/agent-delivery-harness/commit/86bbe6bee5aa2dd0363b4cc424d2b0458c118db8))

### Features

- **#724**: Fold finished families into history
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

- **#724**: Frame parents and route part arrows
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

- **#724**: Read short names from issues
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

- **#724**: Show open groups with their finished parts
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))

- **#724**: Show ready parents and open tasks
  ([#731](https://github.com/weijen/agent-delivery-harness/pull/731),
  [`a5cdca5`](https://github.com/weijen/agent-delivery-harness/commit/a5cdca59d290ceaa00a3094e8db06c13952df1ac))


## v0.74.0 (2026-12-26)

### Bug Fixes

- **#726**: Add selected children before parents
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))

### Chores

- **release**: Sync uv.lock for 0.73.0
  ([`6812ef4`](https://github.com/weijen/agent-delivery-harness/commit/6812ef43765a3fbe400881f1395607bd41d7d8f6))

### Features

- **#726**: Isolate board adapters and verify live sync
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))

- **#726**: Split board readers and writers
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))

### Testing

- **#726**: Check loops on a snapshot copy
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))

- **#726**: Scope the live board boundary
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))

- **#726**: Share the private board journey
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))

- **#726**: Wait for the board read model
  ([#730](https://github.com/weijen/agent-delivery-harness/pull/730),
  [`550e9ed`](https://github.com/weijen/agent-delivery-harness/commit/550e9ed90efb1963e8988cc76c26bf46e2631d6e))


## v0.73.0 (2026-12-26)

### Chores

- **release**: Sync uv.lock for 0.72.0
  ([`0cd8a86`](https://github.com/weijen/agent-delivery-harness/commit/0cd8a860dae87eac1df5bb0f35fea446466f5aca))

### Documentation

- **#725**: Illustrate installed status reports
  ([#729](https://github.com/weijen/agent-delivery-harness/pull/729),
  [`4650a44`](https://github.com/weijen/agent-delivery-harness/commit/4650a443e3a2d6a9465a239c36ebb49d60b4a8ad))

- **#727**: Clarify batch waits and worker limit
  ([#728](https://github.com/weijen/agent-delivery-harness/pull/728),
  [`cf89936`](https://github.com/weijen/agent-delivery-harness/commit/cf89936e6ae647d3c23775c0f7ab7a9b3c89b6ba))

### Features

- **#725**: Configure reports from checkouts
  ([#729](https://github.com/weijen/agent-delivery-harness/pull/729),
  [`4650a44`](https://github.com/weijen/agent-delivery-harness/commit/4650a443e3a2d6a9465a239c36ebb49d60b4a8ad))

- **#725**: Link fleet and agent status requests
  ([#729](https://github.com/weijen/agent-delivery-harness/pull/729),
  [`4650a44`](https://github.com/weijen/agent-delivery-harness/commit/4650a443e3a2d6a9465a239c36ebb49d60b4a8ad))

- **#725**: Open a live local status page
  ([#729](https://github.com/weijen/agent-delivery-harness/pull/729),
  [`4650a44`](https://github.com/weijen/agent-delivery-harness/commit/4650a443e3a2d6a9465a239c36ebb49d60b4a8ad))

- **#725**: Open a live local status report
  ([#729](https://github.com/weijen/agent-delivery-harness/pull/729),
  [`4650a44`](https://github.com/weijen/agent-delivery-harness/commit/4650a443e3a2d6a9465a239c36ebb49d60b4a8ad))

- **#725**: Reopen the running report offline
  ([#729](https://github.com/weijen/agent-delivery-harness/pull/729),
  [`4650a44`](https://github.com/weijen/agent-delivery-harness/commit/4650a443e3a2d6a9465a239c36ebb49d60b4a8ad))


## v0.72.0 (2026-12-26)

### Chores

- **release**: Sync uv.lock for 0.71.1
  ([`4f4b758`](https://github.com/weijen/agent-delivery-harness/commit/4f4b7587953af191e82f7f75b3b08428db2d839e))

### Features

- **#706**: Discover children and dependencies
  ([#723](https://github.com/weijen/agent-delivery-harness/pull/723),
  [`7887f82`](https://github.com/weijen/agent-delivery-harness/commit/7887f82a2a576995a202fee09298505e011bdee8))

- **#706**: Isolate GitHub report accounts
  ([#723](https://github.com/weijen/agent-delivery-harness/pull/723),
  [`7887f82`](https://github.com/weijen/agent-delivery-harness/commit/7887f82a2a576995a202fee09298505e011bdee8))

- **#706**: Refresh local status from GitHub
  ([#723](https://github.com/weijen/agent-delivery-harness/pull/723),
  [`7887f82`](https://github.com/weijen/agent-delivery-harness/commit/7887f82a2a576995a202fee09298505e011bdee8))

- **#706**: Reuse unchanged REST responses
  ([#723](https://github.com/weijen/agent-delivery-harness/pull/723),
  [`7887f82`](https://github.com/weijen/agent-delivery-harness/commit/7887f82a2a576995a202fee09298505e011bdee8))

- **#706**: Schedule live report refreshes
  ([#723](https://github.com/weijen/agent-delivery-harness/pull/723),
  [`7887f82`](https://github.com/weijen/agent-delivery-harness/commit/7887f82a2a576995a202fee09298505e011bdee8))

- **#706**: Show snapshot age during outages
  ([#723](https://github.com/weijen/agent-delivery-harness/pull/723),
  [`7887f82`](https://github.com/weijen/agent-delivery-harness/commit/7887f82a2a576995a202fee09298505e011bdee8))


## v0.71.1 (2026-12-26)

### Bug Fixes

- **#720**: Reuse passed pytest cases per gate
  ([#722](https://github.com/weijen/agent-delivery-harness/pull/722),
  [`2c388c7`](https://github.com/weijen/agent-delivery-harness/commit/2c388c7c7054222ee39e2cf94a0c8b697ad24de0))

- **#720**: Run Python cases once per final gate
  ([#722](https://github.com/weijen/agent-delivery-harness/pull/722),
  [`2c388c7`](https://github.com/weijen/agent-delivery-harness/commit/2c388c7c7054222ee39e2cf94a0c8b697ad24de0))

### Chores

- **release**: Sync uv.lock for 0.71.0
  ([`541826b`](https://github.com/weijen/agent-delivery-harness/commit/541826bc4b20c1ea881692af24b265e5c82220b0))

### Testing

- **#720**: Accelerate status fixture waits
  ([#722](https://github.com/weijen/agent-delivery-harness/pull/722),
  [`2c388c7`](https://github.com/weijen/agent-delivery-harness/commit/2c388c7c7054222ee39e2cf94a0c8b697ad24de0))


## v0.71.0 (2026-12-26)

### Bug Fixes

- **#718**: Retain owner questions in loops
  ([#721](https://github.com/weijen/agent-delivery-harness/pull/721),
  [`8be43f9`](https://github.com/weijen/agent-delivery-harness/commit/8be43f9d0b6d3e79cb21fa11ef81de519b97bb57))

### Chores

- **release**: Sync uv.lock for 0.70.0
  ([`c8ec9c0`](https://github.com/weijen/agent-delivery-harness/commit/c8ec9c0ad3bd2864f45107a414fee55632cbd91a))

### Features

- **#718**: Derive status boxes from issues and workers
  ([#721](https://github.com/weijen/agent-delivery-harness/pull/721),
  [`8be43f9`](https://github.com/weijen/agent-delivery-harness/commit/8be43f9d0b6d3e79cb21fa11ef81de519b97bb57))

- **#718**: Fit fallback titles to two lines
  ([#721](https://github.com/weijen/agent-delivery-harness/pull/721),
  [`8be43f9`](https://github.com/weijen/agent-delivery-harness/commit/8be43f9d0b6d3e79cb21fa11ef81de519b97bb57))

- **#718**: Show running fleet workers
  ([#721](https://github.com/weijen/agent-delivery-harness/pull/721),
  [`8be43f9`](https://github.com/weijen/agent-delivery-harness/commit/8be43f9d0b6d3e79cb21fa11ef81de519b97bb57))

- **#718**: Show the blocked issue question
  ([#721](https://github.com/weijen/agent-delivery-harness/pull/721),
  [`8be43f9`](https://github.com/weijen/agent-delivery-harness/commit/8be43f9d0b6d3e79cb21fa11ef81de519b97bb57))


## v0.70.0 (2026-12-26)

### Bug Fixes

- **#711**: Place blockers before dependent cards
  ([#719](https://github.com/weijen/agent-delivery-harness/pull/719),
  [`e754e5f`](https://github.com/weijen/agent-delivery-harness/commit/e754e5ff42b2827a2a49a64fd0a1194eb496838e))

### Chores

- **release**: Sync uv.lock for 0.69.1
  ([`e0a9f4c`](https://github.com/weijen/agent-delivery-harness/commit/e0a9f4c586af105cd4a052579f7f8bfd8d11ae62))

### Features

- **#707**: Make a private video recap of a day
  ([#719](https://github.com/weijen/agent-delivery-harness/pull/719),
  [`e754e5f`](https://github.com/weijen/agent-delivery-harness/commit/e754e5ff42b2827a2a49a64fd0a1194eb496838e))

- **#710**: Replay GitHub history for owner recaps
  ([#719](https://github.com/weijen/agent-delivery-harness/pull/719),
  [`e754e5f`](https://github.com/weijen/agent-delivery-harness/commit/e754e5ff42b2827a2a49a64fd0a1194eb496838e))

- **#711**: Render historical status frames
  ([#719](https://github.com/weijen/agent-delivery-harness/pull/719),
  [`e754e5f`](https://github.com/weijen/agent-delivery-harness/commit/e754e5ff42b2827a2a49a64fd0a1194eb496838e))

- **#712**: Narrate private day recaps
  ([#719](https://github.com/weijen/agent-delivery-harness/pull/719),
  [`e754e5f`](https://github.com/weijen/agent-delivery-harness/commit/e754e5ff42b2827a2a49a64fd0a1194eb496838e))


## v0.69.1 (2026-12-26)

### Bug Fixes

- **#696**: Cut Projects inventory read costs
  ([#716](https://github.com/weijen/agent-delivery-harness/pull/716),
  [`8ccd491`](https://github.com/weijen/agent-delivery-harness/commit/8ccd4917a603c82046a43ffc87b8ef585720acd7))

### Chores

- **release**: Sync uv.lock for 0.69.0
  ([`2c674de`](https://github.com/weijen/agent-delivery-harness/commit/2c674dee32d20b73847d504968349371f9b002c6))


## v0.69.0 (2026-12-26)

### Bug Fixes

- **#709**: Keep gate budget across wait polls
  ([#714](https://github.com/weijen/agent-delivery-harness/pull/714),
  [`537d7a8`](https://github.com/weijen/agent-delivery-harness/commit/537d7a88cc245959ec9b43a9c819b3fb27fbb950))

- **#709**: Recover fleet login and report long waits
  ([#714](https://github.com/weijen/agent-delivery-harness/pull/714),
  [`537d7a8`](https://github.com/weijen/agent-delivery-harness/commit/537d7a88cc245959ec9b43a9c819b3fb27fbb950))

- **#709**: Renew launcher login on HTTP 401
  ([#714](https://github.com/weijen/agent-delivery-harness/pull/714),
  [`537d7a8`](https://github.com/weijen/agent-delivery-harness/commit/537d7a88cc245959ec9b43a9c819b3fb27fbb950))

- **#709**: Retain wait reasons across tool reads
  ([#714](https://github.com/weijen/agent-delivery-harness/pull/714),
  [`537d7a8`](https://github.com/weijen/agent-delivery-harness/commit/537d7a88cc245959ec9b43a9c819b3fb27fbb950))

### Chores

- **release**: Sync uv.lock for 0.68.0
  ([`68304ae`](https://github.com/weijen/agent-delivery-harness/commit/68304aeaf528e0fa43dc0fb1a426e1a83df7d6ed))

### Features

- **#709**: Report prolonged fleet waits
  ([#714](https://github.com/weijen/agent-delivery-harness/pull/714),
  [`537d7a8`](https://github.com/weijen/agent-delivery-harness/commit/537d7a88cc245959ec9b43a9c819b3fb27fbb950))


## v0.68.0 (2026-12-26)

### Bug Fixes

- **#683**: Check linked repository privacy
  ([#702](https://github.com/weijen/agent-delivery-harness/pull/702),
  [`dd16722`](https://github.com/weijen/agent-delivery-harness/commit/dd16722c6f6eb0f6070d8e49c21c7eaad691bcbc))

- **#683**: Verify the initial work item state
  ([#702](https://github.com/weijen/agent-delivery-harness/pull/702),
  [`dd16722`](https://github.com/weijen/agent-delivery-harness/commit/dd16722c6f6eb0f6070d8e49c21c7eaad691bcbc))

### Chores

- **release**: Sync uv.lock for 0.67.1
  ([`ff91ac2`](https://github.com/weijen/agent-delivery-harness/commit/ff91ac214fb0d5cb820c99a3dec735e8ef8cc3fe))

### Features

- **#683**: Add opt-in Azure Boards sync
  ([#702](https://github.com/weijen/agent-delivery-harness/pull/702),
  [`dd16722`](https://github.com/weijen/agent-delivery-harness/commit/dd16722c6f6eb0f6070d8e49c21c7eaad691bcbc))

- **#683**: Preview Azure Boards mappings
  ([#702](https://github.com/weijen/agent-delivery-harness/pull/702),
  [`dd16722`](https://github.com/weijen/agent-delivery-harness/commit/dd16722c6f6eb0f6070d8e49c21c7eaad691bcbc))

- **#683**: Reconcile Azure Boards work items
  ([#702](https://github.com/weijen/agent-delivery-harness/pull/702),
  [`dd16722`](https://github.com/weijen/agent-delivery-harness/commit/dd16722c6f6eb0f6070d8e49c21c7eaad691bcbc))


## v0.67.1 (2026-12-26)

### Bug Fixes

- **#701**: Keep closed links in local snapshots
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))

- **#701**: Keep decisions visible during waits
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))

- **#701**: Lay out work by dependency depth
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))

- **#701**: Make status diagrams readable
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))

- **#701**: Retain finished dependencies
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))

- **#701**: Show status counts and owner actions
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))

### Chores

- **release**: Sync uv.lock for 0.67.0
  ([`97f5433`](https://github.com/weijen/agent-delivery-harness/commit/97f543355c3430a615eede31d4acb2704a3058bc))

### Testing

- **#701**: Type geometry collections
  ([#704](https://github.com/weijen/agent-delivery-harness/pull/704),
  [`be30cde`](https://github.com/weijen/agent-delivery-harness/commit/be30cdeb4aa44499415415756cfdcf13dc0841fd))


## v0.67.0 (2026-12-26)

### Bug Fixes

- **#682**: Check linked PR privacy separately
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))

- **#682**: Recover Jira links after timeouts
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))

### Chores

- **release**: Sync uv.lock for 0.66.0
  ([`be309ef`](https://github.com/weijen/agent-delivery-harness/commit/be309efb72b1804c4448ce46de48d6a47107f633))

### Features

- **#682**: Add opt-in Jira Cloud status sync
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))

- **#682**: Mirror Jira parents and blockers
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))

- **#682**: Preview and sync Jira workflow states
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))

### Testing

- **#682**: Guard future Jira contract checks
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))

- **#682**: Type Jira card observations
  ([#703](https://github.com/weijen/agent-delivery-harness/pull/703),
  [`693df88`](https://github.com/weijen/agent-delivery-harness/commit/693df8810d5e0ede622be22234e815117213daa0))


## v0.66.0 (2026-12-26)

### Bug Fixes

- **#688**: Separate interleaved dependency links
  ([#700](https://github.com/weijen/agent-delivery-harness/pull/700),
  [`1f973c2`](https://github.com/weijen/agent-delivery-harness/commit/1f973c27451a3c8b6f20abd8e32b9543aa3f7b33))

### Chores

- **release**: Sync uv.lock for 0.65.0
  ([`8c3e489`](https://github.com/weijen/agent-delivery-harness/commit/8c3e48923f92b3ed97a2a8d6d6f20de5c04cf93e))

### Documentation

- **#688**: Guide diagram-first updates
  ([#700](https://github.com/weijen/agent-delivery-harness/pull/700),
  [`1f973c2`](https://github.com/weijen/agent-delivery-harness/commit/1f973c27451a3c8b6f20abd8e32b9543aa3f7b33))

### Features

- **#688**: Generate local dependency reports
  ([#700](https://github.com/weijen/agent-delivery-harness/pull/700),
  [`1f973c2`](https://github.com/weijen/agent-delivery-harness/commit/1f973c27451a3c8b6f20abd8e32b9543aa3f7b33))

- **#688**: Refresh the grouped owner report
  ([#700](https://github.com/weijen/agent-delivery-harness/pull/700),
  [`1f973c2`](https://github.com/weijen/agent-delivery-harness/commit/1f973c27451a3c8b6f20abd8e32b9543aa3f7b33))

- **#688**: Render local dependency diagrams
  ([#700](https://github.com/weijen/agent-delivery-harness/pull/700),
  [`1f973c2`](https://github.com/weijen/agent-delivery-harness/commit/1f973c27451a3c8b6f20abd8e32b9543aa3f7b33))


## v0.65.0 (2026-12-26)

### Bug Fixes

- **#614**: Use configured uv feeds locally
  ([#694](https://github.com/weijen/agent-delivery-harness/pull/694),
  [`6e0446c`](https://github.com/weijen/agent-delivery-harness/commit/6e0446cca818742fdbcd20d76e48aafb7830a8e1))

- **#681**: Compare live and replayed cards
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Read every relationship page
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Reject missing open issue status
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Resume partial board setup
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Scope the live board sensor
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Verify complete project listings
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Verify created item identities
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#697**: Size sensor parallelism by default
  ([#699](https://github.com/weijen/agent-delivery-harness/pull/699),
  [`5367c7b`](https://github.com/weijen/agent-delivery-harness/commit/5367c7b1702a2d5ab11c65ec24609516da3c7004))

### Chores

- **release**: Sync uv.lock for 0.64.1
  ([`b964dc3`](https://github.com/weijen/agent-delivery-harness/commit/b964dc3fdbddc7559a6e24da39300b8ecb5a9386))

### Documentation

- **#681**: Report measured board sync costs
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

### Features

- **#681**: Add shared board translators
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Share project sync across entrypoints
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Sync GitHub project status
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

- **#681**: Sync issue status and dependencies to GitHub Projects
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))

### Testing

- **#681**: Protect project reconciliation
  ([#698](https://github.com/weijen/agent-delivery-harness/pull/698),
  [`31af3d7`](https://github.com/weijen/agent-delivery-harness/commit/31af3d7fb40cd6ffed010d4c9e961459429f3fa4))


## v0.64.1 (2026-12-25)

### Bug Fixes

- **#652**: Register trials before interruption
  ([#693](https://github.com/weijen/agent-delivery-harness/pull/693),
  [`04d8ac0`](https://github.com/weijen/agent-delivery-harness/commit/04d8ac091e241e7d6f93c930bd7c9a1387066f65))

### Chores

- **release**: Sync uv.lock for 0.64.0
  ([`134193a`](https://github.com/weijen/agent-delivery-harness/commit/134193a589d26ded77855a3a69fb41d44077ec60))


## v0.64.0 (2026-12-25)

### Bug Fixes

- **#659**: Apply ownership at local gate
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#659**: Check Python lock before sync
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#659**: Enforce native SC2337 checks
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#659**: Finish timed-out group cleanup
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#659**: Require the pre-PR static checker
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Correct macOS ARM64 ShellCheck checksum
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Isolate workflow version outputs
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Repair local static gate
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Scope intentional SC2016 literals
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Source ShellCheck pin from installer
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Update parent gate fixture
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#668**: Eliminate scoped SC2337 findings
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#668**: Fix nondeterminism and SC2337 checks
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#668**: Keep lifecycle e2e mkfifo available
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#668**: Repair SC2337 guard review findings
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#668**: Stop orphaned experiment processes
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#669**: Reap parallel sensor processes
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

### Chores

- **release**: Sync uv.lock for 0.63.0
  ([`3d62ac9`](https://github.com/weijen/agent-delivery-harness/commit/3d62ac9dfc79ade04e9e7a2074cfc0c7d9757b2f))

### Code Style

- **#668**: Format process experiment
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

### Continuous Integration

- **#669**: Use 8 workers in smoke
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

### Features

- **#659**: Run harness checks in parallel
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#666**: Select adopter tests from lock
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Support pinned ShellCheck platforms
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#667**: Unify static shell checks
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#669**: Run sensor tests concurrently
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

### Testing

- **#659**: Restore workflow surface checks
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#668**: Cover interrupted process groups
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#669**: Synchronize interrupt child readiness
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#669**: Verify timer cleanup on interrupt
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#669**: Wait for fixture readiness
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))

- **#672**: Share completed retry setup
  ([#691](https://github.com/weijen/agent-delivery-harness/pull/691),
  [`ed9ac64`](https://github.com/weijen/agent-delivery-harness/commit/ed9ac64c0d940349c1eed7419ce013c83905e78c))


## v0.63.0 (2026-12-25)

### Chores

- **release**: Sync uv.lock for 0.62.0
  ([`a7a559b`](https://github.com/weijen/agent-delivery-harness/commit/a7a559b704443d19e0ba852b153f4a58e24310ca))

### Features

- **#686**: Review with a different model
  ([#690](https://github.com/weijen/agent-delivery-harness/pull/690),
  [`015a7c2`](https://github.com/weijen/agent-delivery-harness/commit/015a7c2637d24f6027773b0c18448df7037ec7df))


## v0.62.0 (2026-12-25)

### Chores

- **release**: Sync uv.lock for 0.61.0
  ([`9da0713`](https://github.com/weijen/agent-delivery-harness/commit/9da0713b24b7dba3fc290359316bf16bf7779c4f))

### Features

- **#685**: Default fleet sessions to Astra
  ([#689](https://github.com/weijen/agent-delivery-harness/pull/689),
  [`f030b04`](https://github.com/weijen/agent-delivery-harness/commit/f030b04371d77ea5eb446d8e5a55a9e5b0d48437))

- **#685**: Default to five fleet workers
  ([#689](https://github.com/weijen/agent-delivery-harness/pull/689),
  [`f030b04`](https://github.com/weijen/agent-delivery-harness/commit/f030b04371d77ea5eb446d8e5a55a9e5b0d48437))

- **#685**: Show workers waiting for a slot
  ([#689](https://github.com/weijen/agent-delivery-harness/pull/689),
  [`f030b04`](https://github.com/weijen/agent-delivery-harness/commit/f030b04371d77ea5eb446d8e5a55a9e5b0d48437))

- **#685**: Use 5 workers and gpt-6.3-astra by default
  ([#689](https://github.com/weijen/agent-delivery-harness/pull/689),
  [`f030b04`](https://github.com/weijen/agent-delivery-harness/commit/f030b04371d77ea5eb446d8e5a55a9e5b0d48437))

### Testing

- **#685**: Synchronize batch interruption
  ([#689](https://github.com/weijen/agent-delivery-harness/pull/689),
  [`f030b04`](https://github.com/weijen/agent-delivery-harness/commit/f030b04371d77ea5eb446d8e5a55a9e5b0d48437))


## v0.61.0 (2026-12-25)

### Bug Fixes

- **#665**: Reject container batch before recovery
  ([#680](https://github.com/weijen/agent-delivery-harness/pull/680),
  [`f9f7902`](https://github.com/weijen/agent-delivery-harness/commit/f9f79022e72a2aac20da60a00d18e9cecf01250b))

### Chores

- **release**: Sync uv.lock for 0.60.0
  ([`9d7f765`](https://github.com/weijen/agent-delivery-harness/commit/9d7f7653c018b807313bc9f14b123f9a0b3feaa4))

### Features

- **#665**: Deliver big issues inside a list
  ([#680](https://github.com/weijen/agent-delivery-harness/pull/680),
  [`f9f7902`](https://github.com/weijen/agent-delivery-harness/commit/f9f79022e72a2aac20da60a00d18e9cecf01250b))

- **#665**: Support large issues in batch
  ([#680](https://github.com/weijen/agent-delivery-harness/pull/680),
  [`f9f7902`](https://github.com/weijen/agent-delivery-harness/commit/f9f79022e72a2aac20da60a00d18e9cecf01250b))


## v0.60.0 (2026-12-25)

### Chores

- **release**: Sync uv.lock for 0.59.0
  ([`9f3a341`](https://github.com/weijen/agent-delivery-harness/commit/9f3a3416407b2b9121ce6d78bc7644450b9aeffd))

### Documentation

- **#662**: Clarify video narration rules
  ([#678](https://github.com/weijen/agent-delivery-harness/pull/678),
  [`e14921d`](https://github.com/weijen/agent-delivery-harness/commit/e14921d2c41faef8acca3570f0720110eee7db96))

### Features

- **#662**: Add opt-in owner video skill
  ([#678](https://github.com/weijen/agent-delivery-harness/pull/678),
  [`e14921d`](https://github.com/weijen/agent-delivery-harness/commit/e14921d2c41faef8acca3570f0720110eee7db96))

### Testing

- **#662**: Add offline owner-video sensor
  ([#678](https://github.com/weijen/agent-delivery-harness/pull/678),
  [`e14921d`](https://github.com/weijen/agent-delivery-harness/commit/e14921d2c41faef8acca3570f0720110eee7db96))

- **#662**: Make owner-video sensor hermetic
  ([#678](https://github.com/weijen/agent-delivery-harness/pull/678),
  [`e14921d`](https://github.com/weijen/agent-delivery-harness/commit/e14921d2c41faef8acca3570f0720110eee7db96))

- **#662**: Register owner-video sensor
  ([#678](https://github.com/weijen/agent-delivery-harness/pull/678),
  [`e14921d`](https://github.com/weijen/agent-delivery-harness/commit/e14921d2c41faef8acca3570f0720110eee7db96))

- **#662**: Verify copied media ([#678](https://github.com/weijen/agent-delivery-harness/pull/678),
  [`e14921d`](https://github.com/weijen/agent-delivery-harness/commit/e14921d2c41faef8acca3570f0720110eee7db96))


## v0.59.0 (2026-12-25)

### Bug Fixes

- **#664**: Explain blocked batch work
  ([#679](https://github.com/weijen/agent-delivery-harness/pull/679),
  [`ec0c8f8`](https://github.com/weijen/agent-delivery-harness/commit/ec0c8f8ce50f0cf16f9c0bd35ac5628c2e2b3918))

### Chores

- **release**: Sync uv.lock for 0.58.1
  ([`59f982b`](https://github.com/weijen/agent-delivery-harness/commit/59f982b49418f4a3a695bca3d81be4bc1125bd89))

### Documentation

- **#663**: Centralize identity activation
  ([#673](https://github.com/weijen/agent-delivery-harness/pull/673),
  [`fe5dc5f`](https://github.com/weijen/agent-delivery-harness/commit/fe5dc5fd8a947104eaa7e0bc0a3802223c7b6206))

- **#663**: Decide ordinary questions as the right expert
  ([#673](https://github.com/weijen/agent-delivery-harness/pull/673),
  [`fe5dc5f`](https://github.com/weijen/agent-delivery-harness/commit/fe5dc5fd8a947104eaa7e0bc0a3802223c7b6206))

- **#663**: Record expert decision policy
  ([#673](https://github.com/weijen/agent-delivery-harness/pull/673),
  [`fe5dc5f`](https://github.com/weijen/agent-delivery-harness/commit/fe5dc5fd8a947104eaa7e0bc0a3802223c7b6206))

### Features

- **#664**: Deliver a list of separate issues
  ([#679](https://github.com/weijen/agent-delivery-harness/pull/679),
  [`ec0c8f8`](https://github.com/weijen/agent-delivery-harness/commit/ec0c8f8ce50f0cf16f9c0bd35ac5628c2e2b3918))

- **#664**: Deliver batch workflow
  ([#679](https://github.com/weijen/agent-delivery-harness/pull/679),
  [`ec0c8f8`](https://github.com/weijen/agent-delivery-harness/commit/ec0c8f8ce50f0cf16f9c0bd35ac5628c2e2b3918))

### Testing

- **#664**: Assert blocker issue links
  ([#679](https://github.com/weijen/agent-delivery-harness/pull/679),
  [`ec0c8f8`](https://github.com/weijen/agent-delivery-harness/commit/ec0c8f8ce50f0cf16f9c0bd35ac5628c2e2b3918))


## v0.58.1 (2026-12-25)

### Bug Fixes

- **#657**: Require child base selection
  ([#661](https://github.com/weijen/agent-delivery-harness/pull/661),
  [`3f27d1f`](https://github.com/weijen/agent-delivery-harness/commit/3f27d1f47622530cdc990c8a9e7d40526b0634d5))

- **lifecycle**: Require explicit base for child issue
  ([#661](https://github.com/weijen/agent-delivery-harness/pull/661),
  [`3f27d1f`](https://github.com/weijen/agent-delivery-harness/commit/3f27d1f47622530cdc990c8a9e7d40526b0634d5))

### Chores

- **release**: Sync uv.lock for 0.58.0
  ([`8055d76`](https://github.com/weijen/agent-delivery-harness/commit/8055d76b080c6c14ebdb1315ee7fd11e67826dac))

### Testing

- **#657**: Exercise production parent query
  ([#661](https://github.com/weijen/agent-delivery-harness/pull/661),
  [`3f27d1f`](https://github.com/weijen/agent-delivery-harness/commit/3f27d1f47622530cdc990c8a9e7d40526b0634d5))


## v0.58.0 (2026-12-25)

### Bug Fixes

- **#656**: Let waiting sessions end
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))

- **#656**: Share the launcher state between checkouts
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))

### Chores

- **release**: Sync uv.lock for 0.57.0
  ([`14f7cdc`](https://github.com/weijen/agent-delivery-harness/commit/14f7cdc97b2d537b17bd3e0b26c75dd81622ff45))

### Documentation

- **#656**: Say that sessions use the personal Copilot setup
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))

### Features

- **#656**: Allow one launcher for each parent
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))

- **#656**: Run parallel workers without containers
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))

- **#656**: Run parallel workers without containers by default
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))

### Testing

- **#656**: Make the launcher test pass the CI linter
  ([#658](https://github.com/weijen/agent-delivery-harness/pull/658),
  [`6bfe5e3`](https://github.com/weijen/agent-delivery-harness/commit/6bfe5e330b135e19288c4520566a7e86e6a5dcf3))


## v0.57.0 (2026-12-24)

### Chores

- **release**: Sync uv.lock for 0.56.0
  ([`5559ada`](https://github.com/weijen/agent-delivery-harness/commit/5559adaea703d759f3c166a6ea9d09d7d3ac1086))

### Features

- **#654**: Add a portable Azure DevOps skill
  ([#655](https://github.com/weijen/agent-delivery-harness/pull/655),
  [`66cd26c`](https://github.com/weijen/agent-delivery-harness/commit/66cd26c008b4b67db74ffb78b886c1bbbda1bdc9))


## v0.56.0 (2026-12-24)

### Bug Fixes

- **#640**: Keep session logs out of Git
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#645**: Count every running worker for the limit
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#645**: Repair container setup, event order and check counting
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#649**: Remove a container only when its session has ended
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

### Chores

- **release**: Sync uv.lock for 0.55.0
  ([`596ebc4`](https://github.com/weijen/agent-delivery-harness/commit/596ebc4fea0d900da64f99b30609fd9719074880))

### Features

- **#640**: Deliver big work as parent and child issues
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#643**: Add a script that sets one issue status label
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#643**: Add parent and child issue guide
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#643**: Add parent and child issue instructions
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#644**: Skip unchanged harness tests on PRs
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#645**: Merge with a repository-only key
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#645**: Run child issues in containers
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

- **#649**: Remove finished containers and the unused image
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))

### Testing

- **#645**: Stop Git background work in copied test repositories
  ([#653](https://github.com/weijen/agent-delivery-harness/pull/653),
  [`d87aa64`](https://github.com/weijen/agent-delivery-harness/commit/d87aa647a61a2b16b3e955faf6a9ab1403ad5cbc))


## v0.55.0 (2026-12-24)

### Bug Fixes

- **#642**: Keep a child PR on its parent branch
  ([#646](https://github.com/weijen/agent-delivery-harness/pull/646),
  [`fd3793b`](https://github.com/weijen/agent-delivery-harness/commit/fd3793b0c83ad7495db5df75c45fe0f320010930))

### Chores

- **#636**: Use neutral wording for adopter runs in comments
  ([#637](https://github.com/weijen/agent-delivery-harness/pull/637),
  [`68f9af4`](https://github.com/weijen/agent-delivery-harness/commit/68f9af421495f238d732507e6fca1564a2767e16))

- **release**: Sync uv.lock for 0.54.0
  ([`72b4264`](https://github.com/weijen/agent-delivery-harness/commit/72b4264b4253269fc11dffa88d36ab7da076be43))

### Documentation

- **#642**: Explain how to start a child issue
  ([#646](https://github.com/weijen/agent-delivery-harness/pull/646),
  [`fd3793b`](https://github.com/weijen/agent-delivery-harness/commit/fd3793b0c83ad7495db5df75c45fe0f320010930))

### Features

- **#642**: Deliver a child issue into its parent branch
  ([#646](https://github.com/weijen/agent-delivery-harness/pull/646),
  [`fd3793b`](https://github.com/weijen/agent-delivery-harness/commit/fd3793b0c83ad7495db5df75c45fe0f320010930))


## v0.54.0 (2026-12-23)

### Bug Fixes

- **#634**: Cover every guide section a harness audit needs
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))

- **#634**: Include the guide's evidence rules
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))

- **#634**: Keep audit reports out of Git
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))

### Chores

- **release**: Sync uv.lock for 0.53.3
  ([`2549d9e`](https://github.com/weijen/agent-delivery-harness/commit/2549d9e4369ffc9af7c1f60a4412da1966be2d81))

### Documentation

- **#622**: Clarify Copilot timing metrics
  ([#631](https://github.com/weijen/agent-delivery-harness/pull/631),
  [`ae03bb7`](https://github.com/weijen/agent-delivery-harness/commit/ae03bb73b2b0ba8f832079713cc8afbd1e0740f2))

- **#622**: Clarify Python CI ownership
  ([#631](https://github.com/weijen/agent-delivery-harness/pull/631),
  [`ae03bb7`](https://github.com/weijen/agent-delivery-harness/commit/ae03bb73b2b0ba8f832079713cc8afbd1e0740f2))

- **#622**: Clarify sensor and timing guidance
  ([#631](https://github.com/weijen/agent-delivery-harness/pull/631),
  [`ae03bb7`](https://github.com/weijen/agent-delivery-harness/commit/ae03bb73b2b0ba8f832079713cc8afbd1e0740f2))

- **#622**: Clarify sensor selection bases
  ([#631](https://github.com/weijen/agent-delivery-harness/pull/631),
  [`ae03bb7`](https://github.com/weijen/agent-delivery-harness/commit/ae03bb73b2b0ba8f832079713cc8afbd1e0740f2))

- **#624**: Shorten dead-code skill trigger
  ([#633](https://github.com/weijen/agent-delivery-harness/pull/633),
  [`c951285`](https://github.com/weijen/agent-delivery-harness/commit/c9512853cbf58da23c5c658a6e59ec469263dd26))

- **#627**: Log deviations only when a step is missed
  ([#632](https://github.com/weijen/agent-delivery-harness/pull/632),
  [`e0c7b44`](https://github.com/weijen/agent-delivery-harness/commit/e0c7b4457f9b83ded19be95edbff723e3dbc06e3))

### Features

- **#634**: Add an owner-requested harness-doctor audit skill
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))

- **#634**: Add the owner-requested harness-doctor skill
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))

- **#634**: Make harness-doctor check every claim
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))

- **#634**: Vendor Anthropic's two audit guides
  ([#635](https://github.com/weijen/agent-delivery-harness/pull/635),
  [`854487a`](https://github.com/weijen/agent-delivery-harness/commit/854487a262c17bc04c2024aa37a9bb1a8f600258))


## v0.53.3 (2026-12-22)

### Bug Fixes

- **#626**: Isolate sensors from lifecycle variables
  ([#630](https://github.com/weijen/agent-delivery-harness/pull/630),
  [`c8fc3af`](https://github.com/weijen/agent-delivery-harness/commit/c8fc3af299bf3832dd0b10b4b27eec947a4166b8))

### Chores

- **release**: Sync uv.lock for 0.53.2
  ([`59add9d`](https://github.com/weijen/agent-delivery-harness/commit/59add9db7d4c16b2ddbb2bac524d30fe6ff9df93))


## v0.53.2 (2026-12-22)

### Bug Fixes

- **#625**: Count review rounds in the rejection cap
  ([#629](https://github.com/weijen/agent-delivery-harness/pull/629),
  [`97261a4`](https://github.com/weijen/agent-delivery-harness/commit/97261a424f6cf6f758986459dbdfeaa728f4cfa3))

- **#625**: Keep review rounds apart in multi-line text
  ([#629](https://github.com/weijen/agent-delivery-harness/pull/629),
  [`97261a4`](https://github.com/weijen/agent-delivery-harness/commit/97261a424f6cf6f758986459dbdfeaa728f4cfa3))

### Chores

- **release**: Sync uv.lock for 0.53.1
  ([`fb8baa0`](https://github.com/weijen/agent-delivery-harness/commit/fb8baa08b61109683ea0b2eb3bfef0f2fcce0425))


## v0.53.1 (2026-12-22)

### Bug Fixes

- **#623**: Align audit prompts with sweep reports
  ([#628](https://github.com/weijen/agent-delivery-harness/pull/628),
  [`37135df`](https://github.com/weijen/agent-delivery-harness/commit/37135df53ba0697bff7b015a2b1028f804d0fb93))

- **#623**: Deduplicate sweep findings
  ([#628](https://github.com/weijen/agent-delivery-harness/pull/628),
  [`37135df`](https://github.com/weijen/agent-delivery-harness/commit/37135df53ba0697bff7b015a2b1028f804d0fb93))

- **#623**: Exclude partial findings
  ([#628](https://github.com/weijen/agent-delivery-harness/pull/628),
  [`37135df`](https://github.com/weijen/agent-delivery-harness/commit/37135df53ba0697bff7b015a2b1028f804d0fb93))

- **#623**: Separate discovery and child failures
  ([#628](https://github.com/weijen/agent-delivery-harness/pull/628),
  [`37135df`](https://github.com/weijen/agent-delivery-harness/commit/37135df53ba0697bff7b015a2b1028f804d0fb93))

### Chores

- **release**: Sync uv.lock for 0.53.0
  ([`7fe3740`](https://github.com/weijen/agent-delivery-harness/commit/7fe3740c58b5fae4f8987f771b5d92e7880eac5d))

### Documentation

- **#617**: Explain individual blind grades
  ([#618](https://github.com/weijen/agent-delivery-harness/pull/618),
  [`924d685`](https://github.com/weijen/agent-delivery-harness/commit/924d6851c8c6d3ba83475cddf64759b311435648))

- **#617**: Improve writing guidance through blind evaluation
  ([#618](https://github.com/weijen/agent-delivery-harness/pull/618),
  [`924d685`](https://github.com/weijen/agent-delivery-harness/commit/924d6851c8c6d3ba83475cddf64759b311435648))

- **#617**: Publish verified reader paths
  ([#618](https://github.com/weijen/agent-delivery-harness/pull/618),
  [`924d685`](https://github.com/weijen/agent-delivery-harness/commit/924d6851c8c6d3ba83475cddf64759b311435648))

- **#617**: Separate replay data from live links
  ([#618](https://github.com/weijen/agent-delivery-harness/pull/618),
  [`924d685`](https://github.com/weijen/agent-delivery-harness/commit/924d6851c8c6d3ba83475cddf64759b311435648))

- **#617**: Test and refine writing guidance
  ([#618](https://github.com/weijen/agent-delivery-harness/pull/618),
  [`924d685`](https://github.com/weijen/agent-delivery-harness/commit/924d6851c8c6d3ba83475cddf64759b311435648))

- **#619**: Clarify maintainer decisions
  ([#620](https://github.com/weijen/agent-delivery-harness/pull/620),
  [`25f7715`](https://github.com/weijen/agent-delivery-harness/commit/25f7715bde19c3d1ae0e8183d4594e4de6a87189))

- **#619**: Clarify review and trace recovery
  ([#620](https://github.com/weijen/agent-delivery-harness/pull/620),
  [`25f7715`](https://github.com/weijen/agent-delivery-harness/commit/25f7715bde19c3d1ae0e8183d4594e4de6a87189))

- **#619**: Guide adopters to their first issue
  ([#620](https://github.com/weijen/agent-delivery-harness/pull/620),
  [`25f7715`](https://github.com/weijen/agent-delivery-harness/commit/25f7715bde19c3d1ae0e8183d4594e4de6a87189))

- **#619**: Locate active trace records
  ([#620](https://github.com/weijen/agent-delivery-harness/pull/620),
  [`25f7715`](https://github.com/weijen/agent-delivery-harness/commit/25f7715bde19c3d1ae0e8183d4594e4de6a87189))

- **#619**: Rewrite all 14 live reader guides
  ([#620](https://github.com/weijen/agent-delivery-harness/pull/620),
  [`25f7715`](https://github.com/weijen/agent-delivery-harness/commit/25f7715bde19c3d1ae0e8183d4594e4de6a87189))

- **#623**: Specify findings table contract
  ([#628](https://github.com/weijen/agent-delivery-harness/pull/628),
  [`37135df`](https://github.com/weijen/agent-delivery-harness/commit/37135df53ba0697bff7b015a2b1028f804d0fb93))


## v0.53.0 (2026-12-20)

### Chores

- **release**: Sync uv.lock for 0.52.3
  ([`f2f8355`](https://github.com/weijen/agent-delivery-harness/commit/f2f8355a3da3759a26159a8d99d7220bb7284dda))

### Features

- Add document writing skill ([#616](https://github.com/weijen/agent-delivery-harness/pull/616),
  [`41baa4d`](https://github.com/weijen/agent-delivery-harness/commit/41baa4d6c9a9f99695b3409eedb0fc9f67376449))

- **#615**: Add document writing skill
  ([#616](https://github.com/weijen/agent-delivery-harness/pull/616),
  [`41baa4d`](https://github.com/weijen/agent-delivery-harness/commit/41baa4d6c9a9f99695b3409eedb0fc9f67376449))

- **#615**: Preserve author perspective
  ([#616](https://github.com/weijen/agent-delivery-harness/pull/616),
  [`41baa4d`](https://github.com/weijen/agent-delivery-harness/commit/41baa4d6c9a9f99695b3409eedb0fc9f67376449))

- **#615**: Ship document writing skill
  ([#616](https://github.com/weijen/agent-delivery-harness/pull/616),
  [`41baa4d`](https://github.com/weijen/agent-delivery-harness/commit/41baa4d6c9a9f99695b3409eedb0fc9f67376449))


## v0.52.3 (2026-12-05)

### Bug Fixes

- **#610**: Resume verified closeout safely
  ([#613](https://github.com/weijen/agent-delivery-harness/pull/613),
  [`53eb9d1`](https://github.com/weijen/agent-delivery-harness/commit/53eb9d1758a3c88c1970544e915dc7911b90a45c))

### Chores

- **release**: Sync uv.lock for 0.52.2
  ([`2a3992c`](https://github.com/weijen/agent-delivery-harness/commit/2a3992c14d25ea2805db73cf024ca3953e0df96b))


## v0.52.2 (2026-12-05)

### Bug Fixes

- **#609**: Verify squash branch cleanup
  ([#612](https://github.com/weijen/agent-delivery-harness/pull/612),
  [`3e143b3`](https://github.com/weijen/agent-delivery-harness/commit/3e143b3574c252f08574285f9a67b0be84ceaa17))

### Chores

- **release**: Sync uv.lock for 0.52.1
  ([`8af4510`](https://github.com/weijen/agent-delivery-harness/commit/8af4510289033cad18901d5648b7c8c5d0cfaaf4))


## v0.52.1 (2026-12-05)

### Bug Fixes

- **#608**: Explain missing progress Status
  ([#611](https://github.com/weijen/agent-delivery-harness/pull/611),
  [`993c7a5`](https://github.com/weijen/agent-delivery-harness/commit/993c7a5152e49edcb9ae1d16224bf286c6906f7f))

### Chores

- **release**: Sync uv.lock for 0.52.0
  ([`3316769`](https://github.com/weijen/agent-delivery-harness/commit/33167693e0c70971e2db4d91f8a15dbb6eb04e21))

### Documentation

- **#596**: Align Bash validation stages
  ([#606](https://github.com/weijen/agent-delivery-harness/pull/606),
  [`afe00a1`](https://github.com/weijen/agent-delivery-harness/commit/afe00a145e7d4b0dd254d8cc1b1c557e0a4843ef))

- **#596**: Reconcile validation and PR guidance
  ([#606](https://github.com/weijen/agent-delivery-harness/pull/606),
  [`afe00a1`](https://github.com/weijen/agent-delivery-harness/commit/afe00a145e7d4b0dd254d8cc1b1c557e0a4843ef))

- **#596**: Thin the PR authoring adapter
  ([#606](https://github.com/weijen/agent-delivery-harness/pull/606),
  [`afe00a1`](https://github.com/weijen/agent-delivery-harness/commit/afe00a145e7d4b0dd254d8cc1b1c557e0a4843ef))

- **#597**: Condense normal issue delivery
  ([#607](https://github.com/weijen/agent-delivery-harness/pull/607),
  [`9ef545f`](https://github.com/weijen/agent-delivery-harness/commit/9ef545f9b20b18f0ea6486486b844973b34ad580))

- **#597**: Delegate exceptional protocols
  ([#607](https://github.com/weijen/agent-delivery-harness/pull/607),
  [`9ef545f`](https://github.com/weijen/agent-delivery-harness/commit/9ef545f9b20b18f0ea6486486b844973b34ad580))

- **#597**: Disclose detailed protocols at their point of use
  ([#607](https://github.com/weijen/agent-delivery-harness/pull/607),
  [`9ef545f`](https://github.com/weijen/agent-delivery-harness/commit/9ef545f9b20b18f0ea6486486b844973b34ad580))

- **#597**: Distinguish actionable failed rounds
  ([#607](https://github.com/weijen/agent-delivery-harness/pull/607),
  [`9ef545f`](https://github.com/weijen/agent-delivery-harness/commit/9ef545f9b20b18f0ea6486486b844973b34ad580))

- **#597**: Distinguish deviation handbacks
  ([#607](https://github.com/weijen/agent-delivery-harness/pull/607),
  [`9ef545f`](https://github.com/weijen/agent-delivery-harness/commit/9ef545f9b20b18f0ea6486486b844973b34ad580))

- **#597**: Separate optional reporting history
  ([#607](https://github.com/weijen/agent-delivery-harness/pull/607),
  [`9ef545f`](https://github.com/weijen/agent-delivery-harness/commit/9ef545f9b20b18f0ea6486486b844973b34ad580))

- **#604**: Bootstrap through a developer feed
  ([#605](https://github.com/weijen/agent-delivery-harness/pull/605),
  [`8f2ea58`](https://github.com/weijen/agent-delivery-harness/commit/8f2ea5898a2654d2da0f9a6dbbf5e7cc47602dba))


## v0.52.0 (2026-12-04)

### Bug Fixes

- **#591**: Check declarations at project root
  ([#603](https://github.com/weijen/agent-delivery-harness/pull/603),
  [`3837c8b`](https://github.com/weijen/agent-delivery-harness/commit/3837c8b57b68e76175adf80b1090872900d25d04))

- **#591**: Reject non-string surface IDs
  ([#603](https://github.com/weijen/agent-delivery-harness/pull/603),
  [`3837c8b`](https://github.com/weijen/agent-delivery-harness/commit/3837c8b57b68e76175adf80b1090872900d25d04))

- **#591**: Retain Gradle validation requirements
  ([#603](https://github.com/weijen/agent-delivery-harness/pull/603),
  [`3837c8b`](https://github.com/weijen/agent-delivery-harness/commit/3837c8b57b68e76175adf80b1090872900d25d04))

- **#591**: Verify declared jobs at merge
  ([#603](https://github.com/weijen/agent-delivery-harness/pull/603),
  [`3837c8b`](https://github.com/weijen/agent-delivery-harness/commit/3837c8b57b68e76175adf80b1090872900d25d04))

- **#591**: Verify declared project jobs at merge
  ([#603](https://github.com/weijen/agent-delivery-harness/pull/603),
  [`3837c8b`](https://github.com/weijen/agent-delivery-harness/commit/3837c8b57b68e76175adf80b1090872900d25d04))

### Features

- **#591**: Declare project validation jobs
  ([#603](https://github.com/weijen/agent-delivery-harness/pull/603),
  [`3837c8b`](https://github.com/weijen/agent-delivery-harness/commit/3837c8b57b68e76175adf80b1090872900d25d04))


## v0.51.7 (2026-12-04)

### Bug Fixes

- **#588**: Discover linked Terraform sources
  ([#600](https://github.com/weijen/agent-delivery-harness/pull/600),
  [`b2e49b9`](https://github.com/weijen/agent-delivery-harness/commit/b2e49b9dec728e7c86cf784e5fdec70acfad9c98))

- **#588**: Validate actual Terraform roots
  ([#600](https://github.com/weijen/agent-delivery-harness/pull/600),
  [`b2e49b9`](https://github.com/weijen/agent-delivery-harness/commit/b2e49b9dec728e7c86cf784e5fdec70acfad9c98))


## v0.51.6 (2026-12-04)

### Bug Fixes

- **#590**: Attribute carry to prior approval
  ([#594](https://github.com/weijen/agent-delivery-harness/pull/594),
  [`dd71c7d`](https://github.com/weijen/agent-delivery-harness/commit/dd71c7d68446e78aa38909cc190f04e7e6e96c1e))

- **#590**: Carry approval during explicit sync
  ([#594](https://github.com/weijen/agent-delivery-harness/pull/594),
  [`dd71c7d`](https://github.com/weijen/agent-delivery-harness/commit/dd71c7d68446e78aa38909cc190f04e7e6e96c1e))

- **#590**: Compare exact reviewed contributions
  ([#594](https://github.com/weijen/agent-delivery-harness/pull/594),
  [`dd71c7d`](https://github.com/weijen/agent-delivery-harness/commit/dd71c7d68446e78aa38909cc190f04e7e6e96c1e))

- **#590**: Keep unproved sync candidates stale
  ([#594](https://github.com/weijen/agent-delivery-harness/pull/594),
  [`dd71c7d`](https://github.com/weijen/agent-delivery-harness/commit/dd71c7d68446e78aa38909cc190f04e7e6e96c1e))

- **#590**: Refuse unproved cross-history verdicts
  ([#594](https://github.com/weijen/agent-delivery-harness/pull/594),
  [`dd71c7d`](https://github.com/weijen/agent-delivery-harness/commit/dd71c7d68446e78aa38909cc190f04e7e6e96c1e))

- **#590**: Retain approval for unchanged contributions
  ([#594](https://github.com/weijen/agent-delivery-harness/pull/594),
  [`dd71c7d`](https://github.com/weijen/agent-delivery-harness/commit/dd71c7d68446e78aa38909cc190f04e7e6e96c1e))

### Chores

- **release**: Sync uv.lock for 0.51.5
  ([`00e5929`](https://github.com/weijen/agent-delivery-harness/commit/00e5929473965ebb2a283d0260508a9ecdf4cf85))


## v0.51.5 (2026-12-04)

### Bug Fixes

- **#589**: Bind merge to verified Harness CI
  ([#593](https://github.com/weijen/agent-delivery-harness/pull/593),
  [`23e20aa`](https://github.com/weijen/agent-delivery-harness/commit/23e20aadd259adf299e590d0b4b9b1c951348899))

- **#589**: Reject blocking checks in final rollup
  ([#593](https://github.com/weijen/agent-delivery-harness/pull/593),
  [`23e20aa`](https://github.com/weijen/agent-delivery-harness/commit/23e20aadd259adf299e590d0b4b9b1c951348899))

- **#589**: Require successful candidate-bound Harness CI
  ([#593](https://github.com/weijen/agent-delivery-harness/pull/593),
  [`23e20aa`](https://github.com/weijen/agent-delivery-harness/commit/23e20aadd259adf299e590d0b4b9b1c951348899))

- **#589**: Verify PR check identity for Actions
  ([#593](https://github.com/weijen/agent-delivery-harness/pull/593),
  [`23e20aa`](https://github.com/weijen/agent-delivery-harness/commit/23e20aadd259adf299e590d0b4b9b1c951348899))

### Chores

- **release**: Sync uv.lock for 0.51.4
  ([`6944d75`](https://github.com/weijen/agent-delivery-harness/commit/6944d751777aba69b491b8fbccc9581978df1843))


## v0.51.4 (2026-12-04)

### Bug Fixes

- **#587**: Read complete issue requirements
  ([#592](https://github.com/weijen/agent-delivery-harness/pull/592),
  [`6a94e56`](https://github.com/weijen/agent-delivery-harness/commit/6a94e56a484ffe6307c88329ff2f129b58a57397))

### Chores

- **release**: Sync uv.lock for 0.51.3
  ([`9ee21bc`](https://github.com/weijen/agent-delivery-harness/commit/9ee21bc850d6b959a5da1651e23bcba49c87fb8b))


## v0.51.3 (2026-12-03)

### Bug Fixes

- **#585**: Use native Copilot directories
  ([#586](https://github.com/weijen/agent-delivery-harness/pull/586),
  [`565c0cb`](https://github.com/weijen/agent-delivery-harness/commit/565c0cb5cb5a310abbe9156d3517e76430198872))

### Chores

- **release**: Sync uv.lock for 0.51.2
  ([`884f930`](https://github.com/weijen/agent-delivery-harness/commit/884f930783008c5b99c97514c787df525cf174fe))


## v0.51.2 (2026-11-10)

### Bug Fixes

- **#583**: Enforce canonical repository GitHub identity
  ([#584](https://github.com/weijen/agent-delivery-harness/pull/584),
  [`254c5f6`](https://github.com/weijen/agent-delivery-harness/commit/254c5f6bea8541f2ad89a19894c99bd0af6d1c38))

- **#583**: Enforce repository-designated GitHub identity
  ([#584](https://github.com/weijen/agent-delivery-harness/pull/584),
  [`254c5f6`](https://github.com/weijen/agent-delivery-harness/commit/254c5f6bea8541f2ad89a19894c99bd0af6d1c38))

- **#583**: Separate CI tool service-token downloads
  ([#584](https://github.com/weijen/agent-delivery-harness/pull/584),
  [`254c5f6`](https://github.com/weijen/agent-delivery-harness/commit/254c5f6bea8541f2ad89a19894c99bd0af6d1c38))

- **#583**: Stop startup on designated-account access denial
  ([#584](https://github.com/weijen/agent-delivery-harness/pull/584),
  [`254c5f6`](https://github.com/weijen/agent-delivery-harness/commit/254c5f6bea8541f2ad89a19894c99bd0af6d1c38))

### Chores

- **release**: Sync uv.lock for 0.51.1
  ([`c1333b2`](https://github.com/weijen/agent-delivery-harness/commit/c1333b2138a0b2eaa5989bf6a00ebca21e99b528))

### Testing

- **#583**: Bind isolated merge lifecycle fixtures
  ([#584](https://github.com/weijen/agent-delivery-harness/pull/584),
  [`254c5f6`](https://github.com/weijen/agent-delivery-harness/commit/254c5f6bea8541f2ad89a19894c99bd0af6d1c38))

- **#583**: Verify lifecycle identity failure propagation
  ([#584](https://github.com/weijen/agent-delivery-harness/pull/584),
  [`254c5f6`](https://github.com/weijen/agent-delivery-harness/commit/254c5f6bea8541f2ad89a19894c99bd0af6d1c38))


## v0.51.1 (2026-11-10)

### Bug Fixes

- **#578**: Require complete review approval
  ([#582](https://github.com/weijen/agent-delivery-harness/pull/582),
  [`93b491e`](https://github.com/weijen/agent-delivery-harness/commit/93b491ebf5d6ac82a4624a34a2e19f639e7bf44d))

### Chores

- **release**: Sync uv.lock for 0.51.0
  ([`1b60ca8`](https://github.com/weijen/agent-delivery-harness/commit/1b60ca87c064544313f42fb395d899416733a09b))

### Documentation

- **#573**: Distinguish required review repairs
  ([#577](https://github.com/weijen/agent-delivery-harness/pull/577),
  [`58b413d`](https://github.com/weijen/agent-delivery-harness/commit/58b413dfb46f4df9519d2d1fcbbda4556a073136))

- **#573**: Protect each outgoing publication
  ([#577](https://github.com/weijen/agent-delivery-harness/pull/577),
  [`58b413d`](https://github.com/weijen/agent-delivery-harness/commit/58b413dfb46f4df9519d2d1fcbbda4556a073136))

- **#573**: Reconcile review and publication policy
  ([#577](https://github.com/weijen/agent-delivery-harness/pull/577),
  [`58b413d`](https://github.com/weijen/agent-delivery-harness/commit/58b413dfb46f4df9519d2d1fcbbda4556a073136))

- **#573**: Unify review modes and audit triggers
  ([#577](https://github.com/weijen/agent-delivery-harness/pull/577),
  [`58b413d`](https://github.com/weijen/agent-delivery-harness/commit/58b413dfb46f4df9519d2d1fcbbda4556a073136))

- **#574**: Clarify control-file ownership
  ([#579](https://github.com/weijen/agent-delivery-harness/pull/579),
  [`1684895`](https://github.com/weijen/agent-delivery-harness/commit/1684895b191567fd1eb3fee9d4bce0e62f0cd581))

- **#574**: Consolidate harness workflow guidance
  ([#579](https://github.com/weijen/agent-delivery-harness/pull/579),
  [`1684895`](https://github.com/weijen/agent-delivery-harness/commit/1684895b191567fd1eb3fee9d4bce0e62f0cd581))

- **#574**: Lead with the workflow journey
  ([#579](https://github.com/weijen/agent-delivery-harness/pull/579),
  [`1684895`](https://github.com/weijen/agent-delivery-harness/commit/1684895b191567fd1eb3fee9d4bce0e62f0cd581))

- **#574**: Record bounded workflow outcomes
  ([#579](https://github.com/weijen/agent-delivery-harness/pull/579),
  [`1684895`](https://github.com/weijen/agent-delivery-harness/commit/1684895b191567fd1eb3fee9d4bce0e62f0cd581))

- **#580**: Continue issue delivery to closeout
  ([#581](https://github.com/weijen/agent-delivery-harness/pull/581),
  [`d86fb34`](https://github.com/weijen/agent-delivery-harness/commit/d86fb34723d4eead8e13fef0a4dadf4bab036822))


## v0.51.0 (2026-11-10)

### Bug Fixes

- **#572**: Align frozen test budget contract
  ([#576](https://github.com/weijen/agent-delivery-harness/pull/576),
  [`c4ff7f2`](https://github.com/weijen/agent-delivery-harness/commit/c4ff7f2824aaffdfd55b3f8fc83ae7206e37a8a6))

### Chores

- **release**: Sync uv.lock for 0.50.1
  ([`9491b79`](https://github.com/weijen/agent-delivery-harness/commit/9491b79f4e82d0cde6dcc8032304857a8dcf0627))

### Documentation

- **#546**: Retire evaluation research and retain tooling contracts
  ([#556](https://github.com/weijen/agent-delivery-harness/pull/556),
  [`e279e62`](https://github.com/weijen/agent-delivery-harness/commit/e279e626e1c594ef4c16bcd11ba44cec8371c44d))

- **#565**: Refresh reviewer contract and reconcile harness guidance
  ([#567](https://github.com/weijen/agent-delivery-harness/pull/567),
  [`db354d1`](https://github.com/weijen/agent-delivery-harness/commit/db354d1dd22e5d552a2c7fe1aa02619bd15075de))

- **#566**: Confirm classification within planning
  ([#569](https://github.com/weijen/agent-delivery-harness/pull/569),
  [`9adcffb`](https://github.com/weijen/agent-delivery-harness/commit/9adcffb0c066ecfd10313317f6c59ff131a9aa20))

- **#566**: Consolidate tier guidance with host lifecycle
  ([#569](https://github.com/weijen/agent-delivery-harness/pull/569),
  [`9adcffb`](https://github.com/weijen/agent-delivery-harness/commit/9adcffb0c066ecfd10313317f6c59ff131a9aa20))

- **#566**: Distinguish impact from planning depth
  ([#569](https://github.com/weijen/agent-delivery-harness/pull/569),
  [`9adcffb`](https://github.com/weijen/agent-delivery-harness/commit/9adcffb0c066ecfd10313317f6c59ff131a9aa20))

- **#566**: Route tasks by their observable effects
  ([#569](https://github.com/weijen/agent-delivery-harness/pull/569),
  [`9adcffb`](https://github.com/weijen/agent-delivery-harness/commit/9adcffb0c066ecfd10313317f6c59ff131a9aa20))

- **#566**: Simplify workflow tier classification
  ([#569](https://github.com/weijen/agent-delivery-harness/pull/569),
  [`9adcffb`](https://github.com/weijen/agent-delivery-harness/commit/9adcffb0c066ecfd10313317f6c59ff131a9aa20))

- **#568**: Simplify prompts and harness context
  ([#570](https://github.com/weijen/agent-delivery-harness/pull/570),
  [`15b8254`](https://github.com/weijen/agent-delivery-harness/commit/15b82542b8075f17f9ef724cbb38a32209071230))

### Features

- **#572**: Carry unaffected review verdicts
  ([#576](https://github.com/weijen/agent-delivery-harness/pull/576),
  [`c4ff7f2`](https://github.com/weijen/agent-delivery-harness/commit/c4ff7f2824aaffdfd55b3f8fc83ae7206e37a8a6))

- **#572**: Reconcile scoped repair currency and budget
  ([#576](https://github.com/weijen/agent-delivery-harness/pull/576),
  [`c4ff7f2`](https://github.com/weijen/agent-delivery-harness/commit/c4ff7f2824aaffdfd55b3f8fc83ae7206e37a8a6))


## v0.50.1 (2026-11-08)

### Bug Fixes

- **#558**: Make pinned CI tool downloads resilient
  ([#564](https://github.com/weijen/agent-delivery-harness/pull/564),
  [`4872401`](https://github.com/weijen/agent-delivery-harness/commit/48724012fb6b61061bc1710ba2a8ed64aaa17673))

### Chores

- **release**: Sync uv.lock for 0.50.0
  ([`f60970f`](https://github.com/weijen/agent-delivery-harness/commit/f60970f51c19b1c73ce9449f800c9fdf04ac2c15))


## v0.50.0 (2026-11-08)

### Chores

- **release**: Sync uv.lock for 0.49.2
  ([`25e0595`](https://github.com/weijen/agent-delivery-harness/commit/25e0595421fb53abf09d1638320600157a067dd4))

### Features

- **#562**: Raise shared test budget to 900 seconds
  ([#563](https://github.com/weijen/agent-delivery-harness/pull/563),
  [`9e1e437`](https://github.com/weijen/agent-delivery-harness/commit/9e1e437002b5c255291d1ab31e30443f7779eac6))

### Testing

- **#560**: Consolidate harness test setup and behavioral proof
  ([#561](https://github.com/weijen/agent-delivery-harness/pull/561),
  [`ffb4aa0`](https://github.com/weijen/agent-delivery-harness/commit/ffb4aa07ad91d6bd3c0b64996a80e1d899507ad5))

- **scripts**: Batch managed deletion ledger validation
  ([#561](https://github.com/weijen/agent-delivery-harness/pull/561),
  [`ffb4aa0`](https://github.com/weijen/agent-delivery-harness/commit/ffb4aa07ad91d6bd3c0b64996a80e1d899507ad5))

- **scripts**: Consolidate repeated installed-layout proof
  ([#561](https://github.com/weijen/agent-delivery-harness/pull/561),
  [`ffb4aa0`](https://github.com/weijen/agent-delivery-harness/commit/ffb4aa07ad91d6bd3c0b64996a80e1d899507ad5))

- **scripts**: Narrow installed schema migration setup
  ([#561](https://github.com/weijen/agent-delivery-harness/pull/561),
  [`ffb4aa0`](https://github.com/weijen/agent-delivery-harness/commit/ffb4aa07ad91d6bd3c0b64996a80e1d899507ad5))

- **scripts**: Prune non-behavioral harness assertions
  ([#561](https://github.com/weijen/agent-delivery-harness/pull/561),
  [`ffb4aa0`](https://github.com/weijen/agent-delivery-harness/commit/ffb4aa07ad91d6bd3c0b64996a80e1d899507ad5))


## v0.49.2 (2026-11-08)

### Bug Fixes

- **#557**: Align failure provenance with current enforcement
  ([#559](https://github.com/weijen/agent-delivery-harness/pull/559),
  [`cf11398`](https://github.com/weijen/agent-delivery-harness/commit/cf113983351cea406993c34bc5529e8ac1501618))

- **#557**: Align trace schema descriptions with current behavior
  ([#559](https://github.com/weijen/agent-delivery-harness/pull/559),
  [`cf11398`](https://github.com/weijen/agent-delivery-harness/commit/cf113983351cea406993c34bc5529e8ac1501618))

- **#557**: Describe conductor-only trace handback writes
  ([#559](https://github.com/weijen/agent-delivery-harness/pull/559),
  [`cf11398`](https://github.com/weijen/agent-delivery-harness/commit/cf113983351cea406993c34bc5529e8ac1501618))

- **#557**: Label retired trace metadata and reporting paths
  ([#559](https://github.com/weijen/agent-delivery-harness/pull/559),
  [`cf11398`](https://github.com/weijen/agent-delivery-harness/commit/cf113983351cea406993c34bc5529e8ac1501618))

- **#557**: Retire the trace rewrite exception in schema guidance
  ([#559](https://github.com/weijen/agent-delivery-harness/pull/559),
  [`cf11398`](https://github.com/weijen/agent-delivery-harness/commit/cf113983351cea406993c34bc5529e8ac1501618))

### Chores

- **release**: Sync uv.lock for 0.49.1
  ([`8ec44ba`](https://github.com/weijen/agent-delivery-harness/commit/8ec44ba438a554053387420b1581de502404f518))

### Refactoring

- **scripts**: Simplify installer bookkeeping
  ([#548](https://github.com/weijen/agent-delivery-harness/pull/548),
  [`fc6230a`](https://github.com/weijen/agent-delivery-harness/commit/fc6230af06e3b7b07504f247d61561d7589c0469))

### Testing

- **#547**: Consolidate installed-layout verification
  ([#549](https://github.com/weijen/agent-delivery-harness/pull/549),
  [`187fe58`](https://github.com/weijen/agent-delivery-harness/commit/187fe585253a121f73e3ad72729f627d166b321b))

- **#550**: Remove prose-only harness assertions
  ([#555](https://github.com/weijen/agent-delivery-harness/pull/555),
  [`5974345`](https://github.com/weijen/agent-delivery-harness/commit/5974345ace6da1fa9690344fd7aaef486a9b0c03))

- **#550**: Remove prose-only sensor assertions
  ([#555](https://github.com/weijen/agent-delivery-harness/pull/555),
  [`5974345`](https://github.com/weijen/agent-delivery-harness/commit/5974345ace6da1fa9690344fd7aaef486a9b0c03))

- **#550**: Remove remaining log-recipe prose pins
  ([#555](https://github.com/weijen/agent-delivery-harness/pull/555),
  [`5974345`](https://github.com/weijen/agent-delivery-harness/commit/5974345ace6da1fa9690344fd7aaef486a9b0c03))

- **#550**: Retire the obsolete canonical sensor obligation
  ([#555](https://github.com/weijen/agent-delivery-harness/pull/555),
  [`5974345`](https://github.com/weijen/agent-delivery-harness/commit/5974345ace6da1fa9690344fd7aaef486a9b0c03))

- **#551**: Reduce repeated validation fixture work
  ([#552](https://github.com/weijen/agent-delivery-harness/pull/552),
  [`8b6312d`](https://github.com/weijen/agent-delivery-harness/commit/8b6312d42bd04f17e3688cbd60504905dae454bc))

- **#551**: Reuse isolated prepared publication fixtures
  ([#552](https://github.com/weijen/agent-delivery-harness/pull/552),
  [`8b6312d`](https://github.com/weijen/agent-delivery-harness/commit/8b6312d42bd04f17e3688cbd60504905dae454bc))

- **#551**: Validate unchanged full history once
  ([#552](https://github.com/weijen/agent-delivery-harness/pull/552),
  [`8b6312d`](https://github.com/weijen/agent-delivery-harness/commit/8b6312d42bd04f17e3688cbd60504905dae454bc))

- **#553**: Batch fixture copies and overlap isolated review groups
  ([#554](https://github.com/weijen/agent-delivery-harness/pull/554),
  [`e5921be`](https://github.com/weijen/agent-delivery-harness/commit/e5921be6165ea2730987366e1b3fdb2064f4ff5f))


## v0.49.1 (2026-11-01)

### Bug Fixes

- **planning**: Choose the minimum correct path before decomposition
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))

- **scripts**: Emit current planning guidance
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))

- **scripts**: Preserve authored text at scaffold EOF
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))

- **scripts**: Preserve historical scaffold cleanup
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))

### Chores

- **release**: Sync uv.lock for 0.49.0
  ([`7009f80`](https://github.com/weijen/agent-delivery-harness/commit/7009f8048b938a4b14f72fdc3c045a62a15844a8))

### Documentation

- **#541**: Describe the active evaluation Python surface
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **#541**: Prioritize the minimum real user path
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **docs**: Report the controlled planning comparison
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))

### Refactoring

- **#541**: Prioritize minimum paths and risk-proportionate delivery
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **#541**: Reassess repairs before adding durable rules
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **#541**: Review sufficient quality without numeric score pressure
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **#541**: Scale delivery ceremony to behavioral risk
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **instructions**: Plan from outcomes first
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))

### Testing

- **#541**: Compare frozen old and new guidance on real agent runs
  ([#542](https://github.com/weijen/agent-delivery-harness/pull/542),
  [`768404b`](https://github.com/weijen/agent-delivery-harness/commit/768404b7ead82dbdf3f4488ad8aa388d62bc5cb2))

- **scripts**: Compare planning with fixed tasks
  ([#544](https://github.com/weijen/agent-delivery-harness/pull/544),
  [`cc66a34`](https://github.com/weijen/agent-delivery-harness/commit/cc66a349adb7c0531ddfb3f5bfd44437950079d1))


## v0.49.0 (2026-10-21)

### Bug Fixes

- **#539**: Require proportionate verification
  ([#540](https://github.com/weijen/agent-delivery-harness/pull/540),
  [`4bab2d1`](https://github.com/weijen/agent-delivery-harness/commit/4bab2d142a690dd2745355b5688dd19614c1bc8d))

### Chores

- **release**: Sync uv.lock for 0.48.2
  ([`542703b`](https://github.com/weijen/agent-delivery-harness/commit/542703bec762aa75a8ca0fda13af63c57afbdbcd))

### Documentation

- **#516**: Retire residual active Claude support claims
  ([#524](https://github.com/weijen/agent-delivery-harness/pull/524),
  [`e6b837d`](https://github.com/weijen/agent-delivery-harness/commit/e6b837db356c44515e0dc24e8094e896e22308cf))

### Features

- **#539**: Bound shared test runtime and require proportionate verification
  ([#540](https://github.com/weijen/agent-delivery-harness/pull/540),
  [`4bab2d1`](https://github.com/weijen/agent-delivery-harness/commit/4bab2d142a690dd2745355b5688dd19614c1bc8d))

- **#539**: Enforce a shared hard test execution budget
  ([#540](https://github.com/weijen/agent-delivery-harness/pull/540),
  [`4bab2d1`](https://github.com/weijen/agent-delivery-harness/commit/4bab2d142a690dd2745355b5688dd19614c1bc8d))

- **#539**: Share validation budget across local and CI test phases
  ([#540](https://github.com/weijen/agent-delivery-harness/pull/540),
  [`4bab2d1`](https://github.com/weijen/agent-delivery-harness/commit/4bab2d142a690dd2745355b5688dd19614c1bc8d))

### Refactoring

- **#514**: Record retired flat sensor deletions
  ([#522](https://github.com/weijen/agent-delivery-harness/pull/522),
  [`5068feb`](https://github.com/weijen/agent-delivery-harness/commit/5068febf228f58d6ba290f626acf64ab2e86e0c2))

- **#514**: Relocate trace consistency boundary
  ([#522](https://github.com/weijen/agent-delivery-harness/pull/522),
  [`5068feb`](https://github.com/weijen/agent-delivery-harness/commit/5068febf228f58d6ba290f626acf64ab2e86e0c2))

- **#514**: Relocate trace consistency validation
  ([#522](https://github.com/weijen/agent-delivery-harness/pull/522),
  [`5068feb`](https://github.com/weijen/agent-delivery-harness/commit/5068febf228f58d6ba290f626acf64ab2e86e0c2))

- **#515**: Relocate semantic writer and Action Log renderer
  ([#523](https://github.com/weijen/agent-delivery-harness/pull/523),
  [`4b88b37`](https://github.com/weijen/agent-delivery-harness/commit/4b88b37246643e2b0eb35bdb5d884cf7e6806abd))

- **#515**: Relocate trace recording and Action Log rendering
  ([#523](https://github.com/weijen/agent-delivery-harness/pull/523),
  [`4b88b37`](https://github.com/weijen/agent-delivery-harness/commit/4b88b37246643e2b0eb35bdb5d884cf7e6806abd))

- **#517**: Delete retired Claude adapter source and sensors
  ([#525](https://github.com/weijen/agent-delivery-harness/pull/525),
  [`46fe640`](https://github.com/weijen/agent-delivery-harness/commit/46fe640033fcafc0e180c47d8511947c496f6cef))

- **#518**: Relocate source-only audit sweep to maintenance
  ([#526](https://github.com/weijen/agent-delivery-harness/pull/526),
  [`2c7e5d3`](https://github.com/weijen/agent-delivery-harness/commit/2c7e5d3f0aff69bd64e9868f0fc9b9381132a256))

- **#519**: Relocate source-only tombstone history checker
  ([#527](https://github.com/weijen/agent-delivery-harness/pull/527),
  [`f72e968`](https://github.com/weijen/agent-delivery-harness/commit/f72e968f50229e60a3d99591d0a5d0c0616743f9))

- **#520**: Relocate source-only release synchronization
  ([#528](https://github.com/weijen/agent-delivery-harness/pull/528),
  [`b399114`](https://github.com/weijen/agent-delivery-harness/commit/b399114202f4a9cc2cb455d5234dbea771814638))

### Testing

- **#489**: Rehearse legacy bundle ownership states
  ([#521](https://github.com/weijen/agent-delivery-harness/pull/521),
  [`9c12066`](https://github.com/weijen/agent-delivery-harness/commit/9c120662a618fa5a69dcef35f30ecab6cbd5c699))

- **#489**: Reject omitted sensor migration identities
  ([#521](https://github.com/weijen/agent-delivery-harness/pull/521),
  [`9c12066`](https://github.com/weijen/agent-delivery-harness/commit/9c120662a618fa5a69dcef35f30ecab6cbd5c699))

- **#489**: Verify exact lifecycle install identities
  ([#521](https://github.com/weijen/agent-delivery-harness/pull/521),
  [`9c12066`](https://github.com/weijen/agent-delivery-harness/commit/9c120662a618fa5a69dcef35f30ecab6cbd5c699))

- **#489**: Verify lifecycle and install upgrade acceptance
  ([#521](https://github.com/weijen/agent-delivery-harness/pull/521),
  [`9c12066`](https://github.com/weijen/agent-delivery-harness/commit/9c120662a618fa5a69dcef35f30ecab6cbd5c699))

- **#494**: Reject same-line compatibility wrapper behavior
  ([#529](https://github.com/weijen/agent-delivery-harness/pull/529),
  [`233e0c8`](https://github.com/weijen/agent-delivery-harness/commit/233e0c8d24f81d24938965a9bb8419597d0d18ae))

- **#494**: Verify canonical layout root closure
  ([#529](https://github.com/weijen/agent-delivery-harness/pull/529),
  [`233e0c8`](https://github.com/weijen/agent-delivery-harness/commit/233e0c8d24f81d24938965a9bb8419597d0d18ae))

- **#494**: Verify categorized layout aggregate acceptance
  ([#529](https://github.com/weijen/agent-delivery-harness/pull/529),
  [`233e0c8`](https://github.com/weijen/agent-delivery-harness/commit/233e0c8d24f81d24938965a9bb8419597d0d18ae))

- **#494**: Verify fresh and historical layout topologies
  ([#529](https://github.com/weijen/agent-delivery-harness/pull/529),
  [`233e0c8`](https://github.com/weijen/agent-delivery-harness/commit/233e0c8d24f81d24938965a9bb8419597d0d18ae))

- **#494**: Verify pre-layout sensor identity parity
  ([#529](https://github.com/weijen/agent-delivery-harness/pull/529),
  [`233e0c8`](https://github.com/weijen/agent-delivery-harness/commit/233e0c8d24f81d24938965a9bb8419597d0d18ae))

- **#514**: Exercise upgraded installed trace checker
  ([#522](https://github.com/weijen/agent-delivery-harness/pull/522),
  [`5068feb`](https://github.com/weijen/agent-delivery-harness/commit/5068febf228f58d6ba290f626acf64ab2e86e0c2))

- **#515**: Exercise upgraded installed writer and renderer
  ([#523](https://github.com/weijen/agent-delivery-harness/pull/523),
  [`4b88b37`](https://github.com/weijen/agent-delivery-harness/commit/4b88b37246643e2b0eb35bdb5d884cf7e6806abd))

- **#533**: Reuse pristine identity installation
  ([#536](https://github.com/weijen/agent-delivery-harness/pull/536),
  [`9810c74`](https://github.com/weijen/agent-delivery-harness/commit/9810c74117e8c1363af91ea3dfd89ae6d5ac51ad))

- **#534**: Shrink configuration protection fixture
  ([#537](https://github.com/weijen/agent-delivery-harness/pull/537),
  [`063df29`](https://github.com/weijen/agent-delivery-harness/commit/063df29f317a797c1ede79d8fc26403f4457dc53))

- **#535**: Shrink installer conflict fixtures
  ([#538](https://github.com/weijen/agent-delivery-harness/pull/538),
  [`3496be8`](https://github.com/weijen/agent-delivery-harness/commit/3496be84a99b7c4cd77dcaa03f13590a4f94d795))

- **#539**: Avoid repeated full setup in focused fixtures
  ([#540](https://github.com/weijen/agent-delivery-harness/pull/540),
  [`4bab2d1`](https://github.com/weijen/agent-delivery-harness/commit/4bab2d142a690dd2745355b5688dd19614c1bc8d))


## v0.48.2 (2026-09-21)

### Bug Fixes

- **#488**: Discover legacy Claude assets from installed sources
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))

- **#488**: Migrate installer and retire Claude selection
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))

- **#488**: Require ownership before retiring Claude bundle
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))

### Chores

- **release**: Sync uv.lock for 0.48.1
  ([`4c83345`](https://github.com/weijen/agent-delivery-harness/commit/4c8334528a2892ae0c341446df4a37edf10bd2b9))

### Refactoring

- **#488**: Relocate installed language scaffolding
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))

- **#488**: Relocate self-hosting installer and matching sensors
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))

- **#488**: Retire Claude install selection and manifest
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))

### Testing

- **#488**: Make registry ordering locale independent
  ([#513](https://github.com/weijen/agent-delivery-harness/pull/513),
  [`edc11ea`](https://github.com/weijen/agent-delivery-harness/commit/edc11ea3f4d260de7b99aa52735153a6eb57303b))


## v0.48.1 (2026-09-21)

### Bug Fixes

- **#487**: Exclude canonical contract sensor from its tracked search
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

- **#487**: Preserve executable publication sensor modes
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

### Chores

- **release**: Sync uv.lock for 0.48.0
  ([`177fc62`](https://github.com/weijen/agent-delivery-harness/commit/177fc62909e2a106aae76e93d85a9a4a2f07e057))

### Refactoring

- **#487**: Migrate lifecycle behind stable entrypoints
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

- **#487**: Move issue startup behind its public entrypoint
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

- **#487**: Move preflight behind its stable public entrypoint
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

- **#487**: Relocate CI-gated merge behind stable entrypoint
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

- **#487**: Relocate durable closeout and lifecycle contracts
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

- **#487**: Relocate PR publication behind stable entrypoint
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))

### Testing

- **#487**: Point L0 scaffold acceptance at the canonical sensor
  ([#512](https://github.com/weijen/agent-delivery-harness/pull/512),
  [`296e399`](https://github.com/weijen/agent-delivery-harness/commit/296e399854a2832a857a191f1218fa5e992e132f))


## v0.48.0 (2026-09-21)

### Bug Fixes

- **#495**: Scope validation to applicable change and release boundaries
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

- **#495**: Select history validation for managed deletions
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

- **#495**: Typecheck activated Python source with meaningful targets
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

### Chores

- **release**: Sync uv.lock for 0.47.0
  ([`14ba10e`](https://github.com/weijen/agent-delivery-harness/commit/14ba10eda682a18d221ad19992f3b7b74cffb616))

### Continuous Integration

- **#495**: Run applicable checks and gate planned releases on upgrades
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

### Documentation

- **#495**: Align final gate instructions with Python applicability
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

### Features

- **#495**: Declare bounded sensor dispositions and dependencies
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

- **#495**: Execute and attest complete applicable boundary gates
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

### Performance Improvements

- **#495**: Isolate historical upgrade acceptance from routine profiles
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

- **#495**: Skip Python product gates without an applicable surface
  ([#511](https://github.com/weijen/agent-delivery-harness/pull/511),
  [`8797c9e`](https://github.com/weijen/agent-delivery-harness/commit/8797c9eade769a57bfeb328fcee2a035c1694c2e))

### Testing

- **#505**: Bound atomic installer fixture to one asset
  ([#508](https://github.com/weijen/agent-delivery-harness/pull/508),
  [`e1129aa`](https://github.com/weijen/agent-delivery-harness/commit/e1129aac9fa1e0312c878bd46fe5e0fdbb78eb08))

- **#505**: Minimize dangling-destination installer fixtures
  ([#508](https://github.com/weijen/agent-delivery-harness/pull/508),
  [`e1129aa`](https://github.com/weijen/agent-delivery-harness/commit/e1129aac9fa1e0312c878bd46fe5e0fdbb78eb08))

- **#505**: Minimize installer filesystem fixtures
  ([#508](https://github.com/weijen/agent-delivery-harness/pull/508),
  [`e1129aa`](https://github.com/weijen/agent-delivery-harness/commit/e1129aac9fa1e0312c878bd46fe5e0fdbb78eb08))

- **#505**: Minimize symlinked-parent installer fixtures
  ([#508](https://github.com/weijen/agent-delivery-harness/pull/508),
  [`e1129aa`](https://github.com/weijen/agent-delivery-harness/commit/e1129aac9fa1e0312c878bd46fe5e0fdbb78eb08))

- **#506**: Bound historical upgrade repetition and hashing
  ([#509](https://github.com/weijen/agent-delivery-harness/pull/509),
  [`23b47b9`](https://github.com/weijen/agent-delivery-harness/commit/23b47b93b1fae3f444b13c6580ba6c1ba35cb3a9))

- **#506**: Bound three-way ownership fixture workloads
  ([#509](https://github.com/weijen/agent-delivery-harness/pull/509),
  [`23b47b9`](https://github.com/weijen/agent-delivery-harness/commit/23b47b93b1fae3f444b13c6580ba6c1ba35cb3a9))

- **#506**: Deduplicate installer ownership and upgrade fixtures
  ([#509](https://github.com/weijen/agent-delivery-harness/pull/509),
  [`23b47b9`](https://github.com/weijen/agent-delivery-harness/commit/23b47b93b1fae3f444b13c6580ba6c1ba35cb3a9))

- **#507**: Bound installed evaluation inner workloads
  ([#510](https://github.com/weijen/agent-delivery-harness/pull/510),
  [`6c96dc6`](https://github.com/weijen/agent-delivery-harness/commit/6c96dc6a2380d94ecd4580654ee1b6a03373fa8b))

- **#507**: Bound installed workflow and evaluation smoke
  ([#510](https://github.com/weijen/agent-delivery-harness/pull/510),
  [`6c96dc6`](https://github.com/weijen/agent-delivery-harness/commit/6c96dc6a2380d94ecd4580654ee1b6a03373fa8b))

- **#507**: Isolate miniature adopter workflow contracts
  ([#510](https://github.com/weijen/agent-delivery-harness/pull/510),
  [`6c96dc6`](https://github.com/weijen/agent-delivery-harness/commit/6c96dc6a2380d94ecd4580654ee1b6a03373fa8b))

- **#507**: Target distinct installed runtime smoke risks
  ([#510](https://github.com/weijen/agent-delivery-harness/pull/510),
  [`6c96dc6`](https://github.com/weijen/agent-delivery-harness/commit/6c96dc6a2380d94ecd4580654ee1b6a03373fa8b))


## v0.47.0 (2026-09-20)

### Bug Fixes

- **#484**: Frame multiline quoted credentials
  ([#503](https://github.com/weijen/agent-delivery-harness/pull/503),
  [`fc237cb`](https://github.com/weijen/agent-delivery-harness/commit/fc237cbdc097ed526d4dd7a03a75ba7ca8d4791a))

- **#484**: Redact single-quoted credential keys
  ([#503](https://github.com/weijen/agent-delivery-harness/pull/503),
  [`fc237cb`](https://github.com/weijen/agent-delivery-harness/commit/fc237cbdc097ed526d4dd7a03a75ba7ca8d4791a))

### Chores

- **release**: Sync uv.lock for 0.46.3
  ([`eb55f63`](https://github.com/weijen/agent-delivery-harness/commit/eb55f6319e06879a4cca92767eaf12f8b14fc9f3))

### Features

- **#484**: Retain attributable sensor diagnostics
  ([#503](https://github.com/weijen/agent-delivery-harness/pull/503),
  [`fc237cb`](https://github.com/weijen/agent-delivery-harness/commit/fc237cbdc097ed526d4dd7a03a75ba7ca8d4791a))

- **#484**: Retain sensor timing and sanitized failure diagnostics
  ([#503](https://github.com/weijen/agent-delivery-harness/pull/503),
  [`fc237cb`](https://github.com/weijen/agent-delivery-harness/commit/fc237cbdc097ed526d4dd7a03a75ba7ca8d4791a))

- **#484**: Show bounded sensor failure context
  ([#503](https://github.com/weijen/agent-delivery-harness/pull/503),
  [`fc237cb`](https://github.com/weijen/agent-delivery-harness/commit/fc237cbdc097ed526d4dd7a03a75ba7ca8d4791a))

### Testing

- **#484**: Make private-mode assertion portable
  ([#503](https://github.com/weijen/agent-delivery-harness/pull/503),
  [`fc237cb`](https://github.com/weijen/agent-delivery-harness/commit/fc237cbdc097ed526d4dd7a03a75ba7ca8d4791a))


## v0.46.3 (2026-09-20)

### Bug Fixes

- **#499**: Eliminate duplicate source L0 execution
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))

- **#499**: Keep source TAP checks out of adopter tests
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))

- **#499**: Validate L0 results with miniature graders
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))

### Chores

- **release**: Sync uv.lock for 0.46.2
  ([`0d8b1f9`](https://github.com/weijen/agent-delivery-harness/commit/0d8b1f98a19dfbb1dd029822f518944a98cc49a6))

### Performance Improvements

- **#499**: Run source L0 functional sensors once
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))

### Testing

- **#496**: Register retired sensor tombstones
  ([#502](https://github.com/weijen/agent-delivery-harness/pull/502),
  [`aed75ce`](https://github.com/weijen/agent-delivery-harness/commit/aed75ce656761a2de23cafff27de298082185f7f))

- **#496**: Retire completed extraction shape assertions
  ([#502](https://github.com/weijen/agent-delivery-harness/pull/502),
  [`aed75ce`](https://github.com/weijen/agent-delivery-harness/commit/aed75ce656761a2de23cafff27de298082185f7f))

- **#496**: Retire duplicate feature-start shape sensor
  ([#502](https://github.com/weijen/agent-delivery-harness/pull/502),
  [`aed75ce`](https://github.com/weijen/agent-delivery-harness/commit/aed75ce656761a2de23cafff27de298082185f7f))

- **#496**: Retire fixture adoption shape guard
  ([#502](https://github.com/weijen/agent-delivery-harness/pull/502),
  [`aed75ce`](https://github.com/weijen/agent-delivery-harness/commit/aed75ce656761a2de23cafff27de298082185f7f))

- **#496**: Retire historical document snapshots
  ([#502](https://github.com/weijen/agent-delivery-harness/pull/502),
  [`aed75ce`](https://github.com/weijen/agent-delivery-harness/commit/aed75ce656761a2de23cafff27de298082185f7f))

- **#496**: Retire obsolete structural and historical assertions
  ([#502](https://github.com/weijen/agent-delivery-harness/pull/502),
  [`aed75ce`](https://github.com/weijen/agent-delivery-harness/commit/aed75ce656761a2de23cafff27de298082185f7f))

- **#499**: Align source fixture with current gate order
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))

- **#499**: Isolate TAP contracts from functional replay
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))

- **#499**: Protect real L0 manifest wiring cheaply
  ([#504](https://github.com/weijen/agent-delivery-harness/pull/504),
  [`a26d9d0`](https://github.com/weijen/agent-delivery-harness/commit/a26d9d0977a1abca4548aa257861345ad22dad43))


## v0.46.2 (2026-09-20)

### Chores

- **release**: Sync uv.lock for 0.46.1
  ([`406a8a6`](https://github.com/weijen/agent-delivery-harness/commit/406a8a60a9412570a4ff65981622f861e1c68920))

### Performance Improvements

- **#497**: Scope doctrine mutation checks
  ([#501](https://github.com/weijen/agent-delivery-harness/pull/501),
  [`ab0c368`](https://github.com/weijen/agent-delivery-harness/commit/ab0c3685206c2ad7cd8109dcb0e4c9ba2ecc9293))

- **#497**: Scope log recipe mutation checks
  ([#501](https://github.com/weijen/agent-delivery-harness/pull/501),
  [`ab0c368`](https://github.com/weijen/agent-delivery-harness/commit/ab0c3685206c2ad7cd8109dcb0e4c9ba2ecc9293))

- **#497**: Scope mutation sensor execution
  ([#501](https://github.com/weijen/agent-delivery-harness/pull/501),
  [`ab0c368`](https://github.com/weijen/agent-delivery-harness/commit/ab0c3685206c2ad7cd8109dcb0e4c9ba2ecc9293))


## v0.46.1 (2026-09-20)

### Bug Fixes

- **#486**: Keep review approval and evidence checks execution-free
  ([#500](https://github.com/weijen/agent-delivery-harness/pull/500),
  [`e713558`](https://github.com/weijen/agent-delivery-harness/commit/e713558cd5fa726538042b91be9c9e7a36be116e))

### Chores

- **release**: Sync uv.lock for 0.46.0
  ([`0ee0229`](https://github.com/weijen/agent-delivery-harness/commit/0ee0229f78bd2471cfb5ad938845f74f08faeecf))

### Performance Improvements

- **#486**: Review before final full local validation
  ([#500](https://github.com/weijen/agent-delivery-harness/pull/500),
  [`e713558`](https://github.com/weijen/agent-delivery-harness/commit/e713558cd5fa726538042b91be9c9e7a36be116e))

- **#486**: Review before final full validation
  ([#500](https://github.com/weijen/agent-delivery-harness/pull/500),
  [`e713558`](https://github.com/weijen/agent-delivery-harness/commit/e713558cd5fa726538042b91be9c9e7a36be116e))


## v0.46.0 (2026-09-20)

### Bug Fixes

- **#482**: Validate unterminated sensor evidence records
  ([#490](https://github.com/weijen/agent-delivery-harness/pull/490),
  [`960eea0`](https://github.com/weijen/agent-delivery-harness/commit/960eea0ffadb8b4a3453b05aba4095905892b5ee))

### Chores

- **release**: Sync uv.lock for 0.45.3
  ([`1328cea`](https://github.com/weijen/agent-delivery-harness/commit/1328cea4f4e5545642409b0bed35cc87292c8c01))

### Documentation

- **#482**: Align mandatory closeout with evidence-only publication
  ([#490](https://github.com/weijen/agent-delivery-harness/pull/490),
  [`960eea0`](https://github.com/weijen/agent-delivery-harness/commit/960eea0ffadb8b4a3453b05aba4095905892b5ee))

### Features

- **#482**: Prepare the PR candidate before final verification
  ([#490](https://github.com/weijen/agent-delivery-harness/pull/490),
  [`960eea0`](https://github.com/weijen/agent-delivery-harness/commit/960eea0ffadb8b4a3453b05aba4095905892b5ee))

- **#482**: Separate PR preparation from verified publication
  ([#490](https://github.com/weijen/agent-delivery-harness/pull/490),
  [`960eea0`](https://github.com/weijen/agent-delivery-harness/commit/960eea0ffadb8b4a3453b05aba4095905892b5ee))

### Performance Improvements

- **#482**: Publish the verified candidate without duplicate sensor runs
  ([#490](https://github.com/weijen/agent-delivery-harness/pull/490),
  [`960eea0`](https://github.com/weijen/agent-delivery-harness/commit/960eea0ffadb8b4a3453b05aba4095905892b5ee))


## v0.45.3 (2026-09-20)

### Bug Fixes

- **#479**: Categorize harness paths and keep feature gates scoped
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

- **#479**: Keep feature verification strictly scoped
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

- **#479**: Reconcile old layout paths without ownership gaps
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

- **#479**: Retain both paths when selecting rename consumers
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

- **#479**: Validate declared sensor identities literally
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

### Chores

- **release**: Sync uv.lock for 0.45.2
  ([`a71b77e`](https://github.com/weijen/agent-delivery-harness/commit/a71b77e3e98c4d97de4eceaf422bcfb3ad360b40))

### Documentation

- **#479**: Reconcile staged layout guidance and payload paths
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

### Refactoring

- **#479**: Categorize validation commands and sensors
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))

- **#479**: Give sourced libraries a canonical lib home
  ([#483](https://github.com/weijen/agent-delivery-harness/pull/483),
  [`c370fd4`](https://github.com/weijen/agent-delivery-harness/commit/c370fd40d321f3a9b86333f66bf0629f71ec9bcc))


## v0.45.2 (2026-09-19)

### Bug Fixes

- **#471**: Bound affected resolution to canonical nested sensors
  ([#478](https://github.com/weijen/agent-delivery-harness/pull/478),
  [`a61ed9d`](https://github.com/weijen/agent-delivery-harness/commit/a61ed9daf830f31d251ac1bbbd35394ab089cb7e))

- **#471**: Discover nested sensors and validate recursive shell surfaces
  ([#478](https://github.com/weijen/agent-delivery-harness/pull/478),
  [`a61ed9d`](https://github.com/weijen/agent-delivery-harness/commit/a61ed9daf830f31d251ac1bbbd35394ab089cb7e))

- **#471**: Share recursive sensor discovery across full gates
  ([#478](https://github.com/weijen/agent-delivery-harness/pull/478),
  [`a61ed9d`](https://github.com/weijen/agent-delivery-harness/commit/a61ed9daf830f31d251ac1bbbd35394ab089cb7e))

- **#471**: Validate recursive shell surfaces in both CI profiles
  ([#478](https://github.com/weijen/agent-delivery-harness/pull/478),
  [`a61ed9d`](https://github.com/weijen/agent-delivery-harness/commit/a61ed9daf830f31d251ac1bbbd35394ab089cb7e))

### Chores

- **release**: Sync uv.lock for 0.45.1
  ([`3b93fd0`](https://github.com/weijen/agent-delivery-harness/commit/3b93fd039ca415db1023f84c860999980d10dc7a))


## v0.45.1 (2026-09-19)

### Bug Fixes

- **#470**: Deliver a complete optional Claude integration
  ([#477](https://github.com/weijen/agent-delivery-harness/pull/477),
  [`16a83e6`](https://github.com/weijen/agent-delivery-harness/commit/16a83e6bec01afc4c37f781eaf8043014ec852da))

- **#470**: Install Claude integration by explicit opt-in
  ([#477](https://github.com/weijen/agent-delivery-harness/pull/477),
  [`16a83e6`](https://github.com/weijen/agent-delivery-harness/commit/16a83e6bec01afc4c37f781eaf8043014ec852da))

- **#470**: Restore runnable optional Claude bundle
  ([#477](https://github.com/weijen/agent-delivery-harness/pull/477),
  [`16a83e6`](https://github.com/weijen/agent-delivery-harness/commit/16a83e6bec01afc4c37f781eaf8043014ec852da))

### Chores

- **release**: Sync uv.lock for 0.45.0
  ([`9a3f610`](https://github.com/weijen/agent-delivery-harness/commit/9a3f610d413807de8b03265ade25d63a2facb496))


## v0.45.0 (2026-09-19)

### Bug Fixes

- **#469**: Preserve ownership when pruning excluded payload assets
  ([#476](https://github.com/weijen/agent-delivery-harness/pull/476),
  [`44f3492`](https://github.com/weijen/agent-delivery-harness/commit/44f349260e6b1d016b7f1e97bf969c40418c576a))

### Chores

- **release**: Sync uv.lock for 0.44.3
  ([`a925358`](https://github.com/weijen/agent-delivery-harness/commit/a925358dc71893acaffb90e29412491875e02952))

### Documentation

- **#468**: Reconcile project-owned debt tracking
  ([#475](https://github.com/weijen/agent-delivery-harness/pull/475),
  [`6865f74`](https://github.com/weijen/agent-delivery-harness/commit/6865f74f9ad7f19bcfcc770de060eb4fd6952525))

- **#469**: Align portable developer guidance
  ([#476](https://github.com/weijen/agent-delivery-harness/pull/476),
  [`44f3492`](https://github.com/weijen/agent-delivery-harness/commit/44f349260e6b1d016b7f1e97bf969c40418c576a))

### Features

- **#469**: Make developer opt-in portable
  ([#476](https://github.com/weijen/agent-delivery-harness/pull/476),
  [`44f3492`](https://github.com/weijen/agent-delivery-harness/commit/44f349260e6b1d016b7f1e97bf969c40418c576a))

- **#469**: Select an explicit dependency-complete adopter payload
  ([#476](https://github.com/weijen/agent-delivery-harness/pull/476),
  [`44f3492`](https://github.com/weijen/agent-delivery-harness/commit/44f349260e6b1d016b7f1e97bf969c40418c576a))

- **#469**: Ship dependency-complete adopter and portable developer payloads
  ([#476](https://github.com/weijen/agent-delivery-harness/pull/476),
  [`44f3492`](https://github.com/weijen/agent-delivery-harness/commit/44f349260e6b1d016b7f1e97bf969c40418c576a))

- **#469**: Validate installed adopters without maintainer CI dependencies
  ([#476](https://github.com/weijen/agent-delivery-harness/pull/476),
  [`44f3492`](https://github.com/weijen/agent-delivery-harness/commit/44f349260e6b1d016b7f1e97bf969c40418c576a))

### Refactoring

- **#468**: Archive historical docs and preserve active research
  ([#475](https://github.com/weijen/agent-delivery-harness/pull/475),
  [`6865f74`](https://github.com/weijen/agent-delivery-harness/commit/6865f74f9ad7f19bcfcc770de060eb4fd6952525))

- **#468**: Give operating guidance canonical homes
  ([#475](https://github.com/weijen/agent-delivery-harness/pull/475),
  [`6865f74`](https://github.com/weijen/agent-delivery-harness/commit/6865f74f9ad7f19bcfcc770de060eb4fd6952525))

- **#468**: Relocate live trace schema and consumers
  ([#475](https://github.com/weijen/agent-delivery-harness/pull/475),
  [`6865f74`](https://github.com/weijen/agent-delivery-harness/commit/6865f74f9ad7f19bcfcc770de060eb4fd6952525))

- **#468**: Separate live contracts and guides from research history
  ([#475](https://github.com/weijen/agent-delivery-harness/pull/475),
  [`6865f74`](https://github.com/weijen/agent-delivery-harness/commit/6865f74f9ad7f19bcfcc770de060eb4fd6952525))

### Testing

- **#468**: Preserve schema in cloned economics fixtures
  ([#475](https://github.com/weijen/agent-delivery-harness/pull/475),
  [`6865f74`](https://github.com/weijen/agent-delivery-harness/commit/6865f74f9ad7f19bcfcc770de060eb4fd6952525))


## v0.44.3 (2026-09-19)

### Bug Fixes

- **#467**: Align current operating guidance
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))

- **#467**: Align independent review skill map
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))

- **#467**: Align release and lock guidance
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))

- **#467**: Distinguish current profile guidance
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))

- **#467**: Keep identity bindings machine-local
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))

- **#467**: Reconcile current trace guidance
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))

### Chores

- **release**: Sync uv.lock for 0.44.2
  ([`1e57ee2`](https://github.com/weijen/agent-delivery-harness/commit/1e57ee20734ae577435e8c72b332aeb6aeef8eb1))

### Testing

- **#467**: Isolate local identity expectations
  ([#473](https://github.com/weijen/agent-delivery-harness/pull/473),
  [`b8fa037`](https://github.com/weijen/agent-delivery-harness/commit/b8fa0379373083e4912d36b582d7f9478b8015ec))


## v0.44.2 (2026-08-16)

### Bug Fixes

- **#424**: Purge retired concepts and false claims from always-injected doctrine
  ([#464](https://github.com/weijen/agent-delivery-harness/pull/464),
  [`21a8c78`](https://github.com/weijen/agent-delivery-harness/commit/21a8c7830f330b446d527629011809827677c677))

- **#424**: Purge retired concepts from injected doctrine and the reviewer contract
  ([#464](https://github.com/weijen/agent-delivery-harness/pull/464),
  [`21a8c78`](https://github.com/weijen/agent-delivery-harness/commit/21a8c7830f330b446d527629011809827677c677))

- **#424**: Repair review findings — cap section ref, gate leftover, anchor completeness
  ([#464](https://github.com/weijen/agent-delivery-harness/pull/464),
  [`21a8c78`](https://github.com/weijen/agent-delivery-harness/commit/21a8c7830f330b446d527629011809827677c677))

- **#424**: Truth pass on HARNESS.md, eval docs, and doctrine examples
  ([#464](https://github.com/weijen/agent-delivery-harness/pull/464),
  [`21a8c78`](https://github.com/weijen/agent-delivery-harness/commit/21a8c7830f330b446d527629011809827677c677))

### Chores

- **release**: Sync uv.lock for 0.44.1
  ([`900bd19`](https://github.com/weijen/agent-delivery-harness/commit/900bd19992fff39c252d2762f4946d8edff63b50))

### Testing

- **#424**: Retired-vocabulary sensor + re-pin doctrine sensors to current text
  ([#464](https://github.com/weijen/agent-delivery-harness/pull/464),
  [`21a8c78`](https://github.com/weijen/agent-delivery-harness/commit/21a8c7830f330b446d527629011809827677c677))


## v0.44.1 (2026-08-15)

### Bug Fixes

- **#455**: One uv everywhere — repair UV-LOCK-AUTHORITY-VERSION-SKEW
  ([#463](https://github.com/weijen/agent-delivery-harness/pull/463),
  [`967aa72`](https://github.com/weijen/agent-delivery-harness/commit/967aa7206464b32cdeb0e2d0a780c774feb4c448))

- **#455**: Post-release uv.lock sync safety net in release.yml
  ([#463](https://github.com/weijen/agent-delivery-harness/pull/463),
  [`967aa72`](https://github.com/weijen/agent-delivery-harness/commit/967aa7206464b32cdeb0e2d0a780c774feb4c448))

- **#455**: Refresh uv.lock in the release build command
  ([#463](https://github.com/weijen/agent-delivery-harness/pull/463),
  [`967aa72`](https://github.com/weijen/agent-delivery-harness/commit/967aa7206464b32cdeb0e2d0a780c774feb4c448))

- **#455**: Release flow keeps uv.lock in sync — build-command refresh + workflow safety net
  ([#463](https://github.com/weijen/agent-delivery-harness/pull/463),
  [`967aa72`](https://github.com/weijen/agent-delivery-harness/commit/967aa7206464b32cdeb0e2d0a780c774feb4c448))

### Chores

- Refresh uv.lock for the 0.44.0 release bump
  ([#463](https://github.com/weijen/agent-delivery-harness/pull/463),
  [`967aa72`](https://github.com/weijen/agent-delivery-harness/commit/967aa7206464b32cdeb0e2d0a780c774feb4c448))

### Testing

- **#455**: Release lock-sync sensor — five obligations
  ([#463](https://github.com/weijen/agent-delivery-harness/pull/463),
  [`967aa72`](https://github.com/weijen/agent-delivery-harness/commit/967aa7206464b32cdeb0e2d0a780c774feb4c448))


## v0.44.0 (2026-08-15)

### Bug Fixes

- **tests**: Drop the stale audit-sweep tombstone from the recipes sensor
  ([#462](https://github.com/weijen/agent-delivery-harness/pull/462),
  [`18af76d`](https://github.com/weijen/agent-delivery-harness/commit/18af76d0dd55ee2502088076971b0e474084a603))

### Chores

- Refresh uv.lock for the 0.43.0 release bump
  ([#462](https://github.com/weijen/agent-delivery-harness/pull/462),
  [`18af76d`](https://github.com/weijen/agent-delivery-harness/commit/18af76d0dd55ee2502088076971b0e474084a603))

- Restore audit-sweep for owner-driven manual audits
  ([`57b7a96`](https://github.com/weijen/agent-delivery-harness/commit/57b7a9696ed0dad1a257bae50d15cfe64820ad8f))

### Features

- **#460**: Merge-provenance reconciliation — warn-only trace rule + covenant
  ([#462](https://github.com/weijen/agent-delivery-harness/pull/462),
  [`18af76d`](https://github.com/weijen/agent-delivery-harness/commit/18af76d0dd55ee2502088076971b0e474084a603))

- **#460**: Merge-provenance reconciliation — warn-only trace rule + merge covenant
  ([#462](https://github.com/weijen/agent-delivery-harness/pull/462),
  [`18af76d`](https://github.com/weijen/agent-delivery-harness/commit/18af76d0dd55ee2502088076971b0e474084a603))

### Testing

- **#460**: Hermetic merge-provenance sensor — seven obligations
  ([#462](https://github.com/weijen/agent-delivery-harness/pull/462),
  [`18af76d`](https://github.com/weijen/agent-delivery-harness/commit/18af76d0dd55ee2502088076971b0e474084a603))

- **#460**: Pin review findings F1-F4 — pass-filter, prefix bound, exact tallies
  ([#462](https://github.com/weijen/agent-delivery-harness/pull/462),
  [`18af76d`](https://github.com/weijen/agent-delivery-harness/commit/18af76d0dd55ee2502088076971b0e474084a603))


## v0.43.0 (2026-08-08)

### Bug Fixes

- **#450**: Close the re-review residuals — release-span teeth, fail-closed gh leg, dead _t0
  ([#458](https://github.com/weijen/agent-delivery-harness/pull/458),
  [`b7bd004`](https://github.com/weijen/agent-delivery-harness/commit/b7bd0042527d5f4536fb6f9a36f9f6d509f01f48))

- **#450**: Close the review findings — per-PR budget, remote-head keying, stale-state paths
  ([#458](https://github.com/weijen/agent-delivery-harness/pull/458),
  [`b7bd004`](https://github.com/weijen/agent-delivery-harness/commit/b7bd0042527d5f4536fb6f9a36f9f6d509f01f48))

### Chores

- Refresh uv.lock for the latest release bump
  ([#459](https://github.com/weijen/agent-delivery-harness/pull/459),
  [`8763670`](https://github.com/weijen/agent-delivery-harness/commit/876367073a79017c32b420b9902a5842c04d65ca))

### Features

- **#450**: G1 post-PR round budget in create-pr.sh
  ([#458](https://github.com/weijen/agent-delivery-harness/pull/458),
  [`b7bd004`](https://github.com/weijen/agent-delivery-harness/commit/b7bd0042527d5f4536fb6f9a36f9f6d509f01f48))

- **#450**: G2 structural-red and G3 green-freeze in merge-pr.sh
  ([#458](https://github.com/weijen/agent-delivery-harness/pull/458),
  [`b7bd004`](https://github.com/weijen/agent-delivery-harness/commit/b7bd0042527d5f4536fb6f9a36f9f6d509f01f48))

- **#450**: Post-PR termination guardrails — round budget, structural-red, green-freeze
  ([#458](https://github.com/weijen/agent-delivery-harness/pull/458),
  [`b7bd004`](https://github.com/weijen/agent-delivery-harness/commit/b7bd0042527d5f4536fb6f9a36f9f6d509f01f48))


## v0.42.0 (2026-08-08)

### Bug Fixes

- **#449**: Close the review findings — type enum, NOTE contract, protocol sanitization, sensor
  teeth ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))

- **#449**: NOTE-skip on invalid list must not truncate the checker
  ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))

### Chores

- Refresh uv.lock for the 0.41.0 release bump
  ([#456](https://github.com/weijen/agent-delivery-harness/pull/456),
  [`847dc1a`](https://github.com/weijen/agent-delivery-harness/commit/847dc1a5a79d2ae896cf42f8204bc552f95cb521))

### Documentation

- **#449**: Multi-finding rounds route through the feature list
  ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))

### Features

- **#449**: Repair_items_missing — warn-only routing audit
  ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))

- **#449**: Route review findings through feature-list discipline
  ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))

- **#449**: Type:repair feature-list items — fingerprint required, sizing excludes them
  ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))

### Testing

- **#449**: Eight-leg sensor for repair-item routing
  ([#457](https://github.com/weijen/agent-delivery-harness/pull/457),
  [`e385d86`](https://github.com/weijen/agent-delivery-harness/commit/e385d86996a58de682a300b4c60bf3a0e40f316a))


## v0.41.0 (2026-08-08)

### Bug Fixes

- **#448**: Move the hard stop to write time; checker demoted to counted warning
  ([#453](https://github.com/weijen/agent-delivery-harness/pull/453),
  [`32a1c88`](https://github.com/weijen/agent-delivery-harness/commit/32a1c88c5fb61fce42c0387a48c0c691db779bee))

### Chores

- Refresh uv.lock for the 0.40.1 release bump
  ([#454](https://github.com/weijen/agent-delivery-harness/pull/454),
  [`f6feece`](https://github.com/weijen/agent-delivery-harness/commit/f6feeceaa0055dabcc4587c4c5907ced23c66d0f))

### Documentation

- **#448**: One structured payload per finding in the reviewer contract
  ([#453](https://github.com/weijen/agent-delivery-harness/pull/453),
  [`32a1c88`](https://github.com/weijen/agent-delivery-harness/commit/32a1c88c5fb61fce42c0387a48c0c691db779bee))

### Features

- **#448**: Aggregate_finding_span — one review_verdict/fail span per finding
  ([#453](https://github.com/weijen/agent-delivery-harness/pull/453),
  [`32a1c88`](https://github.com/weijen/agent-delivery-harness/commit/32a1c88c5fb61fce42c0387a48c0c691db779bee))

- **#448**: One review verdict span per finding — write-time stop, warn-only audit
  ([#453](https://github.com/weijen/agent-delivery-harness/pull/453),
  [`32a1c88`](https://github.com/weijen/agent-delivery-harness/commit/32a1c88c5fb61fce42c0387a48c0c691db779bee))

### Testing

- **#448**: Issue-9 round-1 fixture for the aggregate-finding rule
  ([#453](https://github.com/weijen/agent-delivery-harness/pull/453),
  [`32a1c88`](https://github.com/weijen/agent-delivery-harness/commit/32a1c88c5fb61fce42c0387a48c0c691db779bee))

- **#448**: Pin the exact counted-warning tally (reviewer NEW-1)
  ([#453](https://github.com/weijen/agent-delivery-harness/pull/453),
  [`32a1c88`](https://github.com/weijen/agent-delivery-harness/commit/32a1c88c5fb61fce42c0387a48c0c691db779bee))


## v0.40.1 (2026-08-08)

### Bug Fixes

- **#447**: Bind review verdicts to HEAD product content at approve
  ([#451](https://github.com/weijen/agent-delivery-harness/pull/451),
  [`43bd8f0`](https://github.com/weijen/agent-delivery-harness/commit/43bd8f0c53c5ec271a37ee48587d654c21446853))

- **#447**: Close the review findings — split layout, malformed lines, cwd, verdict outcome
  ([#451](https://github.com/weijen/agent-delivery-harness/pull/451),
  [`43bd8f0`](https://github.com/weijen/agent-delivery-harness/commit/43bd8f0c53c5ec271a37ee48587d654c21446853))

### Chores

- Refresh uv.lock for the 0.40.0 release bump
  ([#452](https://github.com/weijen/agent-delivery-harness/pull/452),
  [`06900f9`](https://github.com/weijen/agent-delivery-harness/commit/06900f9edd38e5b4280c39be6caf19de75a69688))

### Testing

- **#447**: Issue-21 regression sensors for the verdict currency gate
  ([#451](https://github.com/weijen/agent-delivery-harness/pull/451),
  [`43bd8f0`](https://github.com/weijen/agent-delivery-harness/commit/43bd8f0c53c5ec271a37ee48587d654c21446853))


## v0.40.0 (2026-07-28)

### Bug Fixes

- **#443**: Close actionable-evidence and repair-scope write gaps
  ([`8a9c138`](https://github.com/weijen/agent-delivery-harness/commit/8a9c138bc9cd8f2addcdc267f9a92d5d0954789b))

- **#443**: Drop the repair-mode unmapped carve-out
  ([`008fdeb`](https://github.com/weijen/agent-delivery-harness/commit/008fdeb476ef2ba0f47a03ff6eff33b72e737ed9))

### Chores

- **#443**: Refresh uv.lock after release bump
  ([`fb71149`](https://github.com/weijen/agent-delivery-harness/commit/fb7114915ae2dfe08a51979d95780f25840e7304))

### Documentation

- **#443**: Telemetry defects are residual risk, not verdicts
  ([`d319293`](https://github.com/weijen/agent-delivery-harness/commit/d3192935fe36a0478a3d6f0b54fcf99ae81b4d63))

### Features

- **#443**: Enforce the #318 attribution contract at write time
  ([`8b750d4`](https://github.com/weijen/agent-delivery-harness/commit/8b750d47b85cb4e3e3784c0300e0e9ec0ec5ccf8))

- **#443**: Reject invalid deviation enums instead of omitting
  ([`d109b91`](https://github.com/weijen/agent-delivery-harness/commit/d109b91843842a40e8a037fbf124bace2aab4f3a))

### Testing

- **#443**: Align escalation sensor with write-time rejection
  ([`a391346`](https://github.com/weijen/agent-delivery-harness/commit/a391346c6b050a54444897a7807b51dd3817372b))


## v0.39.0 (2026-07-28)

### Bug Fixes

- **#442**: Make the re-bind gate behaviorally hard
  ([`dd4f57d`](https://github.com/weijen/agent-delivery-harness/commit/dd4f57da10bc06e126f2ae2eda06516bc2ed3059))

### Chores

- **#442**: Refresh uv.lock for 0.38.0 release bump
  ([`76189f1`](https://github.com/weijen/agent-delivery-harness/commit/76189f1beaee14a36f76eaacf4c4e5214a0ba4cd))

### Documentation

- **#442**: Sync rebind sensor header with behavior
  ([`12ef035`](https://github.com/weijen/agent-delivery-harness/commit/12ef0359deac9abb20aef679b7bb6d8ae917ecaf))

### Features

- **#442**: Pin the deterministic evidence carry rule
  ([`2c4fca2`](https://github.com/weijen/agent-delivery-harness/commit/2c4fca260ef6c30028a8bea44e98c6a508205097))

- **#442**: Re-bind gate evidence automatically at approve time
  ([`e0f7d99`](https://github.com/weijen/agent-delivery-harness/commit/e0f7d99d93d7a1101e69a8c763de1b6489269975))

### Testing

- **#442**: Reproduce the issue-48 repair loop; doctrine re-bind rule
  ([`d9395ca`](https://github.com/weijen/agent-delivery-harness/commit/d9395ca3bc88d12ac27d7c057873e6c18004e4df))


## v0.38.0 (2026-07-28)

### Bug Fixes

- **#441**: Pin gate-mode filter and widen checksum coverage
  ([`6a0c1e9`](https://github.com/weijen/agent-delivery-harness/commit/6a0c1e9abc8c52281e2038a23ba2a842ed25921f))

### Chores

- **#441**: Refresh uv.lock for 0.37.4 version bump
  ([`13d8c40`](https://github.com/weijen/agent-delivery-harness/commit/13d8c40042b8ef4b0cc228f949ee4bd994a25d97))

### Documentation

- **#441**: Reanchor gate_sensors evidence to script-recorded rows
  ([`851c982`](https://github.com/weijen/agent-delivery-harness/commit/851c9822905bfb5b74edb1ab30991ba1ac87a27e))

### Features

- **#441**: Add tamper-evident evidence verifier
  ([`ba1118a`](https://github.com/weijen/agent-delivery-harness/commit/ba1118a7e9d2cc7341ab596e1ea882de7322738b))

- **#441**: Record green sensor summaries as script-written evidence
  ([`b6f05d7`](https://github.com/weijen/agent-delivery-harness/commit/b6f05d7ff09ed7eaa0dd8a06d4e59caf3b679d09))

### Testing

- **#441**: Pin ran=0 rejection; sync verifier header
  ([`5260e69`](https://github.com/weijen/agent-delivery-harness/commit/5260e695a8eb75bf9be0ff95609ff56de3627afd))


## v0.37.4 (2026-07-24)

### Bug Fixes

- **#435**: Refresh project lock metadata
  ([#440](https://github.com/weijen/agent-delivery-harness/pull/440),
  [`ed3517c`](https://github.com/weijen/agent-delivery-harness/commit/ed3517cce5ae8edd1ba5131ea66dbe4f150b3e41))

### Continuous Integration

- Deduplicate pull-request gate ownership
  ([#440](https://github.com/weijen/agent-delivery-harness/pull/440),
  [`ed3517c`](https://github.com/weijen/agent-delivery-harness/commit/ed3517cce5ae8edd1ba5131ea66dbe4f150b3e41))

- **#435**: Assign unique workflow gate ownership
  ([#440](https://github.com/weijen/agent-delivery-harness/pull/440),
  [`ed3517c`](https://github.com/weijen/agent-delivery-harness/commit/ed3517cce5ae8edd1ba5131ea66dbe4f150b3e41))

- **#435**: Run test workflows only on pull requests
  ([#440](https://github.com/weijen/agent-delivery-harness/pull/440),
  [`ed3517c`](https://github.com/weijen/agent-delivery-harness/commit/ed3517cce5ae8edd1ba5131ea66dbe4f150b3e41))

### Documentation

- Clarify verification platform authority
  ([#438](https://github.com/weijen/agent-delivery-harness/pull/438),
  [`df3ac76`](https://github.com/weijen/agent-delivery-harness/commit/df3ac76b8be438d292d26c510d3a7d769a80dcab))

- **#431**: Clarify verification platform authority
  ([#438](https://github.com/weijen/agent-delivery-harness/pull/438),
  [`df3ac76`](https://github.com/weijen/agent-delivery-harness/commit/df3ac76b8be438d292d26c510d3a7d769a80dcab))

- **#432**: Record tested installer skew
  ([#439](https://github.com/weijen/agent-delivery-harness/pull/439),
  [`48b86a7`](https://github.com/weijen/agent-delivery-harness/commit/48b86a791247c366bc51f3a55ee002cb954a865c))

- **#435**: Align CI gate help with ownership
  ([#440](https://github.com/weijen/agent-delivery-harness/pull/440),
  [`ed3517c`](https://github.com/weijen/agent-delivery-harness/commit/ed3517cce5ae8edd1ba5131ea66dbe4f150b3e41))

### Testing

- Rehearse v0.36.0 installer upgrade
  ([#439](https://github.com/weijen/agent-delivery-harness/pull/439),
  [`48b86a7`](https://github.com/weijen/agent-delivery-harness/commit/48b86a791247c366bc51f3a55ee002cb954a865c))

- **#431**: Protect verification boundary docs
  ([#438](https://github.com/weijen/agent-delivery-harness/pull/438),
  [`df3ac76`](https://github.com/weijen/agent-delivery-harness/commit/df3ac76b8be438d292d26c510d3a7d769a80dcab))

- **#432**: Assert repeat-update preserves adopter content
  ([#439](https://github.com/weijen/agent-delivery-harness/pull/439),
  [`48b86a7`](https://github.com/weijen/agent-delivery-harness/commit/48b86a791247c366bc51f3a55ee002cb954a865c))

- **#432**: Rehearse v0.36.0 adopter upgrade
  ([#439](https://github.com/weijen/agent-delivery-harness/pull/439),
  [`48b86a7`](https://github.com/weijen/agent-delivery-harness/commit/48b86a791247c366bc51f3a55ee002cb954a865c))


## v0.37.3 (2026-07-24)

### Bug Fixes

- Fail closed on incomplete tombstone history
  ([#437](https://github.com/weijen/agent-delivery-harness/pull/437),
  [`e82e864`](https://github.com/weijen/agent-delivery-harness/commit/e82e86485afab07dfdf4833a3a56984a0b217c2c))

- **#429**: Fail closed on shallow tombstone history
  ([#437](https://github.com/weijen/agent-delivery-harness/pull/437),
  [`e82e864`](https://github.com/weijen/agent-delivery-harness/commit/e82e86485afab07dfdf4833a3a56984a0b217c2c))

### Chores

- Retire orphan audit tooling ([#434](https://github.com/weijen/agent-delivery-harness/pull/434),
  [`119263f`](https://github.com/weijen/agent-delivery-harness/commit/119263f5b2d87bde262ec76295e815adb76086e7))

- Retire unread trace reporter ([#436](https://github.com/weijen/agent-delivery-harness/pull/436),
  [`b98a78c`](https://github.com/weijen/agent-delivery-harness/commit/b98a78cd9d4c4e389ae911c283bdef40d5015dac))

- **#419**: Retire unread trace reporter
  ([#436](https://github.com/weijen/agent-delivery-harness/pull/436),
  [`b98a78c`](https://github.com/weijen/agent-delivery-harness/commit/b98a78cd9d4c4e389ae911c283bdef40d5015dac))

- **#420**: Retire advisory sensor claim checker
  ([#434](https://github.com/weijen/agent-delivery-harness/pull/434),
  [`119263f`](https://github.com/weijen/agent-delivery-harness/commit/119263f5b2d87bde262ec76295e815adb76086e7))

- **#420**: Retire orphan audit sweep
  ([#434](https://github.com/weijen/agent-delivery-harness/pull/434),
  [`119263f`](https://github.com/weijen/agent-delivery-harness/commit/119263f5b2d87bde262ec76295e815adb76086e7))

- **#423**: Remove retired location fallbacks
  ([`dd5f127`](https://github.com/weijen/agent-delivery-harness/commit/dd5f12717d258468d4d28ccfb8965c249415ce08))

- **#423**: Remove retired status document gate
  ([`5f92cbf`](https://github.com/weijen/agent-delivery-harness/commit/5f92cbf92d010238f4cf00873ba3c972fec45e0e))

- **#423**: Remove unused Node sync declarations
  ([`755197d`](https://github.com/weijen/agent-delivery-harness/commit/755197da4f18472429a4766ed8986e56f96ec11a))

- **#423**: Retire teeth-proof validation
  ([`6b62db5`](https://github.com/weijen/agent-delivery-harness/commit/6b62db5b91b97b7a647e4a6880a47f34219745f3))

- **#423**: Tombstone retired migration sensor
  ([`b22a4e8`](https://github.com/weijen/agent-delivery-harness/commit/b22a4e854a3b2f1d09005060572b1d357e86ddac))

### Continuous Integration

- **#429**: Validate tombstones with full history
  ([#437](https://github.com/weijen/agent-delivery-harness/pull/437),
  [`e82e864`](https://github.com/weijen/agent-delivery-harness/commit/e82e86485afab07dfdf4833a3a56984a0b217c2c))

### Documentation

- **#419**: Retire trace reporter guidance
  ([#436](https://github.com/weijen/agent-delivery-harness/pull/436),
  [`b98a78c`](https://github.com/weijen/agent-delivery-harness/commit/b98a78cd9d4c4e389ae911c283bdef40d5015dac))

- **#423**: Align retired machinery references
  ([`5827de5`](https://github.com/weijen/agent-delivery-harness/commit/5827de54c86657fc6de2dc2c50c55e4d3c5c2d29))

### Refactoring

- **#423**: Share lifecycle runtime helpers
  ([`d1dd543`](https://github.com/weijen/agent-delivery-harness/commit/d1dd5434532e2fe58d3027704d061a388485d17b))

### Testing

- **#429**: Cover tombstone ledger failure modes
  ([#437](https://github.com/weijen/agent-delivery-harness/pull/437),
  [`e82e864`](https://github.com/weijen/agent-delivery-harness/commit/e82e86485afab07dfdf4833a3a56984a0b217c2c))

- **#429**: Isolate tombstone exclusion policy
  ([#437](https://github.com/weijen/agent-delivery-harness/pull/437),
  [`e82e864`](https://github.com/weijen/agent-delivery-harness/commit/e82e86485afab07dfdf4833a3a56984a0b217c2c))


## v0.37.2 (2026-07-24)

### Bug Fixes

- **#418**: Enforce scoped sensors before PR push
  ([`4f095be`](https://github.com/weijen/agent-delivery-harness/commit/4f095be06e40f35759c7c3c3a947a5266a424beb))

### Chores

- **#421**: Remove obsolete Terraform sink
  ([#427](https://github.com/weijen/agent-delivery-harness/pull/427),
  [`666e5b6`](https://github.com/weijen/agent-delivery-harness/commit/666e5b677d3bf3fdcb762011a5238293255e0cc2))

### Documentation

- **#422**: Restore closeout orchestrator comment
  ([`fcc2c0d`](https://github.com/weijen/agent-delivery-harness/commit/fcc2c0dabc4aa86139d846f6f0ddb5512ab7d067))

### Refactoring

- **#422**: Move economics behind reporting layer
  ([`8f781dd`](https://github.com/weijen/agent-delivery-harness/commit/8f781ddc4b2a9cf053150951ff5c06f1b5816a30))


## v0.37.1 (2026-07-24)

### Bug Fixes

- Classify symlinked-parent sensor as harness-dev
  ([#426](https://github.com/weijen/agent-delivery-harness/pull/426),
  [`16d6682`](https://github.com/weijen/agent-delivery-harness/commit/16d66825f7e6c1a0692506ea1b565ce1cc5ceba5))

- **#417**: Classify symlinked-parent installer sensor
  ([#426](https://github.com/weijen/agent-delivery-harness/pull/426),
  [`16d6682`](https://github.com/weijen/agent-delivery-harness/commit/16d66825f7e6c1a0692506ea1b565ce1cc5ceba5))

### Testing

- **#417**: Guard dev-fixture sensor classification
  ([#426](https://github.com/weijen/agent-delivery-harness/pull/426),
  [`16d6682`](https://github.com/weijen/agent-delivery-harness/commit/16d66825f7e6c1a0692506ea1b565ce1cc5ceba5))


## v0.37.0 (2026-07-24)

### Bug Fixes

- **#383**: Harden drift guard, finish consumer purge
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

- **#383**: Make review evidence phase-aware
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

- **#383**: Reanchor doctrine consumers to contract v2; human release for the reject cap
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

- **#383**: Reanchor reviewer lifecycle evidence
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

### Documentation

- **#383**: Align one-agent gate topology
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

### Features

- **#383**: Human release for the review-rejection cap
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

### Testing

- **#383**: Close doctrine drift sensor gaps
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

- **#383**: Guard contract doctrine consumers
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))

- **#383**: Reject contradictory doctrine
  ([#416](https://github.com/weijen/agent-delivery-harness/pull/416),
  [`a53360d`](https://github.com/weijen/agent-delivery-harness/commit/a53360d3d948a93349e521acc3f1c55f284aa71b))


## v0.36.0 (2026-07-24)

### Bug Fixes

- **#381**: Prefer current report economics
  ([#415](https://github.com/weijen/agent-delivery-harness/pull/415),
  [`05a408d`](https://github.com/weijen/agent-delivery-harness/commit/05a408dfe9f4d62c4b11cd64d483ebaf74e2cb57))

### Documentation

- Archive superseded review reports
  ([#412](https://github.com/weijen/agent-delivery-harness/pull/412),
  [`3077479`](https://github.com/weijen/agent-delivery-harness/commit/3077479ed137640de89529af2824fb598bd7ba32))

- Correct current-state harness claims
  ([#414](https://github.com/weijen/agent-delivery-harness/pull/414),
  [`644c7fe`](https://github.com/weijen/agent-delivery-harness/commit/644c7fea9a19f690e5d3dec6919f7c94c5f03a41))

- **#381**: Align economics reporting contract
  ([#415](https://github.com/weijen/agent-delivery-harness/pull/415),
  [`05a408d`](https://github.com/weijen/agent-delivery-harness/commit/05a408dfe9f4d62c4b11cd64d483ebaf74e2cb57))

- **#382**: Archive superseded review reports
  ([#412](https://github.com/weijen/agent-delivery-harness/pull/412),
  [`3077479`](https://github.com/weijen/agent-delivery-harness/commit/3077479ed137640de89529af2824fb598bd7ba32))

- **#384**: Describe dormant Python surface
  ([#414](https://github.com/weijen/agent-delivery-harness/pull/414),
  [`644c7fe`](https://github.com/weijen/agent-delivery-harness/commit/644c7fea9a19f690e5d3dec6919f7c94c5f03a41))

- **#384**: Describe explicit surface detection
  ([#414](https://github.com/weijen/agent-delivery-harness/pull/414),
  [`644c7fe`](https://github.com/weijen/agent-delivery-harness/commit/644c7fea9a19f690e5d3dec6919f7c94c5f03a41))

- **#384**: Label generated profiles as skeletons
  ([#414](https://github.com/weijen/agent-delivery-harness/pull/414),
  [`644c7fe`](https://github.com/weijen/agent-delivery-harness/commit/644c7fea9a19f690e5d3dec6919f7c94c5f03a41))

- **#384**: Remove residual era gate claims
  ([#414](https://github.com/weijen/agent-delivery-harness/pull/414),
  [`644c7fe`](https://github.com/weijen/agent-delivery-harness/commit/644c7fea9a19f690e5d3dec6919f7c94c5f03a41))

- **#408**: Retire journey docs as snapshots
  ([#413](https://github.com/weijen/agent-delivery-harness/pull/413),
  [`fb5f6f0`](https://github.com/weijen/agent-delivery-harness/commit/fb5f6f084a594d35b1f102e02eef78a92a3d0064))

### Features

- Move closeout analytics behind reporting
  ([#415](https://github.com/weijen/agent-delivery-harness/pull/415),
  [`05a408d`](https://github.com/weijen/agent-delivery-harness/commit/05a408dfe9f4d62c4b11cd64d483ebaf74e2cb57))

- **#381**: Move economics behind trace reporting
  ([#415](https://github.com/weijen/agent-delivery-harness/pull/415),
  [`05a408d`](https://github.com/weijen/agent-delivery-harness/commit/05a408dfe9f4d62c4b11cd64d483ebaf74e2cb57))

- **#381**: Narrow destructive closeout
  ([#415](https://github.com/weijen/agent-delivery-harness/pull/415),
  [`05a408d`](https://github.com/weijen/agent-delivery-harness/commit/05a408dfe9f4d62c4b11cd64d483ebaf74e2cb57))

### Refactoring

- **#381**: Delete dead finish log gate
  ([#415](https://github.com/weijen/agent-delivery-harness/pull/415),
  [`05a408d`](https://github.com/weijen/agent-delivery-harness/commit/05a408dfe9f4d62c4b11cd64d483ebaf74e2cb57))

### Testing

- **#382**: Remove obsolete report allowlists
  ([#412](https://github.com/weijen/agent-delivery-harness/pull/412),
  [`3077479`](https://github.com/weijen/agent-delivery-harness/commit/3077479ed137640de89529af2824fb598bd7ba32))


## v0.35.3 (2026-07-23)

### Bug Fixes

- **#380**: Align Python gate fixtures and CI signature
  ([`9cdac75`](https://github.com/weijen/agent-delivery-harness/commit/9cdac75f75917ed4486743cce09ceaac76b8fb7a))

- **#380**: Centralize Python profile gates
  ([`f63ed13`](https://github.com/weijen/agent-delivery-harness/commit/f63ed136d8982002ccc22783cf1e0ced83054503))

- **#380**: Preserve fatal ruff exit codes
  ([`73e2722`](https://github.com/weijen/agent-delivery-harness/commit/73e2722fe0933a7e0bb40ac26d67ce44bcf92981))

### Continuous Integration

- **#380**: Route Python gates through authority
  ([`f4ce70a`](https://github.com/weijen/agent-delivery-harness/commit/f4ce70ab5d97d6db0c77167525292a1fc54a1238))


## v0.35.2 (2026-07-23)

### Bug Fixes

- Fail closed on gate discovery errors
  ([#410](https://github.com/weijen/agent-delivery-harness/pull/410),
  [`3591970`](https://github.com/weijen/agent-delivery-harness/commit/3591970399e5adaf55f02ca7456688aa5888eac6))

- **#379**: Fail closed on diff discovery errors
  ([#410](https://github.com/weijen/agent-delivery-harness/pull/410),
  [`3591970`](https://github.com/weijen/agent-delivery-harness/commit/3591970399e5adaf55f02ca7456688aa5888eac6))

- **#379**: Make ci coverage detection tri-state
  ([#410](https://github.com/weijen/agent-delivery-harness/pull/410),
  [`3591970`](https://github.com/weijen/agent-delivery-harness/commit/3591970399e5adaf55f02ca7456688aa5888eac6))

- **#379**: Require secure trace scratch space
  ([#410](https://github.com/weijen/agent-delivery-harness/pull/410),
  [`3591970`](https://github.com/weijen/agent-delivery-harness/commit/3591970399e5adaf55f02ca7456688aa5888eac6))

- **#379**: Validate review gate issue context
  ([#410](https://github.com/weijen/agent-delivery-harness/pull/410),
  [`3591970`](https://github.com/weijen/agent-delivery-harness/commit/3591970399e5adaf55f02ca7456688aa5888eac6))

### Testing

- **#379**: Strengthen fail-closed gate coverage
  ([#410](https://github.com/weijen/agent-delivery-harness/pull/410),
  [`3591970`](https://github.com/weijen/agent-delivery-harness/commit/3591970399e5adaf55f02ca7456688aa5888eac6))


## v0.35.1 (2026-07-23)

### Bug Fixes

- Harden installer symlink writes
  ([#409](https://github.com/weijen/agent-delivery-harness/pull/409),
  [`fab26d5`](https://github.com/weijen/agent-delivery-harness/commit/fab26d5378d4df770362b2b9d84a4b007b3f8586))

- **#378**: Atomically replace installer assets
  ([#409](https://github.com/weijen/agent-delivery-harness/pull/409),
  [`fab26d5`](https://github.com/weijen/agent-delivery-harness/commit/fab26d5378d4df770362b2b9d84a4b007b3f8586))

- **#378**: Refuse symlinked installer parents
  ([#409](https://github.com/weijen/agent-delivery-harness/pull/409),
  [`fab26d5`](https://github.com/weijen/agent-delivery-harness/commit/fab26d5378d4df770362b2b9d84a4b007b3f8586))

- **#378**: Reject dangling installer targets
  ([#409](https://github.com/weijen/agent-delivery-harness/pull/409),
  [`fab26d5`](https://github.com/weijen/agent-delivery-harness/commit/fab26d5378d4df770362b2b9d84a4b007b3f8586))

- **#378**: Validate gitignore destination
  ([#409](https://github.com/weijen/agent-delivery-harness/pull/409),
  [`fab26d5`](https://github.com/weijen/agent-delivery-harness/commit/fab26d5378d4df770362b2b9d84a4b007b3f8586))

### Documentation

- **#394**: Align contract consumer claims
  ([`af47dff`](https://github.com/weijen/agent-delivery-harness/commit/af47dff6da1434d3d5fb4d7b886fbe5c601c3429))

### Refactoring

- **#394**: Declare contract evidence governance
  ([`9d27c03`](https://github.com/weijen/agent-delivery-harness/commit/9d27c0346d2cb7d0c770d7fef521bd0ac54e93aa))

- **#394**: Define four lifecycle gates
  ([`f5ba89c`](https://github.com/weijen/agent-delivery-harness/commit/f5ba89c6ccb3701c9720da20444cc964ca7c8b03))

- **#394**: Prune retired contract claims
  ([`8c9be88`](https://github.com/weijen/agent-delivery-harness/commit/8c9be882d97622ec5540572c866cf40267ef0e05))

- **#394**: Reanchor contract consumers
  ([`c126a38`](https://github.com/weijen/agent-delivery-harness/commit/c126a385a36bdc289c1964600141881a0acce038))

### Testing

- **#394**: Reanchor trace contract consumers
  ([`bd611df`](https://github.com/weijen/agent-delivery-harness/commit/bd611dfefeaad3e09dba1d4ff44b9b117f8ec484))


## v0.35.0 (2026-07-23)

### Bug Fixes

- **#388**: Distinguish repaired review findings
  ([`2b32fa7`](https://github.com/weijen/agent-delivery-harness/commit/2b32fa7010b9b446509d0358c22c6e589dc29bb4))

- **#388**: Read issue-scoped review markers
  ([`917d35e`](https://github.com/weijen/agent-delivery-harness/commit/917d35ed870638c06318f591f3b7fc46f9a64611))

### Features

- **#388**: Record repeated review findings
  ([`e820f90`](https://github.com/weijen/agent-delivery-harness/commit/e820f904ea58631050a8ae0950212ef1b3cd6827))


## v0.34.3 (2026-07-23)

### Bug Fixes

- **#398**: Isolate review approval markers
  ([#405](https://github.com/weijen/agent-delivery-harness/pull/405),
  [`ecddd9f`](https://github.com/weijen/agent-delivery-harness/commit/ecddd9f08dbf97b0dc9960d486ac8c1c26defe8e))


## v0.34.2 (2026-07-23)

### Bug Fixes

- Adopter portability — EMU accounts, identity sensor guard, ledger duplicate prune
  ([`5923e5c`](https://github.com/weijen/agent-delivery-harness/commit/5923e5cf9ce1d90d831771fa1102f700e9c5eb74))


## v0.34.1 (2026-07-23)

### Bug Fixes

- **#375**: Keep verdict sensor executable
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

### Refactoring

- **#375**: Consolidate trace consistency sensors
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

- **trace**: Consolidate sensor judgments
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

### Testing

- **#375**: Consolidate lifecycle trace sensors
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

- **#375**: Consolidate trace report sensors
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

- **#375**: Consolidate verdict semantics sensors
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

- **#375**: Make permission assertion portable
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))

- **#375**: Restore checker branch coverage
  ([#403](https://github.com/weijen/agent-delivery-harness/pull/403),
  [`9fb17e0`](https://github.com/weijen/agent-delivery-harness/commit/9fb17e09c7b5de24b336d0c5b185af7bf74112b6))


## v0.34.0 (2026-07-23)

### Documentation

- **#399**: Define sandbox scratch directory
  ([`ce24547`](https://github.com/weijen/agent-delivery-harness/commit/ce24547e3c1a392d25caaa4ef97331901f0c75fb))

- **#400**: Require oversized issue split proposal
  ([`e7c9bea`](https://github.com/weijen/agent-delivery-harness/commit/e7c9bea5bf21c31334ead6e0fd16abd12b54ba92))

### Features

- **#400**: Warn on oversized feature lists
  ([`3e4188f`](https://github.com/weijen/agent-delivery-harness/commit/3e4188f2c7d352bcec40893d305a88c23e258a7a))


## v0.33.0 (2026-07-23)

### Bug Fixes

- **#370**: Align lifecycle authority
  ([`286e329`](https://github.com/weijen/agent-delivery-harness/commit/286e329243ef209151c99d46318cca56d0b1b953))

- **#370**: Bound native economics at closeout
  ([`8266535`](https://github.com/weijen/agent-delivery-harness/commit/8266535a213648c05b81b0ece9ff115f10a93732))

- **#370**: Preserve legacy economics fallback
  ([`f8e9f22`](https://github.com/weijen/agent-delivery-harness/commit/f8e9f22777bf920fd1430594ffb14b7dcf65adda))

- **#370**: Report consolidated finish economics
  ([`b1d72c1`](https://github.com/weijen/agent-delivery-harness/commit/b1d72c1fc2dc96801f8d78e024d68174effb0146))

### Documentation

- **#370**: Align economics reporting authority
  ([`d8a9174`](https://github.com/weijen/agent-delivery-harness/commit/d8a9174d195e364c9e47eb67a62d4233205c05ba))

- **#370**: Align reduced lifecycle contracts
  ([`63163dc`](https://github.com/weijen/agent-delivery-harness/commit/63163dc75a1ed77b600dd1ef197a34e7bedd9c68))

### Features

- **#370**: Collapse lifecycle child spans
  ([`0b7fd94`](https://github.com/weijen/agent-delivery-harness/commit/0b7fd9465c68a88299e6dd080d3d83fce32fd6d6))

- **#370**: Retire feature start enforcement
  ([`32da382`](https://github.com/weijen/agent-delivery-harness/commit/32da382b29faec883a72d8746653995c60bafa07))

- **#370**: Skip post-rebase gate on patch carry
  ([`a0afaf9`](https://github.com/weijen/agent-delivery-harness/commit/a0afaf999b509e2f46624e714c00685a7c30646c))

### Testing

- **#370**: Preserve carry gate instrumentation
  ([`6a657ab`](https://github.com/weijen/agent-delivery-harness/commit/6a657ab9b59643b9eb890b059694234b609ccac6))

- **#376**: Consolidate finish closeout sensors
  ([`92503b6`](https://github.com/weijen/agent-delivery-harness/commit/92503b6a18cb256ba24208c9fe51b5f6392fd12d))

- **#376**: Preserve progress symlink defenses
  ([`6925dbb`](https://github.com/weijen/agent-delivery-harness/commit/6925dbb51dafda6d848f0d328154f1c6ed9d269a))

- **#376**: Retain closeout security assertions
  ([`c3d5c5f`](https://github.com/weijen/agent-delivery-harness/commit/c3d5c5fbf433a4024f1a5776268442a80ab5e072))


## v0.32.8 (2026-07-23)

### Bug Fixes

- **#374**: Retain legacy installer tombstone
  ([`f533b89`](https://github.com/weijen/agent-delivery-harness/commit/f533b8903550fcb41507f5e817e5896d3a508b97))

### Chores

- **#374**: Keep issue progress local
  ([`6276f9c`](https://github.com/weijen/agent-delivery-harness/commit/6276f9c40643f1d0208ad361ebcbdda1a0fce1fc))

- **#374**: Regenerate tombstones after rebase
  ([`39a8dfc`](https://github.com/weijen/agent-delivery-harness/commit/39a8dfc81fdbcff0b12e1bf29a9b6a98bdcdfeb1))

### Testing

- **#374**: Consolidate CI coverage sensors
  ([`ef1ee8c`](https://github.com/weijen/agent-delivery-harness/commit/ef1ee8c20bf658a4467a6c09a69799c426ac981c))

- **#374**: Consolidate Copilot log sensors
  ([`4e42b37`](https://github.com/weijen/agent-delivery-harness/commit/4e42b37e61b03480069aa88600cb289555939808))

- **#374**: Consolidate create PR sensors
  ([`de066cc`](https://github.com/weijen/agent-delivery-harness/commit/de066cc93f562a043d9569d5ae1e5928be65ab50))

- **#374**: Consolidate economics unit sensors
  ([`222d0f6`](https://github.com/weijen/agent-delivery-harness/commit/222d0f60cdcf4563ae6d98ac225e69214b137a75))

- **#374**: Consolidate eval manifest sensors
  ([`7325c58`](https://github.com/weijen/agent-delivery-harness/commit/7325c58949a71659a7d70afc5bfc5fd5ca1bc2f4))

- **#374**: Consolidate feature list sensors
  ([`9c97cfa`](https://github.com/weijen/agent-delivery-harness/commit/9c97cfa6307c735a69b49e85647e2d017209c1ac))

- **#374**: Consolidate frontmatter sensors
  ([`13fb32b`](https://github.com/weijen/agent-delivery-harness/commit/13fb32b8ac36ca4ba20e820d47e2ebddc2bde77b))

- **#374**: Consolidate identity sensors
  ([`3bf7be2`](https://github.com/weijen/agent-delivery-harness/commit/3bf7be2ad6443ef6ed5f08bac15a3565df301c71))

- **#374**: Consolidate init sensors
  ([`a0b5855`](https://github.com/weijen/agent-delivery-harness/commit/a0b5855aa2c843f3a97712795afe7fd185faa499))

- **#374**: Consolidate install adopter sensors
  ([`0b2541d`](https://github.com/weijen/agent-delivery-harness/commit/0b2541d7e0b1a5655b37be0f538590658c834fc8))

- **#374**: Consolidate install update sensors
  ([`2524d56`](https://github.com/weijen/agent-delivery-harness/commit/2524d5696d72cf60c5dd2aeb332e6254afe12fa7))

- **#374**: Consolidate L0 gate sensors
  ([`cc0792e`](https://github.com/weijen/agent-delivery-harness/commit/cc0792e785714d20869055875b7ac177f6650429))

- **#374**: Consolidate log completeness sensors
  ([`f4e9911`](https://github.com/weijen/agent-delivery-harness/commit/f4e99111554cfbda9639237ce5e8fe33f0659999))

- **#374**: Consolidate log handback sensors
  ([`fb15205`](https://github.com/weijen/agent-delivery-harness/commit/fb15205b4fa8f38b5bf578f42a65adfa28090c20))

- **#374**: Consolidate merge PR sensors
  ([`57f98e3`](https://github.com/weijen/agent-delivery-harness/commit/57f98e3ce2175c8e8565747307234aeb26728051))

- **#374**: Consolidate release sensors
  ([`b4adb3b`](https://github.com/weijen/agent-delivery-harness/commit/b4adb3b9881f7fb04fd66bffc7f7f5d3cebab9d3))

- **#374**: Consolidate review gate sensors
  ([`13d8f6e`](https://github.com/weijen/agent-delivery-harness/commit/13d8f6ef156c2d0c2ead06e10d62fb5ae6dd8bf0))

- **#374**: Consolidate reviewer contract sensors
  ([`d0a8af7`](https://github.com/weijen/agent-delivery-harness/commit/d0a8af7addc84ab03440914626cc4ecd19602785))

- **#374**: Consolidate run eval sensors
  ([`8a7fb6d`](https://github.com/weijen/agent-delivery-harness/commit/8a7fb6d235627f0e4dc05a0acaaacfe9ccfa32ae))

- **#374**: Consolidate single-home drift sensors
  ([`dc8eca6`](https://github.com/weijen/agent-delivery-harness/commit/dc8eca642ae1f70aa714a58131ed2942f1533ea4))

- **#374**: Consolidate start issue sensors
  ([`797eab9`](https://github.com/weijen/agent-delivery-harness/commit/797eab921a0ba2169631967ddb807891494f44aa))

- **#374**: Consolidate trace library sensors
  ([`18d87ca`](https://github.com/weijen/agent-delivery-harness/commit/18d87cabcbf4140ddebacaf5d066ea1cf4b807d1))

- **#374**: Consolidate trace schema sensors
  ([`fd86090`](https://github.com/weijen/agent-delivery-harness/commit/fd86090c496e9bc42b4c9b394f67f1361cbeadb8))

- **#374**: Slim approval carry sensors
  ([`715f964`](https://github.com/weijen/agent-delivery-harness/commit/715f9644cf7abb1ffc266aafaabe833f751a14fa))


## v0.32.7 (2026-07-23)

### Bug Fixes

- **#371**: Bind reviewer GitHub identity
  ([#392](https://github.com/weijen/agent-delivery-harness/pull/392),
  [`dc48152`](https://github.com/weijen/agent-delivery-harness/commit/dc481522e90028e3a2e4eee309a8d75effb3afe2))

- **#371**: Preserve doctrine across compaction
  ([#392](https://github.com/weijen/agent-delivery-harness/pull/392),
  [`dc48152`](https://github.com/weijen/agent-delivery-harness/commit/dc481522e90028e3a2e4eee309a8d75effb3afe2))

- **#371**: Re-anchor doctrine after compaction
  ([#392](https://github.com/weijen/agent-delivery-harness/pull/392),
  [`dc48152`](https://github.com/weijen/agent-delivery-harness/commit/dc481522e90028e3a2e4eee309a8d75effb3afe2))

### Testing

- **#371**: Require explicit identity prohibition
  ([#392](https://github.com/weijen/agent-delivery-harness/pull/392),
  [`dc48152`](https://github.com/weijen/agent-delivery-harness/commit/dc481522e90028e3a2e4eee309a8d75effb3afe2))


## v0.32.6 (2026-07-23)

### Bug Fixes

- **#368**: Close sensor claim parser bypasses
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

- **#368**: Enforce HEAD-bound sensor evidence
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

- **#368**: Enforce sensor claim integrity
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

- **#368**: Finalize sensor claim validation
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

- **#368**: Isolate canonical summary matching
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

- **#368**: Save HEAD-bound gate summaries
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

### Testing

- **#368**: Prove saved summary reads are inert
  ([#391](https://github.com/weijen/agent-delivery-harness/pull/391),
  [`4a2b6af`](https://github.com/weijen/agent-delivery-harness/commit/4a2b6af7be5d949daf6306ae0b7e83960c4edb25))

- **#373**: Add shared fixture helper
  ([`1a5a539`](https://github.com/weijen/agent-delivery-harness/commit/1a5a5390a1a0476a14818fb3b3bb680b101e4255))

- **#373**: Migrate sensors to shared fixtures
  ([`9c7e78c`](https://github.com/weijen/agent-delivery-harness/commit/9c7e78c58a8b8fcc7be6361a9710514b844e183d))


## v0.32.5 (2026-07-23)

### Bug Fixes

- Pin ShellCheck and warn on local version drift
  ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))

- **#369**: Keep ShellCheck probes advisory
  ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))

- **#369**: Pin ShellCheck in CI ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))

- **#369**: Warn on ShellCheck version drift
  ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))

### Testing

- **#369**: Cover missing ShellCheck warning
  ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))

- **#369**: Isolate missing ShellCheck fixture
  ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))

- **#369**: Preserve ShellCheck pin coverage
  ([#389](https://github.com/weijen/agent-delivery-harness/pull/389),
  [`d1fb049`](https://github.com/weijen/agent-delivery-harness/commit/d1fb049b30f906a9cae0fb419feb6884161a2954))


## v0.32.4 (2026-07-23)

### Bug Fixes

- **#372**: Keep dynamic sources lintable
  ([`070aa8f`](https://github.com/weijen/agent-delivery-harness/commit/070aa8faf92ca56b8aa07a3e209f17ace2f8863f))

### Testing

- **#372**: Cut obsolete sensor portfolio
  ([`55c01b0`](https://github.com/weijen/agent-delivery-harness/commit/55c01b0d94936d58ae73617f7b8abf3b992808ee))


## v0.32.3 (2026-07-23)

### Bug Fixes

- Identity binding is machine-local — placeholder refusal, committed-file warning, adopter gitignore
  ([`eb9ad29`](https://github.com/weijen/agent-delivery-harness/commit/eb9ad292d3ca8ebf5017d66986486332e41e8613))

- Main-red hotfix — trace-schema gitignore leg goes behavioral
  ([`e904d47`](https://github.com/weijen/agent-delivery-harness/commit/e904d471bae252308aaeca6db80c6a2a8f9a1343))

### Chores

- Ignore root .copilot-test-tmp/ (only the logs/ variant was covered)
  ([`6aafb80`](https://github.com/weijen/agent-delivery-harness/commit/6aafb801d23ef73b07e2015b8295aec5b29bcc55))


## v0.32.2 (2026-07-23)

### Bug Fixes

- Ignore ALL local agent state — enumerated subdirs kept leaking
  ([`b640efd`](https://github.com/weijen/agent-delivery-harness/commit/b640efda42b0b396ea779361a560a5d51188875b))


## v0.32.1 (2026-07-23)

### Bug Fixes

- **#361**: Keep issue worktrees inside repositories
  ([#367](https://github.com/weijen/agent-delivery-harness/pull/367),
  [`f74f1c0`](https://github.com/weijen/agent-delivery-harness/commit/f74f1c0e19e63fc58eee7412c4f23c429ed3047e))


## v0.32.0 (2026-07-22)

### Bug Fixes

- **#314**: Make installer guards explicit
  ([#366](https://github.com/weijen/agent-delivery-harness/pull/366),
  [`d389562`](https://github.com/weijen/agent-delivery-harness/commit/d389562c79b0936cf7a8afc1c53ffafb3326ed2b))

### Features

- Preserve adopter installer customizations
  ([#366](https://github.com/weijen/agent-delivery-harness/pull/366),
  [`d389562`](https://github.com/weijen/agent-delivery-harness/commit/d389562c79b0936cf7a8afc1c53ffafb3326ed2b))

- **#314**: Preserve adopter installer customizations
  ([#366](https://github.com/weijen/agent-delivery-harness/pull/366),
  [`d389562`](https://github.com/weijen/agent-delivery-harness/commit/d389562c79b0936cf7a8afc1c53ffafb3326ed2b))


## v0.31.0 (2026-07-22)

### Bug Fixes

- **#348**: Pass identity root explicitly
  ([#365](https://github.com/weijen/agent-delivery-harness/pull/365),
  [`fb1c387`](https://github.com/weijen/agent-delivery-harness/commit/fb1c3876310f52448df8096bda8eb68b42685cb3))

### Features

- Bind GitHub identity per repository
  ([#365](https://github.com/weijen/agent-delivery-harness/pull/365),
  [`fb1c387`](https://github.com/weijen/agent-delivery-harness/commit/fb1c3876310f52448df8096bda8eb68b42685cb3))

- **#348**: Bind GitHub identity per repository
  ([#365](https://github.com/weijen/agent-delivery-harness/pull/365),
  [`fb1c387`](https://github.com/weijen/agent-delivery-harness/commit/fb1c3876310f52448df8096bda8eb68b42685cb3))


## v0.30.0 (2026-07-22)

### Documentation

- **#312**: Keep retired progress archive frozen
  ([`fa999ef`](https://github.com/weijen/agent-delivery-harness/commit/fa999ef9bf146ed69cfe19d5901d8cee51205d5b))

### Features

- **#312**: Add adopter-safe installer profile
  ([`1ac7261`](https://github.com/weijen/agent-delivery-harness/commit/1ac72614b9b872346d29a82855038fd8f31cc2ba))

- **#312**: Classify harness development sensors
  ([`3aeacbc`](https://github.com/weijen/agent-delivery-harness/commit/3aeacbcc2928a4f72765c2c813405acb40e41d25))

- **#312**: Prove adopter sensor profile is neutral
  ([`616691a`](https://github.com/weijen/agent-delivery-harness/commit/616691a2cbf4879f0d0fe15b6959e7024f85dbc3))

### Testing

- **#312**: Cover explicit dev-sensor removal
  ([`312aa24`](https://github.com/weijen/agent-delivery-harness/commit/312aa248ba48849837b53a94d104b8fda98eb974))


## v0.29.0 (2026-07-22)

### Features

- Docs-only approval carry + retire docs/PROGRESS.md and its status-doc gate
  ([`85a9c5b`](https://github.com/weijen/agent-delivery-harness/commit/85a9c5bc11aeaf3ce87281f89275944701348e0f))

- Reviewer trusts recorded gate evidence; docs-only carry sensor
  ([`043f9c1`](https://github.com/weijen/agent-delivery-harness/commit/043f9c1a79640253b9d8a95e8b87951241ca3872))

### Testing

- Retarget gate sensors to status-doc retirement and docs-only carry
  ([`be5cf5e`](https://github.com/weijen/agent-delivery-harness/commit/be5cf5e0079d26370ae0aee8003fb621809dd8d3))


## v0.28.0 (2026-07-22)

### Bug Fixes

- **#313**: Avoid shellcheck boolean ambiguity
  ([`47b041e`](https://github.com/weijen/agent-delivery-harness/commit/47b041ebbe5a583d237f501f0e6ea7d9dc5cfac8))

- **#313**: Support shallow history in tombstone sensor
  ([`eb068e9`](https://github.com/weijen/agent-delivery-harness/commit/eb068e9af5f4db31f06f7205ff13157a2ff6465d))

### Documentation

- **#313**: Record retired asset pruning
  ([`252b26e`](https://github.com/weijen/agent-delivery-harness/commit/252b26e4df007914e557267e0a5fd2b1c5c404de))

### Features

- **#313**: Prune modified assets on explicit update
  ([`da7b12f`](https://github.com/weijen/agent-delivery-harness/commit/da7b12f2621a2370e7fef8dbe3e3edf39b0c8776))

- **#313**: Safely prune retired harness assets
  ([`c8ecb2d`](https://github.com/weijen/agent-delivery-harness/commit/c8ecb2dc97937d2b6181f98137f94d2da18cb5b7))

- **#313**: Track retired harness assets
  ([`fd5d6f1`](https://github.com/weijen/agent-delivery-harness/commit/fd5d6f154965c6b296fa51867f6551468ec88e7a))


## v0.27.4 (2026-07-22)

### Bug Fixes

- Symlink guard falsely refused on Linux — never mutate the logical path
  ([`4c90977`](https://github.com/weijen/agent-delivery-harness/commit/4c909770cfc49851798ad7711aac956a202bf542))


## v0.27.3 (2026-07-22)

### Bug Fixes

- **#352**: Merge-pr local cleanup uses safe branch delete only
  ([`368eb47`](https://github.com/weijen/agent-delivery-harness/commit/368eb47c94ff8c40516e3e4656443d658f7181db))

### Documentation

- **#352**: Align escalation/durable-lesson doctrine with the #327 sensor contract
  ([`1fab790`](https://github.com/weijen/agent-delivery-harness/commit/1fab790bf2464da78b9d12ff21acff9b9194f976))

### Refactoring

- **#334**: Retire red-first/teeth evidence gating — keep TDD, review owns test quality
  ([`10c271f`](https://github.com/weijen/agent-delivery-harness/commit/10c271f77391c5ff818a1169bfcc15964ef51a51))

- **#352**: Absorb #335 remainder — retire copilot capture hook, claude-code hook to optional
  ([`785d952`](https://github.com/weijen/agent-delivery-harness/commit/785d95245ecf0b1d3b6dc0e1586d62cbefc646a8))

- **#352**: Retire role choreography — one agent, one reviewer, four gates
  ([`3d1d8fc`](https://github.com/weijen/agent-delivery-harness/commit/3d1d8fc6af21adb4e8acc575af0736db0a487037))

- **#352**: Sync harness contract and doctrine anchors to the skeleton
  ([`eecad32`](https://github.com/weijen/agent-delivery-harness/commit/eecad3218a19b3636c9155a5b9597b1c841c4482))

### Testing

- **#334**: Retarget economics line and waiver-kind docs
  ([`77769cd`](https://github.com/weijen/agent-delivery-harness/commit/77769cde878410727978c60bdaae805a57d74264))

- **#336**: Remove role-choreography and prose-pinning meta sensors with their subjects
  ([`9b6a52a`](https://github.com/weijen/agent-delivery-harness/commit/9b6a52aae31e0cbf86f1ee7a00af486c0d4ee15d))

- **#336**: Retarget surviving sensors to the skeleton contract
  ([`0563938`](https://github.com/weijen/agent-delivery-harness/commit/056393804f98460240254bb645fd50665c985116))


## v0.27.2 (2026-07-22)

### Bug Fixes

- **#333**: Remove trace_log calls inside the lifecycle trap
  ([`ba847b3`](https://github.com/weijen/agent-delivery-harness/commit/ba847b3c291811d26c1d335e72a239ef28a494f6))

### Chores

- **#335**: Drop generated lockfile delta
  ([`f2b95ee`](https://github.com/weijen/agent-delivery-harness/commit/f2b95ee29abf80f43f66465508648c2115fa53ad))

### Refactoring

- **#333**: Retire the log.jsonl detail stream
  ([`93b6942`](https://github.com/weijen/agent-delivery-harness/commit/93b6942d4b81958cfe5784d9ff0d5a6d78acb8fa))

- **#335**: Fold cross-run trace report
  ([`ddb58c4`](https://github.com/weijen/agent-delivery-harness/commit/ddb58c4c9432df200cb9bed82a85019c275393dd))

- **#335**: Fold trace validation gate
  ([`1c996ef`](https://github.com/weijen/agent-delivery-harness/commit/1c996ef84d84746f8d01e7fc4bc2e142a8bec23d))

### Testing

- **#333**: Remove log.jsonl sensors with their subject
  ([`29fab35`](https://github.com/weijen/agent-delivery-harness/commit/29fab356e249c13d7c33b322665eab085b42c032))

- **#333**: Retire trace_log sensor family; retarget archived log-schema links
  ([`e1fb9cd`](https://github.com/weijen/agent-delivery-harness/commit/e1fb9cd2c7ef610b711dc9465d62a77821f03bbe))

- **#335**: Add consolidated trace sensor
  ([`9d88876`](https://github.com/weijen/agent-delivery-harness/commit/9d88876566ffd999e56dafd2ca9ce345755c8496))

- **#335**: Drop retired trace-scorecard schema from archive keep-list
  ([`3f5592a`](https://github.com/weijen/agent-delivery-harness/commit/3f5592abbff8e9ec5fb0ba0909c4a9ae1adfcca8))


## v0.27.1 (2026-07-22)

### Bug Fixes

- Convert SC2015 patterns in render-action-log sensor
  ([`33a8ca3`](https://github.com/weijen/agent-delivery-harness/commit/33a8ca37e67a670c327c43a5c1da0025dede93cb))

### Documentation

- **#86**: Boundary-gates research — evidence predicates over trace.jsonl
  ([`5a9bec3`](https://github.com/weijen/agent-delivery-harness/commit/5a9bec3bb4dfec8827ba474a26568a6f1fa9f759))


## v0.27.0 (2026-07-22)

### Documentation

- **#332**: Record single-source trace delivery
  ([`9a5837e`](https://github.com/weijen/agent-delivery-harness/commit/9a5837e2808f5963a569876093ebb51b54375d66))

### Features

- **#332**: Render action log from trace
  ([`774854e`](https://github.com/weijen/agent-delivery-harness/commit/774854e3c56054608c7811159c3a43fc5e4252f3))

### Refactoring

- **#332**: Consolidate action log sensor
  ([`e46337d`](https://github.com/weijen/agent-delivery-harness/commit/e46337d451c0ac12e385e7ab62859f25b42840f6))

- **#332**: Make handbacks trace-only
  ([`97c7e16`](https://github.com/weijen/agent-delivery-harness/commit/97c7e1640464a30a9da127e6510d4454a4731954))

- **#332**: Retire action log reconciliation
  ([`8259602`](https://github.com/weijen/agent-delivery-harness/commit/82596028a6079636338d86e51b105d4496b14627))


## v0.26.0 (2026-07-22)

### Features

- **#350**: Review diet — five quality skills run only in audit-sweep
  ([`15e37d4`](https://github.com/weijen/agent-delivery-harness/commit/15e37d4a0d8bafc51470ee22ac1ec8f8a1f8e978))


## v0.25.0 (2026-07-22)

### Documentation

- **#337**: Archive dormant evaluation plans
  ([`0e26d4d`](https://github.com/weijen/agent-delivery-harness/commit/0e26d4defdcaf45dbb5d4805174e2141c056a298))

- **#337**: Record evaluation archive delivery
  ([`fa9eaac`](https://github.com/weijen/agent-delivery-harness/commit/fa9eaacb19a94b64d95f3335e567e9341124cc43))

### Features

- **#347**: Tiered sensor runner — green is scoped by construction, full only at gates
  ([`049d80f`](https://github.com/weijen/agent-delivery-harness/commit/049d80fc01338a8b9a9d3dae33c9543eeeeb319f))

### Testing

- **#337**: Audit archived evaluation contracts
  ([`66ef8c1`](https://github.com/weijen/agent-delivery-harness/commit/66ef8c1bb2469098ec07722b7b2897f4dfedd5e7))

- **#337**: Block live archive references
  ([`b88af8e`](https://github.com/weijen/agent-delivery-harness/commit/b88af8ef64959353854cabbe408f57c603774fcc))

- **#337**: Drop retired installed sensor
  ([`b45bef7`](https://github.com/weijen/agent-delivery-harness/commit/b45bef72e081b2bc9558f21bf6ca99db1eb48789))

- **#337**: Retire archived content gates
  ([`e918e74`](https://github.com/weijen/agent-delivery-harness/commit/e918e74e25125bef5577a1f3405be40e59682293))


## v0.24.1 (2026-07-22)

### Bug Fixes

- Complete installer runtime assets
  ([#345](https://github.com/weijen/agent-delivery-harness/pull/345),
  [`15af67c`](https://github.com/weijen/agent-delivery-harness/commit/15af67c2751dfb929acd117d052fb253013da379))

- **#311**: Complete installer runtime assets
  ([#345](https://github.com/weijen/agent-delivery-harness/pull/345),
  [`15af67c`](https://github.com/weijen/agent-delivery-harness/commit/15af67c2751dfb929acd117d052fb253013da379))

### Documentation

- **#311**: Record installer closure
  ([#345](https://github.com/weijen/agent-delivery-harness/pull/345),
  [`15af67c`](https://github.com/weijen/agent-delivery-harness/commit/15af67c2751dfb929acd117d052fb253013da379))


## v0.24.0 (2026-07-22)

### Features

- **#343**: Register sensor_scope/sensor_count in the trace contract
  ([`1a1b75c`](https://github.com/weijen/agent-delivery-harness/commit/1a1b75cd818e2ace5318543900de53152a4aab68))

- **#343**: Tiered sensor execution — scoped GREEN runs, full suite pre-review/pre-PR
  ([`7b41279`](https://github.com/weijen/agent-delivery-harness/commit/7b412793160f9a174a0b3b2a28e2497c307152ef))


## v0.23.2 (2026-07-22)

### Bug Fixes

- **#329**: Group SC2015 test assertion for shellcheck 0.11.0+
  ([`de02d29`](https://github.com/weijen/agent-delivery-harness/commit/de02d29262e6daee950ab9aea2a92ca79acea077))

- **#329**: Harden closeout local writes
  ([`d068156`](https://github.com/weijen/agent-delivery-harness/commit/d068156cbd4e495417061587e613266f5c166d13))

- **#329**: Join native run economics
  ([`e3ceddd`](https://github.com/weijen/agent-delivery-harness/commit/e3cedddf53459a1b9681449eeddfe0f83d9bca9b))

- **#329**: Regenerate final trace summary
  ([`77535d7`](https://github.com/weijen/agent-delivery-harness/commit/77535d758dcdc6863588fff4bcd25de9f40becf2))

### Testing

- **#329**: Group economics shellcheck assertion
  ([`6d1c3ba`](https://github.com/weijen/agent-delivery-harness/commit/6d1c3bacca5c4ce524336f013398454c2190851b))

- **#329**: Isolate native economics fixtures
  ([`f67a5b1`](https://github.com/weijen/agent-delivery-harness/commit/f67a5b133bbc0054f383e224867a594a9695bd6a))


## v0.23.1 (2026-07-22)

### Bug Fixes

- **#330**: Preserve legacy fail traces
  ([`3352220`](https://github.com/weijen/agent-delivery-harness/commit/3352220bd3d162ad81c9f1b602452fac3aa322cf))


## v0.23.0 (2026-07-22)

### Bug Fixes

- **#310**: Fail closed on unresolved main marker
  ([`0d7eca2`](https://github.com/weijen/agent-delivery-harness/commit/0d7eca2486eb7db7a163c9b2d3e98bdd00478644))

- **#310**: Update both worktree and main-root markers on linked-worktree carry
  ([`4e2db48`](https://github.com/weijen/agent-delivery-harness/commit/4e2db48d01a16457d0b51aa7d096ca94a61316a2))

### Documentation

- **#310**: Record approval carry delivery
  ([`4af9198`](https://github.com/weijen/agent-delivery-harness/commit/4af9198740d1e6289e26ca68ac07c6107687a09d))

### Features

- **#310**: Carry review across stable rebases
  ([`6b95dd0`](https://github.com/weijen/agent-delivery-harness/commit/6b95dd097d329a8d39874b448f100190b2d4d567))

- **#310**: Store stable review patch identity
  ([`f7e1ecd`](https://github.com/weijen/agent-delivery-harness/commit/f7e1ecd5a73b5f7b7be487fa6c2a889513614c86))


## v0.22.0 (2026-07-21)

### Bug Fixes

- **#326**: Group fallback assertions for shellcheck
  ([`7d77c1d`](https://github.com/weijen/agent-delivery-harness/commit/7d77c1d0ff81b1f0d03d0f6029a76d4aeb503283))

- **#326**: Support ruleset force rejections
  ([`378dafc`](https://github.com/weijen/agent-delivery-harness/commit/378dafc9452882415b310f663b2d6f4ae9bceb75))

### Documentation

- **#326**: Define create-pr push contract
  ([`5114597`](https://github.com/weijen/agent-delivery-harness/commit/5114597271cc3ee143ecf652a03c61a71be945bd))

- **#326**: Record non-rewriting PR sync
  ([`aed8f68`](https://github.com/weijen/agent-delivery-harness/commit/aed8f68f6c68c8803457ad62db2344e0cd9e65d2))

### Features

- **#326**: Add non-rewriting PR sync mode
  ([`0ca7d2a`](https://github.com/weijen/agent-delivery-harness/commit/0ca7d2a9ba111e36ab6ebe24db75399c5cc9ea4c))

- **#326**: Recover from blocked force pushes
  ([`dc7a1ae`](https://github.com/weijen/agent-delivery-harness/commit/dc7a1aeb3a4b97014ced74f3f8b68e6e5ffc60e5))


## v0.21.1 (2026-07-21)

### Bug Fixes

- Require authoritative merge evidence
  ([#338](https://github.com/weijen/agent-delivery-harness/pull/338),
  [`17561ac`](https://github.com/weijen/agent-delivery-harness/commit/17561acf9d45ebddd933ab633a7f8e9ae3fa733f))

- **#328**: Make create-pr help side-effect free
  ([#338](https://github.com/weijen/agent-delivery-harness/pull/338),
  [`17561ac`](https://github.com/weijen/agent-delivery-harness/commit/17561acf9d45ebddd933ab633a7f8e9ae3fa733f))

- **#328**: Make merge-pr help side-effect free
  ([#338](https://github.com/weijen/agent-delivery-harness/pull/338),
  [`17561ac`](https://github.com/weijen/agent-delivery-harness/commit/17561acf9d45ebddd933ab633a7f8e9ae3fa733f))

- **#328**: Require merge evidence at closeout
  ([#338](https://github.com/weijen/agent-delivery-harness/pull/338),
  [`17561ac`](https://github.com/weijen/agent-delivery-harness/commit/17561acf9d45ebddd933ab633a7f8e9ae3fa733f))

- **#328**: Verify merge state before success
  ([#338](https://github.com/weijen/agent-delivery-harness/pull/338),
  [`17561ac`](https://github.com/weijen/agent-delivery-harness/commit/17561acf9d45ebddd933ab633a7f8e9ae3fa733f))

### Documentation

- **#328**: Record lifecycle merge hardening
  ([#338](https://github.com/weijen/agent-delivery-harness/pull/338),
  [`17561ac`](https://github.com/weijen/agent-delivery-harness/commit/17561acf9d45ebddd933ab633a7f8e9ae3fa733f))


## v0.21.0 (2026-07-21)

### Bug Fixes

- **#317**: Close provenance route matrix
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Persist transitioned class fixes
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Require generator failure classes
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Require research provenance
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Support jq 1.6 binding precedence
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

### Documentation

- **#317**: Record research escalation delivery
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

### Features

- Escalate repeated generator failure classes
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Bound generator research
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Measure same-class repeats
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Persist generator class fixes
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Record research provenance
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

- **#317**: Stop repeated point fixes
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))

### Testing

- **#317**: Expand provenance route matrix
  ([#327](https://github.com/weijen/agent-delivery-harness/pull/327),
  [`2e7649e`](https://github.com/weijen/agent-delivery-harness/commit/2e7649e4e298f75a5ce1f8a8db3f88519a76ae72))


## v0.20.1 (2026-07-21)

### Bug Fixes

- Sync Copilot adapter with native records
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

### Documentation

- **#319**: Add CLI cost review recipes
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

- **#319**: Document safe subagent permissions
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

- **#319**: Enumerate Copilot record surfaces
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

- **#319**: Record Copilot adapter delivery
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

- **#319**: Version-pin Copilot token metrics
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

### Testing

- **#319**: Cross-check Copilot record contracts
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

- **#319**: Follow token metrics heading rename
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))

- **#319**: Satisfy newer ShellCheck indexing
  ([#325](https://github.com/weijen/agent-delivery-harness/pull/325),
  [`aeec4fa`](https://github.com/weijen/agent-delivery-harness/commit/aeec4fa7bcc5452f7f18913076caaaecbe6500d7))


## v0.20.0 (2026-07-21)

### Bug Fixes

- Make review failures attributable and actionable
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

### Documentation

- **#318**: Record review trace delivery
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

### Features

- **#318**: Enforce review trace coherence
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Gate rejects on actionable evidence
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Pin repair verdict scope
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Require attributed review failures
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Track review findings across events
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

### Testing

- **#318**: Group actionability prerequisites
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Group attribution prerequisites
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Group integration prerequisites
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Group repair scope prerequisites
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Isolate attribution fixture git config
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Isolate identity fixture git config
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))

- **#318**: Isolate repair fixture git config
  ([#324](https://github.com/weijen/agent-delivery-harness/pull/324),
  [`05477a1`](https://github.com/weijen/agent-delivery-harness/commit/05477a1093ecdf59aea5a6ba8da281ce5272af23))


## v0.19.0 (2026-07-20)

### Bug Fixes

- Finalize closeout records and delivery economics
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

- **#320**: Count logical review events
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

### Features

- **#320**: Finalize closeout conclusion
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

- **#320**: Finalize closeout records
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

- **#320**: Report active delivery time
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

### Refactoring

- **#320**: Extract closeout orchestration
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

### Testing

- Bound init gate sensor runtime ([#322](https://github.com/weijen/agent-delivery-harness/pull/322),
  [`fa446e6`](https://github.com/weijen/agent-delivery-harness/commit/fa446e651484735374dcdf500bd576c9db90d9e7))

- **#315**: Bound init gate sensor
  ([#322](https://github.com/weijen/agent-delivery-harness/pull/322),
  [`fa446e6`](https://github.com/weijen/agent-delivery-harness/commit/fa446e651484735374dcdf500bd576c9db90d9e7))

- **#315**: Isolate init gate controls
  ([#322](https://github.com/weijen/agent-delivery-harness/pull/322),
  [`fa446e6`](https://github.com/weijen/agent-delivery-harness/commit/fa446e651484735374dcdf500bd576c9db90d9e7))

- **#320**: Align lifecycle fixtures with closeout
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))

- **#320**: Verify composed closeout ordering
  ([#323](https://github.com/weijen/agent-delivery-harness/pull/323),
  [`7c85863`](https://github.com/weijen/agent-delivery-harness/commit/7c858635bfbdd5e8d77f4e698aa299472323c832))


## v0.18.1 (2026-07-20)

### Bug Fixes

- **#316**: Prevent trace-tools debris
  ([#321](https://github.com/weijen/agent-delivery-harness/pull/321),
  [`81f0819`](https://github.com/weijen/agent-delivery-harness/commit/81f0819a6604618e0f3acbbf21453c16c49f5539))


## v0.18.0 (2026-07-18)

### Bug Fixes

- **#305**: Reconcile launch-topology doctrine and retire seeding contract
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))

### Documentation

- **#305**: Finalize PROGRESS delivery entry and sensor count
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))

### Features

- **#305**: Document the capture kept/retired boundary and Phase-2 gate
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))

- **#305**: Mark runtime capture deprecated in adapter docs
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))

- **#305**: Rescope dark_run to a semantic-spine completeness check
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))

- **#305**: Retire the runtime capture layer (Phase 1), keep the semantic spine
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))

- **#305**: Stop seeding the runtime hook config into worktrees
  ([#309](https://github.com/weijen/agent-delivery-harness/pull/309),
  [`2e1e0cb`](https://github.com/weijen/agent-delivery-harness/commit/2e1e0cb8a1dd3800eb37df3f0df66578ea3151a1))


## v0.17.0 (2026-07-18)

### Bug Fixes

- **#306**: Guard Quantify recipes against orphaned tool calls
  ([#308](https://github.com/weijen/agent-delivery-harness/pull/308),
  [`3aecf38`](https://github.com/weijen/agent-delivery-harness/commit/3aecf380374c6a3f4f37317a9a6892f9f08d2b9f))

### Documentation

- **#306**: Finalize PROGRESS delivery entry and sensor count
  ([#308](https://github.com/weijen/agent-delivery-harness/pull/308),
  [`3aecf38`](https://github.com/weijen/agent-delivery-harness/commit/3aecf380374c6a3f4f37317a9a6892f9f08d2b9f))

### Features

- **#306**: Add Locate/Qualify/Report stages and privacy rules
  ([#308](https://github.com/weijen/agent-delivery-harness/pull/308),
  [`3aecf38`](https://github.com/weijen/agent-delivery-harness/commit/3aecf380374c6a3f4f37317a9a6892f9f08d2b9f))

- **#306**: Add Quantify jq recipes with fixture validation
  ([#308](https://github.com/weijen/agent-delivery-harness/pull/308),
  [`3aecf38`](https://github.com/weijen/agent-delivery-harness/commit/3aecf380374c6a3f4f37317a9a6892f9f08d2b9f))

- **#306**: Copilot-log-review skill — workflow review from Copilot native records
  ([#308](https://github.com/weijen/agent-delivery-harness/pull/308),
  [`3aecf38`](https://github.com/weijen/agent-delivery-harness/commit/3aecf380374c6a3f4f37317a9a6892f9f08d2b9f))

- **#306**: Register copilot-log-review skill (non-audit)
  ([#308](https://github.com/weijen/agent-delivery-harness/pull/308),
  [`3aecf38`](https://github.com/weijen/agent-delivery-harness/commit/3aecf380374c6a3f4f37317a9a6892f9f08d2b9f))


## v0.16.0 (2026-07-18)

### Documentation

- **#303**: Finalize PROGRESS delivery entry and sensor count
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))

### Features

- **#303**: Detect missing per-feature review verdict at approve
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))

- **#303**: Generator owns per-feature verification; single end-of-issue review
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))

- **#303**: Generator pre-handback self-check checklist
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))

- **#303**: Review-gate blocks approve on missing verdict
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))

- **#303**: Reviewer contract for single end-of-issue review
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))

- **#303**: Single end-of-issue review, per-feature verdicts
  ([#307](https://github.com/weijen/agent-delivery-harness/pull/307),
  [`7eece9a`](https://github.com/weijen/agent-delivery-harness/commit/7eece9a2e003e7ebb8133dc5a4045ae21ae93406))


## v0.15.0 (2026-07-18)

### Documentation

- **#299**: Finalize PROGRESS delivery entry and sensor count
  ([#304](https://github.com/weijen/agent-delivery-harness/pull/304),
  [`a51e126`](https://github.com/weijen/agent-delivery-harness/commit/a51e12616276a0269e2a135e9677179a4bd9dc5e))

### Features

- **#299**: Record review mode and reviewed sha on review_verdict spans
  ([#304](https://github.com/weijen/agent-delivery-harness/pull/304),
  [`a51e126`](https://github.com/weijen/agent-delivery-harness/commit/a51e12616276a0269e2a135e9677179a4bd9dc5e))

- **#299**: Review provenance, full-review dedup, and irreversibility-based pre-PR sensor list
  ([#304](https://github.com/weijen/agent-delivery-harness/pull/304),
  [`a51e126`](https://github.com/weijen/agent-delivery-harness/commit/a51e12616276a0269e2a135e9677179a4bd9dc5e))

- **#299**: Scope the pre-PR standalone sensor list by irreversibility
  ([#304](https://github.com/weijen/agent-delivery-harness/pull/304),
  [`a51e126`](https://github.com/weijen/agent-delivery-harness/commit/a51e12616276a0269e2a135e9677179a4bd9dc5e))

- **#299**: Warn on duplicate full-mode reviews of the same sha
  ([#304](https://github.com/weijen/agent-delivery-harness/pull/304),
  [`a51e126`](https://github.com/weijen/agent-delivery-harness/commit/a51e12616276a0269e2a135e9677179a4bd9dc5e))

- **#299**: Warn when a review verdict drops instruction-file provenance
  ([#304](https://github.com/weijen/agent-delivery-harness/pull/304),
  [`a51e126`](https://github.com/weijen/agent-delivery-harness/commit/a51e12616276a0269e2a135e9677179a4bd9dc5e))


## v0.14.0 (2026-07-18)

### Documentation

- **#300**: Enumerate repair in the code-review-subagent description
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))

- **#300**: Record #300 delivery in PROGRESS.md
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))

### Features

- **#300**: Add repair review profile that skips the whole-diff skill battery
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))

- **#300**: Detect 3+ review rejections per feature in trace consistency
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))

- **#300**: Hard-block the review gate on the 3-rejection cap
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))

- **#300**: Record injected instruction files per handback
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))

- **#300**: Repair-loop context control + 3-rejection stop rule
  ([#302](https://github.com/weijen/agent-delivery-harness/pull/302),
  [`09c702c`](https://github.com/weijen/agent-delivery-harness/commit/09c702cb768520eeebeb16ed7654c324ff10fc5f))


## v0.13.0 (2026-07-18)

### Bug Fixes

- **#65**: Handle YAML description forms
  ([#301](https://github.com/weijen/agent-delivery-harness/pull/301),
  [`6c98027`](https://github.com/weijen/agent-delivery-harness/commit/6c98027773a976c253e56dbb3f9c47d28bf90f5b))

### Continuous Integration

- **#65**: Share frontmatter validation
  ([#301](https://github.com/weijen/agent-delivery-harness/pull/301),
  [`6c98027`](https://github.com/weijen/agent-delivery-harness/commit/6c98027773a976c253e56dbb3f9c47d28bf90f5b))

### Documentation

- **#65**: Record frontmatter lint delivery
  ([#301](https://github.com/weijen/agent-delivery-harness/pull/301),
  [`6c98027`](https://github.com/weijen/agent-delivery-harness/commit/6c98027773a976c253e56dbb3f9c47d28bf90f5b))

- **#65**: Record pull request number
  ([#301](https://github.com/weijen/agent-delivery-harness/pull/301),
  [`6c98027`](https://github.com/weijen/agent-delivery-harness/commit/6c98027773a976c253e56dbb3f9c47d28bf90f5b))

### Features

- Validate customization frontmatter
  ([#301](https://github.com/weijen/agent-delivery-harness/pull/301),
  [`6c98027`](https://github.com/weijen/agent-delivery-harness/commit/6c98027773a976c253e56dbb3f9c47d28bf90f5b))

- **#65**: Validate customization frontmatter
  ([#301](https://github.com/weijen/agent-delivery-harness/pull/301),
  [`6c98027`](https://github.com/weijen/agent-delivery-harness/commit/6c98027773a976c253e56dbb3f9c47d28bf90f5b))


## v0.12.0 (2026-07-18)

### Bug Fixes

- **#296**: Avoid meta-test SIGPIPE
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))

### Documentation

- **#296**: Close generator delivery
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))

### Features

- Unify per-feature generator workflow
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))

- **#296**: Add adversarial review tests
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))

- **#296**: Instrument generator experiment
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))

- **#296**: Merge generator roles
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))

- **#296**: Support generator traces
  ([#297](https://github.com/weijen/agent-delivery-harness/pull/297),
  [`7274d51`](https://github.com/weijen/agent-delivery-harness/commit/7274d51cea4eae5292eabe03e715b025efd06fc7))


## v0.11.4 (2026-07-17)

### Bug Fixes

- **#294**: Install runtime dependencies
  ([#295](https://github.com/weijen/agent-delivery-harness/pull/295),
  [`4c925f9`](https://github.com/weijen/agent-delivery-harness/commit/4c925f9a774a5a568ba30b854caa3b5ea73502ff))

### Chores

- Sync uv.lock to 0.11.2; add tracing/observability journey docs
  ([`ce852bd`](https://github.com/weijen/agent-delivery-harness/commit/ce852bdf7374f62fe40cc41693a823823ec73835))

- Sync uv.lock to 0.11.3
  ([`1c18673`](https://github.com/weijen/agent-delivery-harness/commit/1c1867349d9766d8e8faaecb1216c59c6b040653))


## v0.11.3 (2026-07-11)

### Bug Fixes

- **#291**: Block missing feature starts
  ([#293](https://github.com/weijen/agent-delivery-harness/pull/293),
  [`c842b9d`](https://github.com/weijen/agent-delivery-harness/commit/c842b9da0942f36eb6f0a05f9bbc80b6f2c308da))

- **#291**: Clarify evidence gate guidance
  ([#293](https://github.com/weijen/agent-delivery-harness/pull/293),
  [`c842b9d`](https://github.com/weijen/agent-delivery-harness/commit/c842b9da0942f36eb6f0a05f9bbc80b6f2c308da))

- **#291**: Enforce feature start evidence
  ([#293](https://github.com/weijen/agent-delivery-harness/pull/293),
  [`c842b9d`](https://github.com/weijen/agent-delivery-harness/commit/c842b9da0942f36eb6f0a05f9bbc80b6f2c308da))

- **#291**: Require feature start evidence
  ([#293](https://github.com/weijen/agent-delivery-harness/pull/293),
  [`c842b9d`](https://github.com/weijen/agent-delivery-harness/commit/c842b9da0942f36eb6f0a05f9bbc80b6f2c308da))

### Documentation

- **#291**: Define feature start contract
  ([#293](https://github.com/weijen/agent-delivery-harness/pull/293),
  [`c842b9d`](https://github.com/weijen/agent-delivery-harness/commit/c842b9da0942f36eb6f0a05f9bbc80b6f2c308da))


## v0.11.2 (2026-07-11)

### Bug Fixes

- **#290**: Preserve action log after teardown
  ([#292](https://github.com/weijen/agent-delivery-harness/pull/292),
  [`01fe591`](https://github.com/weijen/agent-delivery-harness/commit/01fe591e22a8a724ca4780845f407fa24f2fa37c))

### Documentation

- **#290**: Document action log survival
  ([#292](https://github.com/weijen/agent-delivery-harness/pull/292),
  [`01fe591`](https://github.com/weijen/agent-delivery-harness/commit/01fe591e22a8a724ca4780845f407fa24f2fa37c))

- **#290**: Record action log survival delivery
  ([#292](https://github.com/weijen/agent-delivery-harness/pull/292),
  [`01fe591`](https://github.com/weijen/agent-delivery-harness/commit/01fe591e22a8a724ca4780845f407fa24f2fa37c))


## v0.11.1 (2026-07-11)

### Bug Fixes

- **#285**: Close batch-review residue in sensors and artifacts
  ([#289](https://github.com/weijen/agent-delivery-harness/pull/289),
  [`f5157f6`](https://github.com/weijen/agent-delivery-harness/commit/f5157f620916dbe40b0c817a9f10ea0d615b6ae8))

- **#285**: Group cd && pwd -P to satisfy newer shellcheck (SC2015)
  ([#289](https://github.com/weijen/agent-delivery-harness/pull/289),
  [`f5157f6`](https://github.com/weijen/agent-delivery-harness/commit/f5157f620916dbe40b0c817a9f10ea0d615b6ae8))


## v0.11.0 (2026-07-10)

### Features

- **#88**: Document Loop 3 plan-correction escape hatch
  ([#288](https://github.com/weijen/agent-delivery-harness/pull/288),
  [`86cddf7`](https://github.com/weijen/agent-delivery-harness/commit/86cddf7f68a01f4e6ba19b5aeb6dffe8cf225406))


## v0.10.2 (2026-07-10)

### Bug Fixes

- **#91**: Surface git worktree remove errors instead of suppressing stderr
  ([#287](https://github.com/weijen/agent-delivery-harness/pull/287),
  [`eef49ec`](https://github.com/weijen/agent-delivery-harness/commit/eef49ec225068540a04774daee69c4643fd64e33))


## v0.10.1 (2026-07-10)

### Bug Fixes

- **#90**: Fail loudly when gh pr create fails or PR number is missing
  ([#286](https://github.com/weijen/agent-delivery-harness/pull/286),
  [`d034ee7`](https://github.com/weijen/agent-delivery-harness/commit/d034ee777bcd182bf55667a976fe917b1ab029a3))


## v0.10.0 (2026-07-10)

### Features

- **#274**: Demote go/java/ruby profiles to generator-supported
  ([#284](https://github.com/weijen/agent-delivery-harness/pull/284),
  [`cba3aec`](https://github.com/weijen/agent-delivery-harness/commit/cba3aec2b6cc9d64c6f5f0f6446d6dfda6343c7f))

### Refactoring

- **#273**: Triage prose-pinning meta-tests
  ([#283](https://github.com/weijen/agent-delivery-harness/pull/283),
  [`79d14c2`](https://github.com/weijen/agent-delivery-harness/commit/79d14c2ed50982909d5d0913732597053753f18c))


## v0.9.0 (2026-07-10)

### Features

- **#272**: Remove the cloud trace/log export leg
  ([#282](https://github.com/weijen/agent-delivery-harness/pull/282),
  [`5091efd`](https://github.com/weijen/agent-delivery-harness/commit/5091efd0cc7be1f6789eaf81693072161cc735ca))


## v0.8.1 (2026-07-10)

### Bug Fixes

- **#270**: Harden issue-resolution, title escaping, degraded redaction
  ([#281](https://github.com/weijen/agent-delivery-harness/pull/281),
  [`b2c0ada`](https://github.com/weijen/agent-delivery-harness/commit/b2c0ada8ddd7c55cf868af57a811280cd47855a7))

### Documentation

- **#269**: Sync installer/CI docs with shipped harness; retire stale health-check
  ([#280](https://github.com/weijen/agent-delivery-harness/pull/280),
  [`b37d42e`](https://github.com/weijen/agent-delivery-harness/commit/b37d42eb7fdd228d528d85deab68ba72bf22ad29))


## v0.8.0 (2026-07-10)

### Documentation

- **#267**: Document delivery economics block and finish-issue.economics span
  ([#279](https://github.com/weijen/agent-delivery-harness/pull/279),
  [`aa8be84`](https://github.com/weijen/agent-delivery-harness/commit/aa8be84f447b7aab720d7932c1a52aa516d12a96))

- **#267**: Record delivery-economics issue in PROGRESS.md
  ([#279](https://github.com/weijen/agent-delivery-harness/pull/279),
  [`aa8be84`](https://github.com/weijen/agent-delivery-harness/commit/aa8be84f447b7aab720d7932c1a52aa516d12a96))

### Features

- **#267**: Auto-stamp trace-derived delivery economics at closeout
  ([#279](https://github.com/weijen/agent-delivery-harness/pull/279),
  [`aa8be84`](https://github.com/weijen/agent-delivery-harness/commit/aa8be84f447b7aab720d7932c1a52aa516d12a96))

- **#267**: Compute_delivery_economics trace-derived summary helper
  ([#279](https://github.com/weijen/agent-delivery-harness/pull/279),
  [`aa8be84`](https://github.com/weijen/agent-delivery-harness/commit/aa8be84f447b7aab720d7932c1a52aa516d12a96))

- **#267**: Emit finish-issue.economics span with numeric aggregates
  ([#279](https://github.com/weijen/agent-delivery-harness/pull/279),
  [`aa8be84`](https://github.com/weijen/agent-delivery-harness/commit/aa8be84f447b7aab720d7932c1a52aa516d12a96))

- **#267**: Stamp delivery-economics block into progress.md at finish
  ([#279](https://github.com/weijen/agent-delivery-harness/pull/279),
  [`aa8be84`](https://github.com/weijen/agent-delivery-harness/commit/aa8be84f447b7aab720d7932c1a52aa516d12a96))


## v0.7.0 (2026-07-10)

### Bug Fixes

- **#266**: Reconcile log-completeness span with frozen trace contract
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))

### Documentation

- **#266**: Record log-completeness gate in PROGRESS.md
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))

### Features

- **#266**: Add review-gate log-completeness placeholder gate
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))

- **#266**: Configurable LOG_COMPLETENESS_PATHS scan list
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))

- **#266**: Emit numeric log-completeness trace span + docs
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))

- **#266**: Log-completeness gate — refuse closeout on unfilled Action Log placeholders
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))

- **#266**: Wire log-completeness gate into finish-issue and check
  ([#278](https://github.com/weijen/agent-delivery-harness/pull/278),
  [`54ae2d4`](https://github.com/weijen/agent-delivery-harness/commit/54ae2d4f2ca67b3921202ca6024d154de4cbfd6d))


## v0.6.0 (2026-07-10)

### Documentation

- **#265**: Clarify PEP 758 version boundary and Loop 2 actor
  ([#277](https://github.com/weijen/agent-delivery-harness/pull/277),
  [`933787e`](https://github.com/weijen/agent-delivery-harness/commit/933787e7f9b39e98f67e1b77a6632105b4f4fb78))

- **#265**: Record execute-before-CRITICAL + false-positive registry in PROGRESS
  ([#277](https://github.com/weijen/agent-delivery-harness/pull/277),
  [`933787e`](https://github.com/weijen/agent-delivery-harness/commit/933787e7f9b39e98f67e1b77a6632105b4f4fb78))

### Features

- **#265**: Add known-false-positive registry seeded with PEP 758
  ([#277](https://github.com/weijen/agent-delivery-harness/pull/277),
  [`933787e`](https://github.com/weijen/agent-delivery-harness/commit/933787e7f9b39e98f67e1b77a6632105b4f4fb78))

- **#265**: Execute-before-CRITICAL rule + known-false-positive registry (PEP 758)
  ([#277](https://github.com/weijen/agent-delivery-harness/pull/277),
  [`933787e`](https://github.com/weijen/agent-delivery-harness/commit/933787e7f9b39e98f67e1b77a6632105b4f4fb78))

- **#265**: Execute-before-CRITICAL rule in code-review-subagent contract
  ([#277](https://github.com/weijen/agent-delivery-harness/pull/277),
  [`933787e`](https://github.com/weijen/agent-delivery-harness/commit/933787e7f9b39e98f67e1b77a6632105b4f4fb78))

- **#265**: Review-loop appends refuted findings to registry
  ([#277](https://github.com/weijen/agent-delivery-harness/pull/277),
  [`933787e`](https://github.com/weijen/agent-delivery-harness/commit/933787e7f9b39e98f67e1b77a6632105b4f4fb78))


## v0.5.0 (2026-07-10)

### Chores

- **#264**: Sync uv.lock virtual project version to 0.5.0
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

### Documentation

- **#264**: Record sensor teeth-proof gate delivery in PROGRESS
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

### Features

- **#264**: Accept teeth_proof as red-first evidence in trace checker
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

- **#264**: Block PR-path red-first gate on teeth_proof_missing
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

- **#264**: Enforce sensor teeth-proof on the PR path, not handback ordering
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

- **#264**: Rename docs to sensor teeth-proof obligation
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

- **#264**: Rescope waivers to teeth-proof with teeth_proof_waiver
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

- **#264**: Update contract to teeth-proof gate boundary and bump 0.5.0
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))

### Refactoring

- **#264**: Tidy waiver jq per review
  ([#275](https://github.com/weijen/agent-delivery-harness/pull/275),
  [`700a80d`](https://github.com/weijen/agent-delivery-harness/commit/700a80d52b46e96d1c18f241eb5556497b2f0014))


## v0.4.1 (2026-07-10)

### Bug Fixes

- **ci**: Pin Python workflow actions
  ([#276](https://github.com/weijen/agent-delivery-harness/pull/276),
  [`7d15639`](https://github.com/weijen/agent-delivery-harness/commit/7d156394522ebd88978dffd5a85f2b80f0ac8a62))

- **ci**: Pin release workflow actions
  ([#276](https://github.com/weijen/agent-delivery-harness/pull/276),
  [`7d15639`](https://github.com/weijen/agent-delivery-harness/commit/7d156394522ebd88978dffd5a85f2b80f0ac8a62))

- **ci**: Pin workflow actions and permissions
  ([#276](https://github.com/weijen/agent-delivery-harness/pull/276),
  [`7d15639`](https://github.com/weijen/agent-delivery-harness/commit/7d156394522ebd88978dffd5a85f2b80f0ac8a62))

### Documentation

- **progress**: Note CI workflow hardening
  ([#276](https://github.com/weijen/agent-delivery-harness/pull/276),
  [`7d15639`](https://github.com/weijen/agent-delivery-harness/commit/7d156394522ebd88978dffd5a85f2b80f0ac8a62))

- **progress**: Refresh update metadata
  ([#276](https://github.com/weijen/agent-delivery-harness/pull/276),
  [`7d15639`](https://github.com/weijen/agent-delivery-harness/commit/7d156394522ebd88978dffd5a85f2b80f0ac8a62))


## v0.4.0 (2026-07-10)

### Bug Fixes

- **#263**: Add teeth_proof_missing_count to trace-schema numeric backstop
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))

- **#263**: Type harness.teeth_proof_missing_count as a JSON number
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))

### Documentation

- **#263**: Document teeth_proof evidence doctrine
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))

- **#263**: Record teeth-proof evidence delivery in PROGRESS
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))

### Features

- **#263**: Declare teeth-proof-missing warn failure mode in contract
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))

- **#263**: First-class teeth-proof evidence for feature_list
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))

- **#263**: Validate optional teeth_proof in check-feature-list.sh
  ([#271](https://github.com/weijen/agent-delivery-harness/pull/271),
  [`b4b5446`](https://github.com/weijen/agent-delivery-harness/commit/b4b5446122dc34551c80f1ea92c121434c5ec512))


## v0.3.0 (2026-07-10)

### Features

- **#258**: Add audit-sweep.sh local six-skill driver
  ([#262](https://github.com/weijen/agent-delivery-harness/pull/262),
  [`0137e21`](https://github.com/weijen/agent-delivery-harness/commit/0137e21348c7cde6c8df89e657867f3ef1ef0060))


## v0.2.0 (2026-07-10)

### Bug Fixes

- **#260**: Pin allow_zero_version so PSR stays on 0.x
  ([#261](https://github.com/weijen/agent-delivery-harness/pull/261),
  [`258874b`](https://github.com/weijen/agent-delivery-harness/commit/258874b6b9e29191232547ba7b3f86e8df508fdd))

### Features

- **#257**: Automate SemVer releases with python-semantic-release
  ([#259](https://github.com/weijen/agent-delivery-harness/pull/259),
  [`f1483db`](https://github.com/weijen/agent-delivery-harness/commit/f1483dbde28e5dd56c8fdc70a954ad33cf03f824))


## v0.1.1 (2026-07-10)

- Initial Release

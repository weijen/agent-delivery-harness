---
name: create-pr
description: Open an issue-scoped pull request through the harness publication wrapper.
argument-hint: 'issue number, change summary, verification evidence'
---

# Create Pull Request

Work in the issue worktree. Follow the [canonical publication procedure](../../instructions/harness.instructions.md#6-branching--commits)
for commit conventions, preparation, independent review, final applicable validation and merge.
`scripts/create-pr.sh --prepare` can carry existing approval over a proven unchanged
contribution; it cannot grant initial approval or carry test evidence to a new HEAD.
Preparation refuses missing or incomplete feature state before fetching or changing the branch.

After the final gate, check the outgoing commits and PR text for
[publication exposure](../../instructions/harness.instructions.md#publication-exposure-protection).
Use `scripts/create-pr.sh --title "…" --body "…"`. Summarize the observable change
and report checks actually completed for this candidate; do not pre-check unrun tests.

```markdown
## Summary
What changed and why.

## Verification
Independent review outcome, applicable audits, and executed checks.

Closes #<issue>
```

An open PR is not closeout. Use the lifecycle merge and finish wrappers once
the required candidate checks are green.

---
name: azure-devops
description: 'Use for Azure DevOps (ADO) work items in Boards, pull requests in Repos and builds in Pipelines. Verify targets and permissions, check results and recover from uncertain writes.'
---

# Azure DevOps

Use this skill only for the requested Azure DevOps task. Follow the project's
delivery, security and approval rules, including any required wrappers. This
skill does not replace the harness's GitHub issue or pull request workflow.

The optional [Azure Boards translator](../project-status/references/azure-boards.md)
is **not verified with a real Azure DevOps project**. Start with a dry run.

## Before acting

1. Establish the owner's requested outcome and the operations they authorize.
   A request to inspect a resource does not authorize changes.
2. Confirm the organization URL and the project and resource identifiers needed
   for the operation. Compare them with the provider's response and, for Git
   work, the checkout's remote. Ask when the target or authority is ambiguous.
   Do not rely on CLI defaults.
3. Use the existing approved identity and execution environment. Do not create
   credentials, switch identities, change shared configuration, bypass policy
   or deploy resources to complete a task.
4. Choose the relevant [operation](references/operations.md). The CLI examples
   are separate reads for Azure DevOps Services, not a sequence or a procedure
   for Azure DevOps Server.

Before each write, recheck scope, authorization, current resource state and
the project's applicable gates. Record the intended effect and reconcile
previous attempts. Dispatch once; verify the result independently. A timeout,
lost response or malformed output is an **unknown outcome**, not permission
to repeat a write. Keep provider output and recovery evidence private.

Do not treat a queued pipeline as successful CI, a published pull request as
merge approval, or a merge as permission to close an item or delete files.
Continue only to the owner's authorized endpoint.

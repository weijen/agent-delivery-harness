---
name: document-writing
description: 'Create or revise clear, human-friendly documents. Use for technical guides, explanations, procedures, reports and other documents that need an appropriate structure, format, diagrams and Simplified Technical English.'
argument-hint: 'purpose, audience, source material, preferred format and output location'
---

# Document Writing

Create a document that helps its intended readers do or understand something.
Keep this workflow in the skill; use relevant format-specific skills as well.

## Plan

1. Establish the purpose, audience, task, language, source material, delivery
   context and any accessibility, template or format requirements. Respect
   explicit user and project requirements. Ask only when a missing decision
   would materially change the result; otherwise state useful assumptions.
   Consider what a specific reader already knows and what context they need.
2. Select a document type and structure for the reader: for example, a
   procedure for a task, a guide for learning, or a report for a decision.
   Identify the main point or task, put the information the reader needs first
   and use descriptive headings.
   For a guide with several entry points, name the reader's choices and
   link each to the next action. Read the main path straight through, too.
   Move history and uncommon variants to a linked reference, but leave
   decisions and safety limits where the reader needs them.
   If a summary repeats step numbers, make them match the procedure.
3. Choose a format that fits how the document will be used. Markdown suits
   version-controlled text; HTML suits navigable web content; PDF suits a
   fixed-layout deliverable. A user-specified format takes precedence. Check
   that the necessary tools are available, and do not claim a file was created
   when it was not. If the requested format cannot be produced, explain the
   limitation and offer an alternative rather than silently changing format.

## Draft and illustrate

- Write naturally and directly for the reader. Use short, clear sentences,
  familiar words, meaningful examples and numbered steps where order matters.
  Explain necessary technical terms. Preserve factual accuracy, warnings,
  units and distinctions; do not invent facts or remove essential detail to
  make the text shorter. Mark unknowns and identify their sources.
- Collaborate in the way the user needs: help develop an outline, edit a
  draft or create one. Preserve the author's voice and supplied perspective
  where relevant; invite their review and input when those matter. Never invent
  personal experiences, measurements or opinions on their behalf. Do not
  force personal stories or a persuasive stance into a procedural document.
- Prefer concrete, attributable details to generic claims. Remove repetition
  and empty phrasing, but retain useful nuance. Make the connection between
  ideas clear without inventing causes or certainty. Vary sentence rhythm when
  natural, and avoid formulaic language that obscures the author's meaning.
- Use a diagram when it makes a relationship, process or architecture easier
  to understand. Select a suitable form, such as a flowchart or sequence
  diagram, and label it clearly. Prefer editable text-based diagrams such as
  Mermaid when supported; use an appropriate diagram skill or tool when the
  requested format needs one. Add a concise text explanation or alternative
  so that the meaning does not depend on the image alone.
- For a requested Word document, presentation, spreadsheet, interactive HTML
  artifact or other specialized format, also follow any applicable available
  skill. Do not replace a requested editable file with a static rendering.

## ASD-STE100

For English technical documentation, use ASD-STE100 Simplified Technical
English as the writing standard. Consult the applicable official issue,
including its writing rules and dictionary, and account for permitted technical
terms in their intended context. Preserve established technical names and
meaning; do not guess that a word or a usage is approved. The official
[downloads page](https://www.asd-ste100.org/STE_downloads.html) identifies how
to obtain the current issue. Use a user-supplied applicable edition when one
is required. Do not reproduce the standard or its dictionary in the output.

Review the draft against the applicable rules and dictionary before claiming
conformance. If the authoritative material or a suitable review is unavailable,
apply clear-writing practices as far as possible and explicitly say that
ASD-STE100 conformance was not verified. Do not represent a heuristic or a
general readability check as proof of compliance. For other languages, write
clearly but do not claim ASD-STE100 conformance.

## Verify and deliver

Walk through a procedure from the reader's actual starting state. Before
each action, check where it happens, what must already be true and which
warnings or exceptions apply. Follow links to the specific instructions,
not just the right page. Compare examples with the authoritative procedure;
distinguish a partial check from the full requirement.
If readers can take a wrong turn, show how to recognize success or failure
and where to recover. Separate alternatives that could be mistaken for a
sequence, especially commands that change state.

Check the document against the user's purpose, factual sources, chosen format
and accessibility needs. Check procedures for order and completeness, and
diagrams for accurate labels and consistency with the text. When producing a
file, verify that it exists and is usable in the requested format with the
available tools. Deliver the file or text and disclose material assumptions,
unverified claims and format or standards-verification limitations.

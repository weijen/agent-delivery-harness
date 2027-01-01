#!/usr/bin/env bash
# Exercise the ordered planning table, not the surrounding wording.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
awk -F ' *[|] *' '
  /^## / { planning = ($0 == "## Assess parallel work") }
  planning && /^\|/ && $2 != "Condition" && $2 !~ /^-/ {
    condition[++n] = $2
    schedule[n] = $3
    action[n] = $4
  }
  function check(name, count, facts, overlap, cost, expected,    i, result, next_step) {
    facts = facts "," (overlap > cost ? "net savings" : "no net savings")
    next_step = "keep issue"
    for (i = 1; i <= n; i++) {
      if (condition[i] == "6–10 features") {
        if (count > 5 && count <= 10) next_step = action[i]
      } else if (condition[i] == "> 10 features") {
        if (count > 10) next_step = action[i]
      } else if (!result && index("," facts ",", "," condition[i] ",")) {
        result = schedule[i] " / " condition[i]
        if (action[i] != "keep issue") next_step = action[i]
      }
    }
    result = result " / " next_step
    if (result != expected) {
      print name ": expected " expected ", got " result > "/dev/stderr"
      failed = 1
    }
  }
  END {
    proposal = " / propose and await owner approval"
    check("one correction", 1, "indivisible", 0, 5, "serial / indivisible / keep issue")
    check("different priorities", 2, "priority", 40, 5, "parallel / net savings" proposal)
    check("producer before consumer", 2, "prerequisite", 40, 5, "serial / prerequisite / keep issue")
    check("both edit index", 2, "same file", 40, 5, "serial / same file / keep issue")
    check("unstable API", 2, "changing interface", 40, 5, "serial / changing interface / keep issue")
    check("timed benchmark", 2, "exclusive resource", 40, 5, "alone / exclusive resource / keep issue")
    check("extra CI consumes overlap", 2, "", 5, 5, "serial / no net savings / keep issue")
    rationale = " / continue; record why this remains one reviewable issue"
    split_action = " / stop before implementation; propose a split for owner decision"
    check("six coherent criteria", 6, "prerequisite", 40, 5, "serial / prerequisite" rationale)
    check("ten coherent criteria", 10, "same file", 40, 5, "serial / same file" rationale)
    check("serial split", 11, "prerequisite", 40, 5, "serial / prerequisite" split_action)
    exit failed
  }
' "$ROOT/.github/instructions/workflow-tiers.instructions.md"

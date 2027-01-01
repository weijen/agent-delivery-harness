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
      if (condition[i] == "> 5 features") {
        if (count > 5) next_step = action[i]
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
    check("serial split", 6, "prerequisite", 40, 5, "serial / prerequisite" proposal)
    exit failed
  }
' "$ROOT/.github/instructions/workflow-tiers.instructions.md"

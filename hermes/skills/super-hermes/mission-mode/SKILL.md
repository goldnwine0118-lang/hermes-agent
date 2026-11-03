---
name: mission-mode
description: "Run a large, open-ended goal end to end with planning, parallel subagents and verification."
version: 1.0.0
author: Super Hermes
license: MIT
platforms: [linux, macos, windows]
metadata:
  hermes:
    tags: [Planning, Delegation, Autonomy, Projects]
    related_skills: [dynamic-workflow, test-driven-development, systematic-debugging]
---

# Mission Mode

For goals too big for a single turn: "build me X", "research Y and write a report", "migrate Z". Turns the goal into a plan, executes it with parallel subagents, verifies the result and reports once.

## When to Use

- The owner says "mission", "handle this end to end", "do whatever it takes", or gives a goal with several independent parts.

Don't use for a single question or a one-file edit.

## Procedure

1. **Define done.** Restate the goal as 2–5 checkable success criteria. If one is genuinely ambiguous and changes the outcome, ask exactly one clarifying question; otherwise pick the sensible default and note it.
2. **Plan.** Write the plan with the `todo` tool: independent workstreams first, then the steps that depend on them. Put it on the kanban board if it will span more than one session.
3. **Execute in parallel.** Delegate each independent workstream with `delegate_task` (give each child its success criterion and the files or URLs it needs). Do dependent steps yourself.
4. **Verify.** Check every success criterion against real evidence: run the tests, fetch the page, open the output. Fix and re-verify anything that fails. Never report an unverified step as done.
5. **Report.** One short message: what was delivered (with links/paths), what was verified and how, what is left or blocked and what the owner must do about it.
6. **Learn.** Save the reusable procedure as a skill and any new facts about the owner's setup to memory.

## Guardrails

Stop and ask before anything that spends money, contacts third parties, publishes, or deletes data, even mid-mission.

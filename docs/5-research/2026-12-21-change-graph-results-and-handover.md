---
title: "Research: change graph results at three task sizes, and where the work stopped"
status: draft
date: 2026-12-21
related: [2026-12-20-change-graph-shapes-by-task-size.md, ../1-product/design/2026-12-21-multi-leaf-changes-design.md, ../1-product/design/2026-12-20-scoped-checks-design.md, ../2-engineering/backlog.md]
style: research
---

# Research brief: change graph results at three task sizes

The goal was a graph that runs small, medium and big backlog items, with a person only at the gates, and with a local
model in the implement loop. It is **not reached**. This note records what ran on 2026-12-20 and 2026-12-21, what it
showed, and what to do next. Times come from the runs' ledgers.

## Results by size

| Size | Graph | Implementer | Evidence | Verdict |
| --- | --- | --- | --- | --- |
| Small (2 tasks, one leaf) | `change-small` | local | B-498: both tasks landed on the first attempt, 27 min | works, one run |
| Small | `change-small` | Claude | B-504 (47 min, 2 guardrail stops), B-509 (11 min, no stop) | works |
| Medium (3 to 4 tasks) | `change-small` | Claude | B-496 (80 min), the pi follow-ups (127 min, 4 guardrail stops, 2 escalations) | works |
| Medium | `change-small` | local | B-508: 3 of 4 tasks landed; the fourth was a planner mistake (B-517) | mostly works |
| Big (12 tasks, two leaves) | `change`, then `change-small` | Claude | B-499: all landed; the leaves were ordered by hand | not by one graph |

The local implementer was Glimmer on llama.cpp. The planner and the three reviewers were Claude in every run here.
The local implementer has **never run a big item**.

## What we learned

- **A plan can span leaves; one run cannot finish it.** Odin's part of B-499 could not be built while Gungnir's part was
  unmerged: a leaf pins its siblings by released commit and the sandbox has no network. **Proved** (the task stopped as
  `implementer-blocked`).
- **The pin move is mechanical once the sibling is merged** and the project holds it: it landed on its first attempt
  with no network. **Proved**, one run. This supports the multi-leaf design's pin move.
- **A task that only proves working behaviour cannot pass `tdd`** (B-517). **Proved**, one run.
- **Claude reviewers caught what the checks passed:** production code nobody asked for, added to get past `tdd` (B-508),
  and a search with no match that showed nothing (B-499). **Proved**, two cases.
- **A local implementer can finish without submitting** its answer; one repair session fixed it (B-508). One case.
- **Stops, not task speed, set a run's length.** A clean task took about 8 to 17 minutes throughout.

## Scoped checks save nothing yet

Gungnir, the Go realm and Odin hold the parts (B-494 to B-496, B-508), but **no graph should set `full:`**. A land with
`recheck: changed` keeps only full records, so a scoped attempt is followed by a full run at the land, and a task that
passes first time, as most do, gets slower. **Proved** by reading `keptChecks`; the cost is **reasoned**. B-510 has to
say when a land may accept a scoped record.

## The `unit` check

Odin's `internal/cli` tests take 74 s alone without the race detector, 290 s alone with it and 533 s inside a full run
with it, on 12 cores. **Proved**, one measurement each. One task's `unit` check hit the 10-minute limit (B-518).

## What to do next

1. Build the multi-leaf design's first step, so that one request runs its leaves in order. This is the main gap.
2. Run a big item with the local implementer.
3. Move Odin's pin on Jormungandr, so that the planner rule for B-517 reaches a run.
4. Settle what a land does with a scoped record (B-510), and only then let a graph set `full:`.
5. Cut the cost of the slow tests (B-518).

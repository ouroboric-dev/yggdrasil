---
title: Delta for a step's time limit as a parameter
status: implemented
date: 2026-12-10
related: [proposal.md, tasks.md, ../../specs/2026-12-09-process-library.md]
style: spec
---

# Delta: process library spec §3.2, §3.3 and §3.12

The founder approved the change on 2026-12-10. This pull request folds the delta into the process library spec.

## §3.2 A step, and §3.3 A loop

**Modified**, **the examples**: the example step and the example loop write no `timeout`. Each declares
`timeout: { kind: duration, default: D, sets: timeout }` in its `params`.

## §3.12 `software` as parts (slice 1)

**Added**, **the time limits**:

- Each step of Jormungandr and its loop `implement` set `timeout` through a parameter `timeout` and write no
  `timeout`. The defaults are the limits of the legacy pack, with 15m for `spec-compliance`, `simplicity` and
  `quality`.
- `voluspa/software` declares 13 graph parameters of kind `duration`, each defaulting to its step's limit:
  `design-timeout`, `spec-timeout`, `conformance-timeout`, `plan-timeout`, `reuse-review-timeout`,
  `ui-outline-timeout`, `ui-recipes-timeout`, `ui-screen-timeout`, `retro-timeout`, `implementer-timeout`,
  `spec-compliance-timeout`, `simplicity-timeout` and `quality-timeout`. Each sets the `timeout` of its step, and
  `implementer-timeout` sets the loop's own.
- The legacy pack writes the same limits: its three reviewers' `timeout` is 15m.

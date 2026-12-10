---
title: Delta for a step's turn cap as a parameter
status: accepted
date: 2026-12-10
related: [proposal.md, tasks.md, ../../specs/2026-12-09-process-library.md]
style: spec
---

# Delta: process library spec §3.2, §3.3, §3.5 and §3.12

The founder chose the change on 2026-12-10. The process library spec holds this delta once CT-T05 folds it.

## §3.2 A step, and §3.3 A loop

**Modified**, **the examples**: the example step and the example loop write no `max_turns`; each declares
`turns: { kind: count, default: N, min: 1, max: 200, sets: max_turns }` in its `params`.

## §3.5 Parameters

**Modified**, **`sets` in a graph**: after "or a parameter of the part a use names (`tasks.implement.attempts`)", add:
"or, after the path of a use of a loop, the id of one of the loop's reviewers and a parameter of that reviewer's
step (`tasks.implement.quality.turns`)".

**Added**, **a reviewer the run does not hold**:

- A path that names a reviewer the loop does not hold, with the reviewers the run resolved, MUST be skipped when its
  value is the graph parameter's default, and MUST be refused when the value came from `--set` or `factory.yaml`:
  "--set NAME: the loop PATH has no reviewer ID (its reviewers: IDS)", or "factory.yaml params NAME: …" for that
  layer.
- A skipped reach records nothing under the reviewer's path; the graph parameter's own value is recorded as today.
- A `with` of a use MUST still name only a parameter of the used part.

## §3.12 `software` as parts (slice 1)

**Added**, **the turn caps**:

- Each step of Jormungandr and its loop `implement` set `max_turns` through a parameter `turns` and write no
  `max_turns`. The defaults are the caps of the legacy pack, and 30 for `spec-compliance`, `simplicity` and
  `quality`.
- `voluspa/software` declares 13 graph parameters of kind `count` (`min: 1`, `max: 200`), each defaulting to its
  step's cap: `design-turns`, `spec-turns`, `conformance-turns`, `plan-turns`, `reuse-review-turns`,
  `ui-outline-turns`, `ui-recipes-turns`, `ui-screen-turns`, `retro-turns`, `implementer-turns`,
  `spec-compliance-turns`, `simplicity-turns` and `quality-turns`, each setting the `turns` of its step (the loop's
  own for `implementer-turns`).
- The legacy pack writes the same caps: its three reviewers' `max_turns` is 30.

---
title: "Loop settings: full, last-task and checks-first proposal"
status: draft
date: 2026-12-20
related: []
---

## Why

The scoped checks design (sections 5.2 to 5.4) needs three things the graph cannot say now. A loop must say when its checks run in full. A node must be able to run only for the last task of a leaf. A loop must be able to run its checks before its first agent session. Today a loop has none of these. The condition `when` takes only `ui-realm`, and only on an agent node. This change adds the three settings so that graphs and loops can be written and validated. Odin gives them meaning in a later change.

## What changes

- A loop may set `full` to `last` or `task`. Any other value is refused when the file loads. A loop that does not set it still runs the full form of its checks on every attempt, as today.
- A loop node may set `when: last-task`. It sits beside `ui-realm`, which stays a condition of agent nodes. Any other value of `when` is refused.
- A loop may set `checks_first` to true or false. Any other value is refused. When it is absent it counts as false.
- A part graph that uses a loop with these settings expands to a flat loop node that holds the same values. The settings are accepted in a loop part file, in a graph file and in a part graph.
- These settings are checked for their form only. The change gives them no run-time effect.

## What does not change

- A graph or loop that uses none of the three settings loads, expands and runs exactly as before.
- `when: ui-realm` still works only on an agent node, and still needs an input whose output is the spec.
- The loop's attempts, scenarios, reviewers and recheck behaviour do not change.
- No other leaf changes. Odin, jormungandr and gleipnir keep their files, and no library, realm or umbrella file changes.
- Approval points, sandbox settings and policies stay as they are. The files gate.go and sandbox*.go are not touched.
- No module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test fails first, for the reason that the schema has no such field, and passes after the change.
- The loop loader accepts `full: last` and `full: task` and refuses any other value of `full`.
- The graph loader accepts `when: last-task` on a loop node and refuses it on an agent node.
- The loaders accept `checks_first: true` and `checks_first: false` and refuse a value that is not a boolean.
- A part graph that uses a loop with all three settings expands to a flat loop node that holds all three.
- A graph that uses none of the three loads and expands to the same flat nodes as before.
- Every existing test of the leaf still passes.

## Risks

- The leaf's guardrails guard `schema/**`, and this change must edit files there. The run will stop for a person at that path. The plan does not work around that stop.
- A test may pin the old rule that `when` takes only `ui-realm`. It would need an update that the item implies.
- Another leaf may read the flat node or the graph view and refuse or drop the new fields. Odin, for example, has graph view fixtures. The brief forbids editing those leaves.
- The design says Odin gives the settings meaning, but this change does not. A graph that sets them will load and still behave as before until Odin changes.

## Decisions

- **Decided 2026-12-20:** Change only the leaf engine/gungnir. Add the three settings as form checks and carry them through the expansion. Give them no run-time meaning.
  The request says the schema only validates the settings and Odin gives them meaning, and it limits the change to this leaf.

## Open questions

- **q1:** Should `when: last-task` be limited to a loop node inside a foreach body? A node that runs for the last task of a leaf means nothing outside a task. The request only says it is accepted on a loop node.
  (Who can answer: The owner of the scoped checks design)
- **q2:** May a loop part set `full` and `checks_first` as parameters that a graph fills in, or only as fixed values? The request does not say.
  (Who can answer: The owner of the scoped checks design)
- **q3:** Should `checks_first` be refused on a loop with no checks, or is it harmless there? The request does not say.
  (Who can answer: The owner of the scoped checks design)

## Notes

- The project copy has the design at docs/1-product/design/2026-12-20-scoped-checks-design.md. The code map of 2026-12-20 that the request cites was not read.
- The `when` field is held in `schema/graph.go` and in `graph.schema.json`. Loop nodes sit in the graph schema and in the loop part schema. The expansion that builds the flat loop node is in `process/expand.go`.
- The brief names a `Node`, a `Loop` and `loopFits`. These are in `schema/graph.go` and `schema/loop_part.go`, and the item names them as its places.
- Nothing else was found that needs a note.

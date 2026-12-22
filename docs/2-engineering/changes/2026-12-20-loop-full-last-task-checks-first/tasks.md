---
title: "Loop settings: full, last-task and checks-first tasks"
status: draft
date: 2026-12-20
related: ["proposal.md"]
---

## loop-settings-form-T001: The graph loader accepts full, when: last-task and checks_first on a loop node

- **Acceptance criteria:**
  - [ ] A loop node with full: last and a loop node with full: task load, and their Node.Full holds the value; full: all, full: 1 and full: true are refused when the file loads.
  - [ ] A loop node with when: last-task loads and Node.When is last-task; an agent node with when: last-task is refused, and a loop node with when: ui-realm is refused.
  - [ ] A loop node with checks_first: true or false loads and Node.ChecksFirst holds it; checks_first: yes, "true" and 1 are refused; a loop without the key has ChecksFirst false.
  - [ ] A graph that uses none of the three settings loads as before, and when: ui-realm on an agent node still needs an input whose output is the spec.
- **Named test:** schema/graph_loop_settings_test.go: TestGraphLoopSettings
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Work in engine/gungnir. Give the flat loop node three settings, checked for form only. Nothing reads them at run time.

1. schema/graph.go: next to the const WhenUIRealm ("ui-realm"), add const WhenLastTask = "last-task". Add consts for the two values of full: FullLast = "last" and FullTask = "task". In the struct Node, next to Scenarios and ScenariosTimeout, add a `Full` string field tagged `yaml:"full"` (loop: when its checks run in full; empty means every attempt, as today) and a `ChecksFirst` bool field tagged `yaml:"checks_first"` (loop: run the checks before the first agent session; false when absent). Update the comment of Node.When: agent: WhenUIRealm; loop: WhenLastTask. Do not change graph_types.go: its ui-realm rule is about agent nodes only.

2. schema/graph.schema.json, the loop node object (kind: loop, the one with scenarios and scenarios_timeout): add `"full": { "enum": ["last", "task"], "description": "..." }`, `"checks_first": { "type": "boolean", "description": "..." }` and `"when": { "const": "last-task", "description": "..." }`. Write the descriptions in one short sentence each, as the keys beside them do. Leave the agent node's `when` (const ui-realm) as it is. The node objects have additionalProperties false, so this is what makes the keys legal on a loop and nowhere else.

3. schema/about.go: change the text of "when" to say that on an agent it is ui-realm (as now) and on a loop it is last-task, which runs the loop for the last task of a leaf. Add the entries "full" (a loop's checks run in full on the last task of a leaf or on every task; every attempt when unset) and "checks_first" (a loop runs its checks before its first agent session; false when unset). If a test in schema/about_test.go lists the keys the graph schema holds and demands an entry for each, it will tell you what else is needed.

Test first: schema/graph_loop_settings_test.go (new). Use the helpers that schema/graph_test.go and schema/graph_foreach_test.go use to parse a graph text. Before the change the test fails because the loop node schema has no such field. Cover the accepted and refused cases of the criteria in a table. Run the whole `GOWORK=off go test -race ./...` of the leaf: every existing test must pass.

## loop-settings-form-T002: The loop part file accepts full and checks_first

- **Acceptance criteria:**
  - [ ] A loop.yaml with full: last or full: task parses, and Loop.Full holds the value; any other value of full is refused.
  - [ ] A loop.yaml with checks_first: true or false parses, and Loop.ChecksFirst holds it; a value that is not a boolean is refused.
  - [ ] A loop.yaml without the keys parses as before: Full is empty and ChecksFirst is false.
  - [ ] A loop.yaml that lists full or checks_first as the field a parameter sets (params: ... sets: full) is refused as an unknown field.
- **Named test:** schema/loop_settings_test.go: TestParseLoopSettings
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** loop-settings-form-T001

### What the plan says

Work in engine/gungnir. The loop part file (loop.yaml) takes the two settings that a loop may hold. A loop part has no `when`: it is set on the node of a graph.

1. schema/loop.schema.json: in properties, next to scenarios, add `"full": { "enum": ["last", "task"], ... }` and `"checks_first": { "type": "boolean", ... }`, each with a one-sentence description. Do not touch the dependentSchemas of scenarios_timeout.

2. schema/loop_part.go: in the struct Loop add a `Full` string field tagged `yaml:"full"` and a `ChecksFirst` bool field tagged `yaml:"checks_first"`, with a short comment each. Use the Full constants of schema/graph.go from the previous task if you need them. Do not add either to the map loopFits: the two settings are fixed values, not parameters, so checkParams refuses a parameter that sets them. ParseLoop needs no other change: parseYAML checks the form against loop.schema.json.

Test first: schema/loop_settings_test.go (new). Use the helper that schema/loop_test.go uses to build loop.yaml text and call ParseLoop. Before the change the test fails because loop.schema.json has no such field. Cover each criterion in a table. Every existing test of the leaf must still pass.

## loop-settings-form-T003: A part graph expands a loop with the settings to a flat loop node that holds them

- **Acceptance criteria:**
  - [ ] A part graph that uses a loop whose loop.yaml sets full: last and checks_first: true expands to a flat loop node with Full last and ChecksFirst true.
  - [ ] A part graph with an inline loop node that sets full: task, checks_first: false and when: last-task expands to a flat loop node that holds all three.
  - [ ] A part graph that uses a loop with none of the settings expands to the same flat nodes as before, with Full empty, ChecksFirst false and When empty.
  - [ ] An agent node of a part graph with when: last-task is refused.
- **Named test:** process/loop_settings_test.go: TestExpandLoopSettings
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** loop-settings-form-T001, loop-settings-form-T002

### What the plan says

Work in engine/gungnir. Carry the settings through the expansion.

1. process/expand.go, the function that builds the flat loop node (the `out := schema.Node{ ID: flatID(...), Kind: schema.KindLoop, ... Attempts: l.Attempts, Scenarios: l.Scenarios, ScenariosTimeout: l.ScenariosTimeout }` literal): add `Full: l.Full, ChecksFirst: l.ChecksFirst` from the Loop of the used part. Do not add them to the switch of expander.loop over parameter fields: they are not parameters.

2. An inline loop node of a part graph is a schema.Node already (PartNode.inline in schema/graph_part.go copies the Node whole), so its Full, ChecksFirst and When pass through. Check by the test that they reach the flat node; change code only if they do not. The `when` of a use of a loop is not a key of a use (useKeys): leave it so; a `when` on the loop node comes from an inline loop node.

3. Do not change process/params.go or neverSet in schema/graph_part.go: `when` stays a field no parameter sets.

Test first: process/loop_settings_test.go (new). Use the helpers of process/helpers_test.go and the way process/scenarios_test.go builds a library with a loop part and a part graph, and expands it. Before the change it fails because the flat node does not hold Full and ChecksFirst. Include a graph without the settings and assert that its flat nodes equal what they were. Every existing test of the leaf must still pass.

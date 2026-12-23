---
title: "A built-in graph input for the operator's resource files tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## resources-input-T001: The built-in graph source `resources`, accepted for every agent node, loop and reviewer

- **Acceptance criteria:**
  - [ ] `BuiltinSources()` holds `resources`, just before `project`; the list ends `scenarios`, `scenario_steps`, `resources`, `project`, and the other 18 sources keep their order.
  - [ ] `ParseGraph` accepts a graph in which a top-level agent node, a loop, a reviewer of that loop and an agent inside a foreach body each list `resources` in `input`; on the parent commit it refuses it with `input resources is neither a node nor a built-in source`.
  - [ ] `ParseGraph` refuses a graph with a node whose id is `resources`, with the error `node resources: the id is a built-in source's name`.
  - [ ] `AboutSource("resources")` returns "The files that the operator gives the run, such as page briefs, reference documents and the company's rules, as reference data.", and the existing About tests pass.
  - [ ] Every existing test of `go test ./...` still passes unchanged.
- **Named test:** schema/resources_source_test.go: TestResourcesIsASourceForEveryAgentLoopAndReviewer
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Add a built-in graph source `resources`: the files an operator gives a run (page briefs, reference documents, the company's rules). Any agent node, any loop (its implementer) and any reviewer may declare it in `input`, wherever it stands: top level, inside a foreach body, before or after the grade, scratch or not.

Test first, in a new file `schema/resources_source_test.go` (package `schema`), using the helpers the other tests of `schema/graph_types_test.go` use (`ParseGraph`, `typed(...)`):

- `TestResourcesIsASourceForEveryAgentLoopAndReviewer`: a graph where a top-level agent node (not scratch), a loop, a reviewer of that loop and an agent inside a foreach body each list `resources` in `input` parses with no error. Model the loop, reviewer and foreach shapes on existing graph tests in `schema/` (for example `TestOnlyALoopAndItsReviewersReadTheScreens`, `graph_foreach_test.go`). On the parent commit it fails with `input resources is neither a node nor a built-in source`.
- `TestANodeMayNotBeNamedResources`: a graph with a node `id: resources` fails `ParseGraph` with an error that contains `node resources: the id is a built-in source's name`.
- `TestResourcesStandsJustBeforeProject`: `BuiltinSources()` ends with `scenarios`, `scenario_steps`, `resources`, `project`, and has 19 entries.
- `TestAboutSaysWhatResourcesHolds`: `AboutSource("resources")` equals the sentence below.

Code:

- `schema/graph_types.go`: add a constant `SourceResources = "resources"` with a comment (the files an operator gives a run, which every agent node, loop and reviewer may read wherever it stands). In `BuiltinSources()` put `SourceResources` between `SourceScenarioSteps` and `SourceProject`. Do not add it to `loopSources` and add no placement rule to `CheckTypes`: it needs none. The existing check for a node id equal to a built-in source gives the refusal. No other source's rule or message changes.
- `schema/about.go`: add to `aboutSources` the entry `SourceResources: "The files that the operator gives the run, such as page briefs, reference documents and the company's rules, as reference data."`
- `docs/architecture.md`, §Contracts: in the list of built-in sources (the line that ends `scenarios`, `scenario_steps`; `BuiltinSources()`) add `resources` after `scenario_steps`, and add one sentence: `resources` is the files an operator gives a run; every agent node, every loop (its implementer) and every reviewer may declare it, wherever it stands: at the top of the graph, inside a foreach body, before or after the grade, scratch or not. Do not add `project` to that list.

Do not change `schema/change_graph_test.go` (it pins `project` last) or any other existing test. `go.mod` gains no dependency.

## resources-input-T002: An optional `resources_sha256` in the run record

- **Acceptance criteria:**
  - [ ] A run record with `resources_sha256` set to 64 lowercase hex characters validates against `ygg.run-record/v1`, and the same record without the field validates too.
  - [ ] A run record with `resources_sha256` set to `"abc"`, or to 64 uppercase hex characters, is refused.
  - [ ] `resources_sha256` is not in `required`; `brief_sha256` and `config_sha256` stay plain strings, and every existing test still passes.
- **Named test:** schema/run_record_resources_test.go: TestARecordMayHoldTheResourcesHash
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

The run record (`ygg.run-record/v1`, file `schema/run-record.schema.json`) gains an optional property `resources_sha256`: the SHA-256 hash of the run's resource files.

Test first, in a new file `schema/run_record_resources_test.go` (package `schema`). Start from the fixture `run-record-ok-empty-run.json` (read with `readFixture`, as `recordWith` in `schema/run_record_scenarios_test.go` does), set or remove the field, and call `Validate(ContractRecord, raw)`:

- `TestARecordMayHoldTheResourcesHash`: the record with `resources_sha256` = 64 lowercase hex characters (for example `strings.Repeat("a1", 32)`) validates; the record without the field validates. On the parent commit the first case fails, since `additionalProperties` is false.
- `TestARecordRefusesABadResourcesHash`: `"abc"`, 64 uppercase hex characters, and a 63- or 65-character string are each refused.

Code: in `schema/run-record.schema.json`, add to the top-level `properties`, next to `brief_sha256`: `"resources_sha256": { "$ref": "#/$defs/sha256", "description": "The SHA-256 of the run's resource files." }`. The schema's `$defs/sha256` already holds `^[0-9a-f]{64}$`. Do not add it to `required`. Do not change `brief_sha256`, `config_sha256`, the required fields, the ledger event schema, the score schema or any other file under `schema/`. Change no Go file: `schema/run_record.go` holds no field for the record's hashes.

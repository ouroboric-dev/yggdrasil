---
title: "A built-in graph input for the operator's resource files delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in gungnir docs/architecture.md §Contracts
  - Will read: `BuiltinSources()` in `schema/graph_types.go` holds a new built-in source `resources` (a constant `SourceResources = "resources"`): the files an operator gives a run. It stands just before `project`, so the fixed order ends `scenarios`, `scenario_steps`, `resources`, `project`. `project` stays last, and the test that pins `project` last does not change. The other 18 sources keep their names, their meanings and their order relative to each other.
- **R2** (added), in gungnir docs/architecture.md §Contracts
  - Will read: `Graph.CheckTypes` (and so `ParseGraph`) accepts `resources` in the `input` of every agent node, every loop (its implementer) and every reviewer, wherever it stands: at the top of the graph, inside a foreach body, before or after the grade, in a scratch agent or not. Example: a graph in which a top-level agent node, a loop, a reviewer of that loop and an agent inside a foreach body each list `resources` in `input` passes the check with no error. Today the check refuses the same graph with `node <id>: input resources is neither a node nor a built-in source`.
- **R3** (added), in gungnir docs/architecture.md §Contracts
  - Will read: `Graph.CheckTypes` refuses a graph with a node whose id is `resources`. The error is `node resources: the id is a built-in source's name`, the same as for any node id that equals a built-in source's name.
- **R4** (added), in gungnir docs/architecture.md §Contracts (the About text, schema/about.go)
  - Will read: The About text holds a sentence for `resources`. `AboutSource("resources")` returns "The files that the operator gives the run, such as page briefs, reference documents and the company's rules, as reference data." The About tests that require a sentence for every source of `BuiltinSources()` pass.
- **R5** (added), in gungnir schema/run-record.schema.json (ygg.run-record/v1)
  - Will read: `ygg.run-record/v1` has an optional property `resources_sha256`: the SHA-256 hash of the run's resource files, a string that matches `^[0-9a-f]{64}$` (the pattern of `ygg.grade.brief_sha256` in `schema/ledger-event.schema.json`). It is not in `required`. A run record with `resources_sha256` set to 64 lowercase hex characters validates. The same record without the field also validates. The schema refuses a record with `resources_sha256` set to `"abc"` or to 64 uppercase hex characters. `brief_sha256` and `config_sha256` keep their form (any string), and the required fields do not change.
- **R6** (modified), in gungnir docs/architecture.md §Contracts
  - Will read: Every agent node, every loop (its implementer) and every reviewer of a graph declares `output`, one contract of `Contracts()`, and may declare `input`: node ids (that node's output) or the built-in sources (`brief`, `decisions`, `task`, `change`, `open_findings`, `check_results`, `rejection`, `refusal`, `record`, `date`, `design_input`, `earlier_ui`, `screens`, `realm_rules`, `api_contract`, `scenarios`, `scenario_steps`, `resources`; `BuiltinSources()`). `resources` is the files an operator gives a run. Every agent node, every loop (its implementer) and every reviewer may declare it, wherever it stands: at the top of the graph, inside a foreach body, before or after the grade, scratch or not.
  - Reads now: Every agent node, every loop (its implementer) and every reviewer of a graph declares `output`, one contract of `Contracts()`, and may declare `input`: node ids (that node's output) or the built-in sources (`brief`, `decisions`, `task`, `change`, `open_findings`, `check_results`, `rejection`, `refusal`, `record`, `date`, `design_input`, `earlier_ui`, `screens`, `realm_rules`, `api_contract`, `scenarios`, `scenario_steps`; `BuiltinSources()`).
- **R7** (modified), in v0 spec §4.2, Typed nodes (in the umbrella; updated by hand outside this run)
  - Will read: Each agent node, each loop's implementer and each reviewer MUST declare its inputs (`input:`, a list of named contracts) and exactly one output contract (`output:`). An input is an earlier node, which stands for its output, or a built-in source: `brief`, `decisions` (§7.2), `task`, `change`, `open_findings`, `check_results` (§9.5), `rejection`, `refusal`, `record` (§10.2), `design_input` (the run's design input, §4.1; only a scratch agent MAY declare it), `earlier_ui` (the UI designs the product already has; only a scratch agent MAY declare it), `realm_rules` (the rules of the realms the run builds in, below; only a scratch agent MAY declare it), `screens` (the pictures of a task's screens, below; for a loop node and its reviewers), `resources` (the files that the operator gives the run, such as page briefs, reference documents and the company's rules; every agent node, loop and reviewer MAY declare it, wherever it stands) and `date`.
  - Reads now: Each agent node, each loop's implementer and each reviewer MUST declare its inputs (`input:`, a list of named contracts) and exactly one output contract (`output:`). An input is an earlier node, which stands for its output, or a built-in source: `brief`, `decisions` (§7.2), `task`, `change`, `open_findings`, `check_results` (§9.5), `rejection`, `refusal`, `record` (§10.2), `design_input` (the run's design input, §4.1; only a scratch agent MAY declare it), `earlier_ui` (the UI designs the product already has; only a scratch agent MAY declare it), `realm_rules` (the rules of the realms the run builds in, below; only a scratch agent MAY declare it), `screens` (the pictures of a task's screens, below; for a loop node and its reviewers) and `date`.
- **R8** (added), in gungnir docs/architecture.md §Contracts
  - Will read: Nothing else changes. The 18 existing built-in sources keep their rules on where each may stand: `task` only inside a foreach body; `change`, `open_findings`, `check_results`, `screens`, `api_contract` and `scenarios` only for a loop and its reviewers; `record` only after the grade; `realm_rules`, `design_input`, `earlier_ui` and `project` only for a scratch agent; `scenario_steps` only for an agent whose output is `ygg.scenarios/v1`. The check still accepts every graph it accepts today, and still refuses every graph it refuses today with the same message. Every run record valid today stays valid. The ledger event schema, the score schema and every other file under `schema/` except `run-record.schema.json` stay as they are. `brief` stays one text. `go.mod` gains no module dependency. Every gungnir test that passed before still passes, and no test of an existing source changes to accept other behaviour.
- **R9** (added), in gungnir docs/architecture.md §Contracts
  - Will read: Test first: a new test in `schema/` declares `resources` in an agent node's `input`. On the parent commit it fails with `input resources is neither a node nor a built-in source`. After the change it passes. New tests also cover R2, R3, R4 and R5.

## Leaves

The leaves the change touches:

- engine/gungnir

## Notes

- R1 places `resources` just before `project`, by the owner's decision q1.
- R5 adds the field to the run record schema only, by decision q2. The run state is a Go type in Odin, so its field belongs to B-558. The hash pattern follows decision q3.
- R4 uses the sentence of decision q5.
- R7 records the changed text of the umbrella's v0 spec, by decision q4. The umbrella is not edited in this run, and a person updates its spec by hand outside the run. The spec's list does not name `api_contract`, `scenarios`, `scenario_steps` or `project` today either. R7 adds only `resources`.
- R1 and R2 come from the proposal's first decision (B-556, 2026-12-23), R5 from its second, and the limit to gungnir from its third.
- R3 needs no new check code: `CheckTypes` already refuses a node id that is in `BuiltinSources()`, so adding `resources` there (R1) gives the refusal and its message.
- The architecture list in R6 does not name `project` today. R6 leaves that as it is and only adds `resources`.
- The change edits `schema/**`, which `guardrails.yaml` guards ("every contract and file format"), so the run stops for a person's approval. That stop is expected.
- The run record schema says it mirrors Odin's metrics output. Odin does not write `resources_sha256` until B-558, so a parity check may flag the new optional field.
- `voluspa` and the libraries are not in the copy, so this delta could not check whether a library graph uses `resources` as a node id.

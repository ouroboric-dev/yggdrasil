---
title: "A built-in graph input for the operator's resource files proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

An operator cannot give a run reference files, such as page briefs, reference documents and the company's rules. Today the brief is one text, and later sessions see only what earlier sessions wrote from it. No graph input stands for such files. The factory is generic, so what differs between products has to come in as inputs. This change is the first of four steps (B-556, then B-557, B-558 and B-559). It only adds the name `resources` to the graph contract, and a place for the files' hash in the run record. It does not give a run any files yet: that is B-558, in Odin.

## What changes

- A graph may name a new built-in source, `resources`, in the `input` of a node: the files an operator gives a run.
- Every agent node, every loop (its implementer) and every reviewer may declare `resources`, wherever it stands: at the top of the graph, inside a foreach body, before or after the grade, scratch or not.
- The graph check accepts a graph that declares `resources` in any of these places. Today it refuses one with the message that the input is neither a node nor a built-in source.
- A node whose id is `resources` is now refused, as is any node id that equals a built-in source's name.
- The graph editor's words (the About text) carry a sentence for `resources` that says what the source holds.
- A run record (`ygg.run-record/v1`) may hold an optional field `resources_sha256`, the hash of the run's resource files. A record without it stays valid.
- The leaf's architecture notes list `resources` among the built-in sources and say that every agent node, loop and reviewer may declare it.

## What does not change

- The 18 built-in sources that exist today keep their names, their meanings and the rules on where each may stand (for example `task` only inside a foreach body, `realm_rules` and `project` only for a scratch agent, `record` only after the grade).
- Every graph that the check accepts today is still accepted, and every graph it refuses today is still refused with the same message.
- The run record's required fields and the form of `brief_sha256` and `config_sha256` stay as they are. Every run record valid today stays valid.
- The ledger event schema, the score schema and every other contract under `schema/` stay as they are.
- The brief (`brief`) stays one text, and `--brief` does not change.
- No other leaf, library, realm or the umbrella is edited, and gungnir gains no module dependency.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test written first fails on the current code because a graph whose agent node declares `resources` is refused as neither a node nor a built-in source.
- After the change, a graph in which a top-level agent node, a loop, a reviewer of a loop and an agent inside a foreach body each declare `resources` passes the graph check.
- After the change, a graph with a node whose id is `resources` is refused with the message that the id is a built-in source's name.
- The list of built-in sources holds `resources`, and the About text has a non-empty sentence for it.
- A run record with `resources_sha256` set validates against `ygg.run-record/v1`, and the same record without it validates too.
- Every test of gungnir that passed before the change still passes, with no test of an existing source changed to accept other behaviour.

## Risks

- Every file under `schema/` is guarded by the leaf's `guardrails.yaml` ("every contract and file format"), so this change stops the run for a person's approval. That stop is expected.
- A test pins the order of the built-in sources: it wants `project` last. Where `resources` goes in the fixed order decides whether that test changes (see q1).
- The About tests require a sentence for every built-in source. A missing sentence for `resources` fails them.
- Any graph elsewhere (a library graph or a step) that uses `resources` as a node id would be refused once the name is taken. None was found in the copy, but `voluspa` and the libraries are not in it.
- Other leaves (Odin, jormungandr) pin gungnir at a commit. Until their pins move, they do not see the new source. That is by design: B-557 to B-559 follow.
- The run record schema says it mirrors Odin's metrics output unchanged. A new optional field there that Odin does not write yet is valid, but a parity check that compares the two may flag it.

## Decisions

- **Decided 2026-12-23:** Add a built-in source `resources`, the files an operator gives a run, that every agent node, loop and reviewer may declare wherever it stands.
  The backlog item B-556 records this fix as decided with the founder on 2026-12-23, so that what differs between products can come in as inputs.
- **Decided 2026-12-23:** The run state and the run record may hold `resources_sha256`, the hash of the resource files.
  The backlog item B-556 records this as part of the fix decided with the founder on 2026-12-23.
- **Decided 2026-12-23:** This change is only the first of four steps; filling the source, the steps that read it and the library graphs are B-557, B-558 and B-559, each after the one before has merged and its pin has moved.
  The backlog item states this order, and its rules limit the change to the leaf gungnir.

## Open questions

- **q1:** Where does `resources` go in the fixed order of the built-in sources? Last, after `project` (which changes the test that pins `project` last), or just before `project`, or next to `brief`?
  (Who can answer: The owner of gungnir.)
- **q2:** The item names "the schemas of the run state", but the copy has no run state schema in gungnir. The run state is a type in Odin (`odin/internal/run/state.go`), which already holds `brief_sha256`, `design_sha256` and `earlier_ui_sha256`. Odin is outside this change. Is the run state part done by the run record field alone here, and the run state field left to B-558 in Odin?
  (Who can answer: The founder, who decided the fix.)
- **q3:** Should `resources_sha256` in the run record be any string, like `brief_sha256` there today, or be held to a 64-character lowercase hex hash, like `ygg.grade.brief_sha256` in the ledger event schema?
  (Who can answer: The owner of gungnir.)
- **q4:** The product spec (`docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md`, "Typed nodes") lists the built-in sources and is in the umbrella, which this change may not edit. Who updates the spec to name `resources`, and when?
  (Who can answer: The founder, or whoever owns the spec.)
- **q5:** What exact sentence should the About text give for `resources`? For example: "The files that the operator gives the run, such as page briefs, reference documents and the company's rules, as reference data."
  (Who can answer: The owner of gungnir.)

## Notes

- Read in the copy: `engine/gungnir/schema/graph_types.go` (18 built-in sources, `project` last, and the rules on where each may stand), `schema/about.go` (one sentence per source), `schema/run-record.schema.json` (`brief_sha256` is an optional plain string; `additionalProperties` is false, so a new field must be added there), `docs/architecture.md` (the list of sources), and `guardrails.yaml` (`schema/**` guarded).
- Not found in the copy: a run state schema in gungnir. The run state exists as a Go type in Odin only (see q2).
- Not in the copy: `voluspa` and the libraries, so whether any library graph uses `resources` as a node id could not be checked.
- Seen on the way, not part of this change: the run record schema has no `design_sha256` or `earlier_ui_sha256`, though Odin's run state holds both.

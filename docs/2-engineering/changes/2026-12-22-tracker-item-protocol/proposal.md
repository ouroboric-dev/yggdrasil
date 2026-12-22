---
title: "Tracker item and adapter protocol in Gungnir proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The accepted tracker adapters design (2026-12-22, §5.1, §5.2, §5.4) puts every task tracker behind one work item and one protocol, so that ygg never asks which tracker it talks to and anyone can write an adapter in any language. Gungnir is where the design places the item, the protocol's schemas and the stage map, because third parties need them without Odin. Today Gungnir has none of them. It has only Tracker, whose one method Board() shows the factory's own tasks in six columns and writes nothing. This change is step 1 of the design's order of work (backlog item B-525). Bifrost's adapters and Odin's ygg backlog are built on it.

## What changes

- Gungnir defines a tracker work item, as a JSON Schema and a Go type. Its required fields are ref, key, title, body, state and stage. Its optional fields are url, parent, depends_on, priority, labels, type and approved (who approved it and when).
- An item's stage is one of triage, ready, active, review, done or dropped. Any other value is refused. state, priority, labels and type hold the tracker's own words, unchanged.
- Gungnir computes an item's revision from its title and body only. Two items with the same title and body have the same revision; a change to any other field leaves the revision as it was.
- Gungnir defines the adapter protocol: one request and one answer, each carrying a protocol version, as JSON Schemas and Go types.
- The protocol has five operations: describe, get, list, report and create.
- describe answers the protocol versions the adapter speaks, the tracker's type, which optional item fields it supports, whether it can comment, move and create, and whether the tracker is public: yes, no or unknown.
- get asks for one item by key. list asks for every item in the states given, and an answer that cannot be completed is a failure as a whole, not a partial list.
- report carries an id of its own, a comment, and optionally a state to move to together with the state the item is expected to be in.
- create carries an id of its own, a title, a body and the state to create in, and optionally labels, type, parent and depends_on.
- An item on the wire, in a request or an answer, has no stage. An adapter speaks only in the tracker's state words.
- Errors are part of the answer, one of seven kinds: not found, credential refused, rate limited, unreachable, unsupported, moved, invalid.
- Gungnir defines the stage map: for each stage, the list of tracker states that belong to it. The first state listed is the one a move to that stage sets. A state that is listed under two stages makes the map invalid.
- Applying the stage map to an item from the wire gives a full item with its stage. A state the map does not name is an error, never the ready stage.
- Each new behaviour comes with tests, written first and seen to fail for the reason the item gives.

## What does not change

- Tracker and its one method Board() stay exactly as they are, with Board, Card and Column: six columns in reading order and the same Validate, Counts and Summary.
- The existing tests in tracker_test.go pass unchanged.
- Every existing schema in schema/ keeps its content and its $id; the new schemas are new files beside them, with $id under the same base.
- The existing agent-adapter contract (schema.Adapters and the agent package) keeps its names and behaviour. The new tracker adapter protocol does not reuse or change it.
- No other leaf, library, realm or the umbrella changes: Odin, Gleipnir and Jormungandr are not touched, and no ygg command, config section or adapter is added.
- Gungnir gains no new module dependency.
- guardrails.yaml and every other guardrail (approval points, sandbox settings, policies, security tests) stay as they are.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test shows that an item missing any one of ref, key, title, body, state or stage is refused by its schema and by the Go type's check.
- A test shows that an item whose stage is not one of triage, ready, active, review, done or dropped is refused.
- A test shows that two items with the same title and body but different other fields have the same revision.
- A test shows that changing an item's title or its body changes its revision.
- A test shows that a request and an answer without a protocol version are refused, for each of describe, get, list, report and create.
- A test shows that an item on the wire that carries a stage is refused.
- A test shows that an answer naming an error outside the seven kinds (not found, credential refused, rate limited, unreachable, unsupported, moved, invalid) is refused, and that each of the seven is accepted.
- A test shows that a describe answer accepts only yes, no or unknown for whether the tracker is public.
- A test shows that a stage map listing one state under two stages is refused.
- A test shows that applying a stage map to a wire item whose state the map names gives an item with that state's stage.
- A test shows that applying a stage map to a wire item whose state the map does not name returns an error and no item, and never the ready stage.
- A test shows that the state a move to a stage sets is the first state listed for that stage.
- The tests in tracker_test.go and every other existing test of the gungnir leaf pass unchanged.
- No file outside engine/gungnir changes, and go.mod lists no new dependency.

## Risks

- The leaf's guardrails.yaml guards schema/** (every contract and file format). The new schema files fall under it, so the run stops for a person to approve them. That stop is expected and must not be planned around.
- The schema package already uses the word adapter for agent adapters (schema.Adapters, adapters.go). New tracker names could be confused with them or collide with them.
- Every embedded schema in schema/ is a resource of one compiler, so a new schema with a bad $id or a name clash breaks the compiling of every schema.
- The protocol is the part the design calls hard to change once others write adapters. A field shape chosen here (approved, the error form, the version) binds Bifrost and third parties later.
- The revision's exact algorithm and encoding become a contract once Odin stores revisions. Changing it later would make every stored item look changed.
- The design (§5.4) proposes that list leaves out an item with an unmapped state and counts it, while this item says an unmapped state is an error. Building the wrong one here would make later Odin work disagree with the design.

## Decisions

- **Decided 2026-12-22:** The item, its revision, the protocol, its errors and the stage map live in Gungnir, beside tracker.go and in schema/. Tracker.Board() stays as it is.
  The request names those places, and the accepted design puts the item and the protocol's schemas in Gungnir so third parties need no Odin.
- **Decided 2026-12-22:** The revision is a hash of title and body only, computed by Gungnir, not sent by an adapter.
  The request says so, following design §5.1: the factory's own status updates do not change it and no adapter can get it wrong.
- **Decided 2026-12-22:** An item on the wire has no stage, and a state the stage map does not name is an error, never ready.
  The request says so: an adapter speaks only in state words, and only Gungnir's map turns them into stages.
- **Decided 2026-12-22:** The conformance suite, configuration, commands and adapters are left out.
  The request says they are not in this item; the suite is B-526.

## Open questions

- **q1:** Which hash and which encoding should the revision use (for example SHA-256 in hex, with a prefix such as sha256:), and how are title and body joined before hashing so that moving text between them changes the revision?
  (Who can answer: The founder, or the owner of Gungnir's contracts.)
- **q2:** What is the first protocol version called, and in what form (a number such as 1, or a name such as ygg.tracker/v1 like the other contracts)?
  (Who can answer: The founder, or the owner of Gungnir's contracts.)
- **q3:** What shape does approved take: who as free text or an account name, and when as an RFC 3339 timestamp or a date?
  (Who can answer: The founder.)
- **q4:** Design §5.4 proposes that list, when it meets an item whose state the map does not name, leaves it out and says how many it left out. Does this item build that counting when the map is applied to a list, or only the per-item error, leaving the list rule to Odin?
  (Who can answer: The founder, or whoever plans the Odin item layer.)
- **q5:** Does the stage map get its own JSON Schema file in this item, even though the umbrella.yaml tracker section that will hold it is configuration and out of scope? Must the map name all six stages, or may some be left out, as the design's example leaves out active and review?
  (Who can answer: The founder.)
- **q6:** Should Gungnir's docs/architecture.md, which lists what the leaf defines, gain a line for the item and the protocol in this change, or later?
  (Who can answer: The owner of Gungnir's docs.)
- **q7:** What names should the new types and schema files use, given that the schema package already uses adapter for agent adapters? For example tracker-item and tracker-protocol.
  (Who can answer: The owner of Gungnir's contracts.)
- **q8:** Should the moved error carry the state the item is in now, so a caller of report can tell a person what happened?
  (Who can answer: The founder.)

## Notes

- The project copy holds the accepted design at docs/1-product/design/2026-12-22-tracker-adapters-design.md; the brief's link points to it. It also mentions a 60-second limit on an adapter and an idempotent id for report and create; the limit belongs to how ygg runs an adapter and is not part of this item.
- The change touches schema/, which the leaf's guardrails.yaml guards, so a person must approve it during the run.
- The brief and design §5.2 both list the errors; the design says 'moved by someone else' where the brief says 'moved'. This proposal uses the brief's word.

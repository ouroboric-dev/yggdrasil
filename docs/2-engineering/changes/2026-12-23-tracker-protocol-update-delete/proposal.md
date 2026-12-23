---
title: "Tracker protocol: add, update and delete proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The accepted tracker adapters design (§5.2, decided 2026-12-22) now gives the tracker adapter protocol six operations: describe, get, list, add, update and delete. Gungnir's protocol still has the older report and create. Report was shaped around what a run says, not around what a tracker holds. No adapter exists yet, so the protocol can change now and still be version 1. Odin's `ygg backlog` (B-527) depends on this change.

## What changes

- Today the protocol has five operations: describe, get, list, report and create. After the change it has six: describe, get, list, add, update and delete.
- The operation create is named add. What it carries and answers stays as create has it now: an id of its own, a title, a body, a state, and optionally labels, dependencies, type and parent. It answers the new item.
- The operation report is gone. The operation update takes its place. It names an item by its key and holds at least one of these: a new title, a new body, a new state with an optional expected state, and a comment with an id of its own.
- An update with an expected state changes nothing when the item is no longer in that state, and answers the error moved with the state the item is in now, as report does today.
- A new operation delete names one item by its key and removes it.
- Two new error kinds join the seven of today: unknown_state, which may list the states the tracker has when the adapter knows them, and transition_refused.
- The describe answer says, in its abilities, whether the adapter can comment, edit the title and body, change the state, add and delete. Today it says only comment, move and create.
- The protocol's schema (`tracker-protocol.schema.json`, `ygg.tracker-protocol/v1`) accepts the new requests, answers and errors, and refuses report and create.
- The conformance suite (`trackertest`) runs add, update and delete in place of create and report, and adds the cases of design §6 that are missing: an unknown state and a refused transition are told apart, a delete removes the item or says it cannot, and each ability that describe claims has a passing case.
- Gungnir's architecture page names the six operations and the nine error kinds.

## What does not change

- The protocol version stays 1, and the schema's title stays `ygg.tracker-protocol/v1`.
- describe, get and list keep their requests and answers, apart from the abilities that describe reports.
- The seven error kinds of today keep their names and meaning. moved still requires the state the item is in now.
- Every request may still carry the optional target (scope and URL), and a credential is never part of a request.
- The credential still reaches the adapter only in `YGG_TRACKER_TOKEN`, and the suite still checks it appears in no output.
- The tracker item (`ygg.tracker-item/v1`), the item on the wire with no stage, the stage map (`ygg.tracker-stages/v1`) and their schemas do not change.
- The suite's other cases keep their meaning: required fields, a list over several pages, a refused write, the error cases, the credential redirect, hostile body text and read after write.
- The suite still runs the adapter as a program, one request per run, and ends it after 60 seconds or a shorter Config.Timeout. A case that setup cannot provoke is still skipped, never passed.
- The board (`Tracker`, `Board`, `Card`, `Column`) is not touched.
- No other leaf, library, realm or the umbrella is edited, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A request with op add, update or delete that follows the protocol passes the schema check, and a request with op report or create is refused.
- An update request with a key and none of title, body, state or comment is refused by the schema.
- An update request that has an expected state but no state is refused by the schema.
- A delete request with only a version, an op and a key passes the schema check.
- A failed answer with error kind unknown_state passes the schema check both with a list of states and without one.
- A failed answer with error kind transition_refused passes the schema check.
- A describe answer whose abilities lack any of comment, edit, change state, add or delete is refused by the schema.
- The schema accepts exactly nine error kinds, and the Go list of error kinds holds the same nine in the same order.
- The protocol version constant is still 1.
- Each new test was seen to fail before the change for the reason the item gives, and passes after it.
- The suite's sample adapter passes every case of the suite, and a sample adapter broken for each new case fails that case.
- The suite has cases for update, delete, unknown_state against transition_refused, and the abilities describe claims.
- The architecture page names add, update and delete and no longer names report or create as operations.
- All tests of the gungnir leaf pass.

## Risks

- The schema file lies under `schema/**`, which gungnir's `guardrails.yaml` guards. The change must edit it, so the run stops there for a person to approve.
- Tests pin the old behaviour and must change with it: the protocol constants, the schema tests that accept each operation and accept only the seven error kinds, the suite's sample adapter and its broken variants (report-once, create-once), and the docs test that reads the architecture page.
- The suite's Setup interface is what an adapter author implements. To check a delete, or an edit of title and body, the suite may need more from it than state and comments. Widening it changes a public contract of gungnir.
- A refused transition may not be possible to provoke on every tracker. If setup cannot provoke it, the case must be skipped, never passed.
- Gleipnir's sandbox test holds a describe request as its valid fixture of `ygg.tracker-protocol/v1`. It stays valid only while the describe request is unchanged.
- Odin's `ygg backlog` (B-527) is to be built on this protocol. A shape chosen here that differs from design §5.5 would push a change of the protocol later, when adapters exist.

## Decisions

- **Decided 2026-12-23:** The protocol version stays 1, and report and create are removed with no alias
  The item says so: no adapter exists yet, so no one relies on the old operations
- **Decided 2026-12-23:** An update must hold at least one of title, body, state and comment, and the expected state is optional and goes with a new state
  The item names these fields and the rule of at least one
- **Decided 2026-12-23:** unknown_state may carry the tracker's states, and leaves them out when the adapter does not know them
  The item says the states are given when known
- **Decided 2026-12-23:** The change stays in the leaf gungnir and adds no module dependency
  The rules of the change say so, and no other leaf uses the protocol's requests and answers

## Open questions

- **q1:** What are the names of the five abilities in the describe answer? Today they are comment, move and create. Should they become comment, edit, state (or move), add and delete, or other words?
  (Who can answer: The owner of gungnir, or the author of the tracker adapters design.)
- **q2:** Does transition_refused carry the tracker's reason in a field of its own, or in the error's message? Design §5.2 proposes that it carries the reason, but the item does not say where.
  (Who can answer: The owner of gungnir, or the author of the tracker adapters design.)
- **q3:** What does a successful update answer, and what does a successful delete answer: only the version and the op, as report does today, or the item after the update?
  (Who can answer: The owner of gungnir, with the maker of `ygg backlog` (B-527).)
- **q4:** May the suite's Setup interface grow, so that the suite can check that a delete removed the item, that an edit changed the title and body, and so that it can provoke a refused transition? Or must these cases rely on get, and be skipped where get cannot show it?
  (Who can answer: The owner of gungnir.)
- **q5:** Should the suite's case names that hold the old operations (report-once, create-once, move-skipped) be renamed after update and add? Adapter authors see these names.
  (Who can answer: The owner of gungnir.)
- **q6:** When an adapter says in describe that it cannot do an operation, should it answer unsupported to that operation, and should the suite check this?
  (Who can answer: The owner of gungnir.)

## Notes

- No other leaf in the copy uses the protocol's requests and answers. Odin's tracker package implements the board, not the protocol. Gleipnir only holds a describe request as a valid fixture.
- Design §5.2 marks the extra content of unknown_state and transition_refused as proposed, not decided. The item takes the list of states for unknown_state. The reason for transition_refused is left as q2.
- The suite already has a move-skipped case, so the moved error on update keeps its existing check. The four distinct error cases of design §6 already exist.

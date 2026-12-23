---
title: "Tracker requests say which state words the project maps proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

Design §5.4 of the tracker adapters design says a GitHub issue's state is its one mapped label. But today a tracker request carries only the operation's own fields and an optional target (scope and URL). A get request carries no state word at all. So an adapter whose states share a space with other things, such as labels, cannot tell which words are states. The design already decided on 2026-12-23 that every request carries mapped_states. It also decided that an adapter ignores a request field it does not know. The protocol, its schema and the conformance suite in gungnir do not yet say either of these things.

## What changes

- Every tracker request, describe included, may carry a new optional field, mapped_states: every state word of every stage of the project's stage map, each once.
- mapped_states only tells an adapter which words are states. It never says which stage a word belongs to: ygg alone applies the map.
- The protocol's comments say that an adapter ignores a request field it does not know, and that a future field which must not be ignored needs a new protocol version (design §5.2).
- The tracker protocol schema's request definitions accept a field they do not name. The answer definitions stay strict.
- The conformance suite (trackertest) sends mapped_states on its requests, built from its setup's states.
- The conformance suite has a new case: the tracker also holds a label that is not in mapped_states, and the adapter still answers right. The case runs where the setup can provoke it. Otherwise it is reported as skipped.
- A test shows that an adapter which does not know mapped_states still answers a request that carries it.

## What does not change

- The tracker protocol version stays 1.
- An adapter that does not need mapped_states needs no change, and still passes the conformance suite.
- The answer definitions of the tracker protocol schema stay strict: an answer with a field they do not name is still refused. For example, an item with a stage is still refused.
- The operations (describe, get, list, add, update, delete), their own request fields, the target, the error kinds and the abilities an adapter claims stay as they are.
- ygg alone applies the stage map. No adapter learns which stage a state belongs to, and an item on the wire still carries no stage.
- The existing conformance cases keep their meaning, and a case that the setup cannot provoke is still reported as skipped, never as passed.
- No other leaf is edited: odin, which sends requests for ygg backlog, and bifrost's backlog adapter stay as they are.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test written before the change fails because a request cannot carry mapped_states, and it passes after the change.
- The tracker protocol schema accepts a request of each operation, describe included, that carries mapped_states.
- The tracker protocol schema accepts a request that carries a field it does not name.
- The tracker protocol schema still refuses an answer that carries a field it does not name.
- The protocol's comments say that an adapter ignores a request field it does not know, and that a field that must not be ignored needs a new protocol version.
- Every request the conformance suite sends carries mapped_states, with each state word once.
- The conformance suite has a case where the tracker holds a label that is not in mapped_states, and the case is skipped when the setup cannot provoke it.
- A test shows an adapter that does not know mapped_states answering a request that carries it.
- The tracker protocol version is still 1, and the whole gungnir test suite passes.

## Risks

- The schema file lies under schema/**, which gungnir's guardrails.yaml guards. The run stops there for a person to approve.
- Existing schema tests pin the old strict requests. 'extra field on describe' and 'add with stage' expect a request with an unnamed field to be refused, and they would no longer hold once requests accept unnamed fields.
- A request with a misspelled field, or with a stage, would now pass the schema. So the schema no longer catches those mistakes on requests.
- The suite's setup interface has no way today to put a label that is not a state on an item. Adding one to the interface breaks every adapter author's setup, such as bifrost's backlog setup, unless it is optional.
- The suite knows only the states of the items it seeded, not the project's whole stage map. So the mapped_states it sends may be smaller than a real project's.
- odin builds the requests ygg really sends. Until odin fills mapped_states, real adapters do not get it. That work is outside this change.

## Decisions

- **Decided 2026-12-23:** Add the optional request field mapped_states to every request, describe included, and keep the protocol version at 1.
  The backlog item B-574 asks for it, and design §5.4 decided it on 2026-12-23. An adapter that does not need it ignores it.
- **Decided 2026-12-23:** Request definitions in the schema accept fields they do not name. Answer definitions stay strict.
  The backlog item asks for it. It follows design §5.2's decision of 2026-12-23 that an adapter ignores a request field it does not know.
- **Decided 2026-12-23:** Change only the leaf engine/gungnir.
  The change request's rules allow one module, gungnir.

## Open questions

- **q1:** Two schema tests refuse a request with an unnamed field ('extra field on describe' and 'add with stage'). Should they be removed, or turned into tests that such a request is now accepted? Should anything still refuse a stage on a request?
  (Who can answer: The gungnir owner, who approves the guarded schema change.)
- **q2:** How does the suite's setup provoke a label that is not a state: a new optional ability that a setup may decline, or a change to the existing setup interface? A change that is not optional breaks existing setups.
  (Who can answer: The gungnir owner and the authors of adapters, such as bifrost's.)
- **q3:** 'Built from its setup's states': should mapped_states be the states of the items the suite seeded, or a full stage map that the setup gives?
  (Who can answer: The gungnir owner.)
- **q4:** Should mapped_states be refused when it is empty or names a word twice, the way list's states are? Or should it only be described as 'each once'?
  (Who can answer: The gungnir owner.)
- **q5:** odin sends ygg's real requests and does not fill mapped_states. Should a follow-up backlog item make odin send it?
  (Who can answer: The owner of the backlog and odin.)

## Notes

- Requests are built for real use in engine/odin (internal/backlog and internal/cli), not in gungnir. This change does not touch them, by the request's rules.
- bifrost's backlog adapter reads requests without refusing unknown fields, so it should already ignore mapped_states. That was read from the code, not run.
- The design doc already records both decisions this item carries out (§5.2 and §5.4, dated 2026-12-23).

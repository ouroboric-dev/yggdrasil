---
title: "ygg sends the mapped state words to an adapter proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

B-574 added an optional field, mapped_states, to every tracker request. It lists every state word of the project's stage map, each once. With it, an adapter can tell a state from another word the tracker holds, such as a GitHub label. But ygg does not fill it yet. Today every request ygg sends carries only the version, the operation's own fields and the target (scope and URL). So a real adapter never gets mapped_states, and an adapter that needs it, such as a GitHub one, cannot use it. Design §5.4 decided on 2026-12-23 that every request carries mapped_states.

## What changes

- Every request ygg sends to a tracker adapter carries mapped_states. This covers every operation: describe, get, list, add, update and delete.
- This holds for the requests of every ygg backlog command and for the requests a run makes, both when it starts with --item and when it later tells the tracker about the item.
- mapped_states holds every state word listed under tracker.stages in the project's umbrella.yaml, each word once.

## What does not change

- ygg alone applies the stage map. mapped_states only lists the words. It never says which stage a word belongs to.
- The tracker protocol version stays 1. Every other request field (the operation's own fields and the target with its scope and URL) is sent as it is today.
- How ygg reads and checks an adapter's answer stays the same, including the redaction of the token and the refusal of an item whose state the map does not name.
- What each ygg backlog command and each run does and prints stays the same. Only the request sent to the adapter gains a field.
- The format of umbrella.yaml and factory.yaml stays the same, and so do the checks on the stage map.
- No other leaf is edited. gungnir, which defines the protocol and its schema, and bifrost's adapters stay as they are.
- No path that odin's guardrails.yaml guards is touched, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A test written before the change fails because a request ygg sends carries no mapped_states, and it passes after the change.
- With a test adapter that records what it receives, each request of ygg backlog (list, show, add, update and delete, with their describe) carries mapped_states.
- With a test adapter that records what it receives, each request a run started with --item sends carries mapped_states.
- For a stage map such as {triage: `[open],` ready: `["ygg:ready"],` done: `[closed]},` the mapped_states sent is exactly open, ygg:ready and closed, each once.
- Each request ygg sends passes gungnir's tracker protocol schema check.
- The other fields of each request are the same as before the change.
- The whole odin test suite passes.

## Risks

- odin's go.mod pins a gungnir commit from 2026-12-23 (27a569af9137). The copy does not show whether that commit already has mapped_states. If it does not, odin must move its gungnir pin to the commit of gungnir #138. That is a version bump of an existing dependency, inside odin, and it may bring other gungnir changes with it.
- Existing odin tests may compare the exact bytes of a request. Those tests pin the old request and will need the new field.
- The order of the words is not set by the request. A test that pins one order could break if the order is chosen differently.
- An adapter that refuses unknown request fields would now fail. The protocol says an adapter ignores a field it does not know, and bifrost's adapters read requests without refusing unknown fields. That was read from the code, not run.

## Decisions

- **Decided 2026-12-23:** Every request ygg sends to an adapter, from ygg backlog and from a run, carries mapped_states built from tracker.stages in the project's umbrella.yaml.
  Backlog item B-575 asks for exactly this, and design §5.4 decided on 2026-12-23 that every request carries mapped_states.
- **Decided 2026-12-23:** Change only the leaf engine/odin.
  The change request's rules allow one module, odin. B-574 already made the protocol change in gungnir (gungnir #138).

## Open questions

- **q1:** In what order should the words of mapped_states go? For example, by stage in flow order (triage, ready, active, review, done, dropped) and then as listed under each stage, or sorted?
  (Who can answer: The odin owner.)
- **q2:** If odin's pinned gungnir does not yet have mapped_states, may this change move odin's gungnir pin to the commit of gungnir #138?
  (Who can answer: The odin owner.)
- **q3:** The schema refuses an empty mapped_states. Can a project's tracker.stages list no stage at all? If it can, should ygg leave the field out of the request then?
  (Who can answer: The odin owner, with the gungnir owner.)

## Notes

- From the code read: every request odin sends goes through one place, the adapter call in internal/backlog, which today sets only the version and the target. The ygg backlog commands and the run code (internal/cli) all go through it.
- The copy does not show which gungnir commit 27a569af9137 is. So it is not known whether odin's pinned gungnir already has the mapped_states field (see q2).
- B-530 in the backlog (bifrost's GitHub adapter) depends on this item: it wants the adapter to take the states from mapped_states.

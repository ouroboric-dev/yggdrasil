---
title: "A tracker request carries the operator's scope and URL proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The tracker adapter design (§5.2) says each request carries everything the adapter needs. Its §5.4 puts the board, repository or path (`scope`) and the tracker's URL in the operator's private config, `factory.yaml`. Today the tracker adapter protocol has no field for either. A request for describe, get, list, report or create can only hold its operation's own fields, and the schema refuses any other property. So `ygg` cannot tell an adapter which board or repository to use, or where the tracker is. B-525 left these out. This change, backlog item B-533, adds them before the conformance suite (B-526) is built on the protocol.

## What changes

- Each of the five requests (describe, get, list, report and create) may carry an optional object `target`.
- `target` may hold an optional string `scope`: the board, repository or path in the tracker, as the operator's config names it.
- `target` may hold an optional string `url`: the tracker's URL, as the operator's config names it.
- `tracker-protocol.schema.json` accepts `target` on every request and refuses any other property inside `target`.
- The Go request type `TrackerRequest` can hold `target`, writes it only when it is set, and reads it back unchanged.

## What does not change

- The protocol version stays 1 (`TrackerProtocolVersion`, and the schema's version constant).
- A request without `target` is written and accepted exactly as today; every request that is valid now stays valid.
- A credential is never part of a request: `target` has no field for a token, and the schema refuses one.
- Each operation's own fields, which are required and which are optional, stay as they are.
- The answers (`TrackerAnswer`, the answer part of the schema), the item on the wire, the seven error kinds and the stage map do not change.
- The contract name `ygg.tracker-protocol/v1` and the file name `tracker-protocol.schema.json` do not change.
- No other leaf, library, realm or the umbrella is edited, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A new test that sends each of the five requests with a `target` holding `scope` and `url` fails before the change because the schema refuses `target`.
- After the change, the schema accepts each of the five requests with a `target` holding `scope`, `url`, both or neither.
- After the change, the schema refuses a request whose `target` holds any property other than `scope` and `url`, such as a token.
- After the change, the schema refuses a `target` that is not an object, and a `scope` or `url` that is not a string.
- A `TrackerRequest` with a `target` is written to JSON with `target`, and read back strictly into an equal value; one without it is written without `target`.
- The schema accepts what the Go type writes for every request, with and without `target`.
- `TrackerProtocolVersion` is still 1, and all of gungnir's existing tests still pass.

## Risks

- `schema/**` is a path the leaf's `guardrails.yaml` guards. Changing `tracker-protocol.schema.json` stops the run for a person to approve; that stop is expected.
- Existing tests pin the exact JSON each request writes. If `target` is written when empty, those tests break and requests change on the wire.
- Odin reads gungnir's schemas. A request with `target` would be refused by an Odin built on the old schema; no adapter or caller sends one yet, so nothing breaks now.
- The architecture doc lists the protocol's types. If the doc is not updated, it will not mention `target`.

## Decisions

- **Decided 2026-12-22:** Every request takes an optional object `target` with only the optional strings `scope` and `url`, in both the schema and the Go type, and the test is written first.
  Backlog item B-533 asks for exactly this, so that a request carries what design §5.2 and §5.4 say the adapter needs.
- **Decided 2026-12-22:** The protocol version stays 1, and the credential stays out of every request.
  B-533 says so: no adapter exists yet, and design §5.4 gives the credential to the adapter through its environment, not a request.

## Open questions

- **q1:** May `scope` or `url` be an empty string, and may `target` be an empty object? The item says only "optional strings". The other request texts use a non-empty text type.
  (Who can answer: The owner of the tracker adapters design (the founder).)
- **q2:** Should the `url` be checked as a URL in the schema, or stay any string?
  (Who can answer: The owner of the tracker adapters design (the founder).)
- **q3:** Should the tracker protocol paragraph in gungnir's `docs/architecture.md` name the new `target`? The item names only the Go file and the schema.
  (Who can answer: The gungnir maintainer.)

## Notes

- The item names `tracker_protocol.go`. The leaf has two: the Go request type is in `tracker_protocol.go` at the leaf root, and the schema check is in `schema/tracker_protocol.go`. The tests are in `tracker_protocol_test.go` and `schema/tracker_protocol_test.go`.
- Today the request schema sets `additionalProperties: false` on each of the five requests, so a `target` is refused now. That is the failure the first test should show.
- Design §5.4 calls the factory.yaml shape "to be settled in the change proposal". Reading `scope` and `url` from factory.yaml and passing them is not part of this item; it belongs to the later items (B-527 and after).

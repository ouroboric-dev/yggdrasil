---
title: "A list answer can say how many items were left out proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The tracker adapters design (section 5.6) says that `list` on a `backlog.md` tracker leaves out items with no `Stage:` line and says how many it left out. Today the tracker protocol gives the adapter no place to say this. The answer to `list` holds only `version`, `op` and `items`, and `ygg` discards what an adapter writes to standard error. So the count is lost. No adapter exists yet, so the field can be added to protocol version 1 now.

## What changes

- The answer to `list` in the tracker adapter protocol (`ygg.tracker-protocol/v1`) may carry an optional field `left_out`: a whole number of 0 or more, the number of items the adapter holds and could not give.
- `tracker-protocol.schema.json` accepts a `list` answer with `left_out` of 0 or more, and refuses one with a negative, fractional or non-number `left_out`.
- The answer to `describe`, `get`, `add`, `update` and `delete` does not take `left_out`: the schema refuses it there.
- The Go type of the tracker answer (`TrackerAnswer`) can carry `left_out`, and what it writes for a `list` answer passes the schema.
- The leaf's architecture notes, where they describe the tracker protocol, name the new optional field of the `list` answer.

## What does not change

- The protocol version stays 1 (`TrackerProtocolVersion`), and the schema's title stays `ygg.tracker-protocol/v1`.
- A `list` answer without `left_out` stays valid, so every answer valid today stays valid.
- The `list` answer still requires `items`; an empty list is still written as `[]`.
- The requests of all six operations, the item on the wire, the nine error kinds and the failed answer stay as they are.
- The answers of `describe`, `get`, `add`, `update` and `delete` stay as they are.
- The tracker adapter suite (`trackertest`) and its sample adapter keep their cases and behaviour.
- No other leaf changes: `odin` (`ygg backlog list`) does not yet read or show the count.
- No module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A new test that a `list` answer with `left_out` of 2 is valid fails before the change, because the schema refuses the unknown field.
- After the change, `{"version":1,"op":"list","items":[],"left_out":2}` passes the tracker answer check.
- After the change, a `list` answer with `left_out` of 0 passes the tracker answer check.
- After the change, a `list` answer with `left_out` of -1, of 1.5 or of "2" fails the tracker answer check.
- After the change, a `get` answer that carries `left_out` fails the tracker answer check, and so does each of the other non-list answers.
- A `TrackerAnswer` for `list` with a left-out count of 3 is written with `"left_out":3`, and the written answer passes the tracker answer check.
- Every existing test of the `gungnir` leaf still passes.
- `TrackerProtocolVersion` is still 1.

## Risks

- `schema/tracker-protocol.schema.json` is under `schema/**`, which the leaf's `guardrails.yaml` guards. The change stops the run for a person to approve it. That stop is expected.
- Adding a field to the shared Go answer type could leak it into the JSON of other operations if it is not left out when unset; the test that each answer writes only its own fields would catch it.
- Tests that pin the exact JSON of a `list` answer could break if a count of 0 is written where it was not before.
- `odin` reads adapter answers for `ygg backlog`; it keeps working because the field is optional, but it will not show the count until a later change.

## Decisions

- **Decided 2026-12-23:** The answer to `list`, and no other answer, takes an optional `left_out`, a whole number of 0 or more.
  The request (B-564) asks for exactly this, to carry the count that design section 5.6 asks `list` to give.
- **Decided 2026-12-23:** The protocol version stays 1.
  The request says so: no adapter exists yet, so no adapter breaks.
- **Decided 2026-12-23:** The change stays in the leaf `engine/gungnir`.
  The request's rules allow one module only.

## Open questions

- **q1:** May a failed `list` answer (one with `error`) also carry `left_out`, or only a successful one? The request says 'the answer to list'; the design says a list that cannot be completed fails whole, which suggests only a successful one.
  (Who can answer: The owner of the tracker protocol (the `gungnir` maintainer).)
- **q2:** Should the Go answer type write `left_out` when the count is 0, or leave it out? Leaving it out keeps today's JSON unchanged, but then an adapter cannot say 'I checked and left out none'.
  (Who can answer: The `gungnir` maintainer.)
- **q3:** Should `ygg backlog list` (in `odin`) show the adapter's `left_out` count, the way it counts unmapped items on standard error today? That is another leaf and a separate change.
  (Who can answer: The owner of the backlog (Yggdrasil's maintainer).)
- **q4:** Should the tracker adapter suite (`trackertest`) check `left_out`, for example that it is never negative or appears only on `list`? The request does not ask for it.
  (Who can answer: The `gungnir` maintainer.)

## Notes

- The schema check already refuses a negative or non-integer value if `left_out` is typed as an integer with a minimum of 0; the protocol schema already does this for `versions`.
- The design document `docs/1-product/design/2026-12-22-tracker-adapters-design.md` already says `list` 'may say how many items it left out' (section 5.2 table) and marks the count as proposed in section 5.4. It lives outside the leaf and is not changed here.
- `odin`'s README says `ygg backlog list` already counts on standard error the items whose state the stage map does not name. That is ygg's own count, not the adapter's, and stays as it is.

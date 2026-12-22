---
title: "A conformance suite for tracker adapters proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The accepted tracker adapters design (2026-12-22) puts every tracker behind one protocol, which Gungnir now defines: the item, the stage map and the five operations describe, get, list, report and create. Today nothing checks that an adapter program keeps that protocol. Design §6 wants one suite that tests every adapter, ours or a third party's, against a real tracker seeded for the test. Without it, each adapter's faults show up only in a run, and an adapter written outside our repos cannot prove it works. The Bifrost adapters (B-529 to B-531) and `ygg backlog conformance` in Odin (B-527) wait for this suite.

## What changes

- Gungnir gains a conformance suite for tracker adapters: a Go package that runs any adapter program, in any language, through the protocol Gungnir already defines (one JSON request on standard input, one JSON answer on standard output).
- The suite also runs a setup program that the adapter's author supplies. The setup program seeds a scratch tracker for the test and, where it can, provokes faults such as a rate limit or a refused credential.
- The suite runs the cases of design §6: required fields are filled or the item is refused; a list over several pages is complete; a write the tracker refuses is reported as failed; a move is skipped when the item has moved; the same report or create id sent twice leaves one comment or one item; not found, credential refused, rate limited and unreachable are four different errors; the credential goes to the operator's host only and appears in no output; hostile body text stays data; each ability that describe claims has a passing case.
- Each case ends as passed, failed with the reason, or skipped with its name and the reason. A case the setup program cannot provoke is skipped and named, never passed.
- An answer that is missing, does not parse or does not match the protocol schema fails the case it belongs to.
- Gungnir's architecture document describes the suite, what it needs from an adapter's author, and how it reports.

## What does not change

- The tracker protocol stays at version 1: the five operations, the request with its optional `target`, the answer and the seven error kinds, in the Go types and in `tracker-protocol.schema.json`.
- The tracker item (`ygg.tracker-item/v1`), its revision and the stage map (`ygg.tracker-stages/v1`) stay as they are. The stage map's own cases (an unknown state, a state in two stages) stay Gungnir's own tests and are not part of the suite, as design §6 says.
- `Tracker.Board()` and the run's board (`Board`, `Card`, `Column`) stay as they are.
- The design-conformance review (`Conformance`, `ygg.conformance/v1`, the spec gate's `deviation_from`) is a different thing and stays as it is.
- No guarded path of the leaf changes: `gate.go`, `sandbox*.go` and `schema/**`.
- Gungnir adds no module dependency.
- No other leaf changes: Odin's `ygg backlog conformance` command (B-527) and the Bifrost adapters (B-529 to B-531) are later items.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test of the suite fails before the change because the suite does not exist, and passes after it.
- A sample adapter and setup program kept in the leaf's test data pass every case of design §6 that the setup can provoke.
- For each case of design §6, an adapter made to break that case makes the suite report that case as failed, with a reason that names the fault.
- When the setup program says it cannot provoke a fault, the suite reports the matching case as skipped, by name, and never as passed.
- An adapter whose answer does not parse, or is missing, fails the case that sent the request.
- The suite runs an adapter program written in any language, because it talks to it only through standard input and standard output.
- The leaf's existing tests, including the tracker protocol, item and stage map tests, pass unchanged.
- The leaf's `go.mod` lists no new dependency.
- No file under `schema/`, `gate.go` or `sandbox*.go` changes.

## Risks

- Neither the design nor the backlog defines the setup program's contract: how it is called, how it seeds, how it tells the suite which keys it seeded, how it provokes a fault and how it lets the suite inspect the tracker (for example to count comments). The proposal cannot settle it; see q1.
- If the setup contract or the suite's report needs a JSON Schema, putting it under `schema/` touches a guarded path and stops the run for a person.
- The credential case needs a host the suite can watch, and a redirect, to see where the credential goes. Against a real tracker the suite may not be able to observe this, so the case may be skipped for most adapters.
- The word conformance already names the design-conformance review in Gungnir. A reader may confuse the two.
- Running outside programs makes the suite's own tests slower and depend on building the sample adapter; a test that hangs on an adapter needs a time limit.
- Odin's `ygg backlog conformance` (B-527) will call this package. A report shape chosen now becomes a contract that Odin and third parties rely on.

## Decisions

- **Decided 2026-12-22:** The suite is a Go package in Gungnir that drives any adapter program, with a setup program the adapter's author supplies.
  The request (B-526) asks for it, and design §5.3 puts the conformance suite in Gungnir so that third parties need no Odin.
- **Decided 2026-12-22:** A case the setup program cannot provoke is reported as skipped and named, never as passed.
  The request says so, and design §6 says so.
- **Decided 2026-12-22:** The command `ygg backlog conformance` is not part of this change.
  The request changes the leaf `gungnir` only, and B-527 gives that command to Odin.

## Open questions

- **q1:** What is the setup program's contract? How the suite calls it (arguments, or JSON on standard input as the adapter does), how it seeds a scratch tracker, how it returns the keys and states it seeded, how it provokes each fault, how it says it cannot, and how the suite reads the tracker's state back (for example the number of comments on an item).
  (Who can answer: The founder, or the author of the tracker adapters design.)
- **q2:** Which cases are in the suite? Design §6 lists nine. The research brief (§5.7) also has "a read by key after a write shows the write", which design §6 does not list. Should it be in?
  (Who can answer: The founder.)
- **q3:** How does the suite test that the credential goes to the operator's host only, also after a redirect? Does the setup program supply a host and a redirect, does the suite run a host of its own, or is the case skipped unless the setup can arrange it? And under which environment variable does the suite hand the adapter its credential, given that B-527 says one fixed name that is not yet chosen?
  (Who can answer: The founder, with the owner of B-527.)
- **q4:** What does "hostile body text stays data" mean for an adapter, as a check: that a body with instructions, control characters or a closing fence comes back from get byte for byte after create, or something else?
  (Who can answer: The founder, or the author of the tracker adapters design.)
- **q5:** Does the suite end an adapter that runs too long, and with which limit? The design proposes 60 seconds for `ygg`, but does not say whether the suite applies it.
  (Who can answer: The founder.)
- **q6:** What shape does the suite's report have, since Odin's `ygg backlog conformance` will show it: only a Go value, or also a JSON format with a schema under `schema/` (a guarded path)?
  (Who can answer: The founder, with the owner of B-527.)
- **q7:** Should the suite also be runnable from Gungnir alone, as a small command or as a Go test helper, so a third party can run it before B-527 lands? The request asks only for a package.
  (Who can answer: The founder.)

## Notes

- B-525 (the item, the protocol, the stage map) and B-533 (the request's `target`) are already in the copy of `engine/gungnir`: `tracker_item.go`, `tracker_protocol.go`, `tracker_stages.go` and their schemas. The suite builds on them as they are.
- The copy has no setup program, no sample adapter and no scripted tracker. The design and the backlog do not define the setup program's interface.
- Design §6 calls `ygg backlog conformance <name>` a proposal; the backlog gives that command to Odin in B-527, so it is outside this change.
- Gungnir already uses the word conformance for the design-conformance review (`conformance.go`, `ygg.conformance/v1`). The new suite should be named so the two are not confused; the name is for a later step.

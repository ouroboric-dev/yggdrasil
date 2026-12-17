---
title: Delta for a Go-only run needs no design input
status: proposed
date: 2026-12-18
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-process-library.md]
style: spec
---

# Delta: v0 spec §4.1, §18; process library §3.10

The delta is written for the recommended option A of the proposal. Option B's lines are at the end.

## §4.1 The design input

**Added**, after the rule that Odin refuses a run of a graph that needs a design input:

> A graph that declares no design input MUST start without one. A `--design` given to it is checked against the token
> contract and copied as for any graph. A graph MUST NOT declare a design input unless one of its nodes reads it: a
> graph whose spec cannot name a leaf of a UI realm (its `serves` lists no UI realm, §9.4) includes no UI design part
> and declares none.

## Process library §3.10 (`serves`)

**Added**, a graph `software-go` (the name is the founder's, see the proposal): `serves: [helheim-go, nidavellir-go]`;
no `design_input`; nodes of `software` less the UI design part (`voluspa/ui-design`); every node that reads
`ui-design` reads the spec alone. A spec that names a realm the graph does not serve is refused, as for every graph.

## §18 The decision log

**Added**, a row: which runs need a design input stays as decided on 2026-12-05 (the graph declares it, refused at
start). A product with no UI leaf is served by a graph that declares none, and no run is refused after its spec
sessions have been paid for.

## Not changed

Odin's `loadDesign`, the token contract, the `software` graphs (`software`, `software-scenarios`,
`software-checks-once`), the acceptance check of B-478, and every realm.

## If the founder picks option B

- **Process library, graph schema:** `design_input` takes `true`, `false` or `if-ui` (needed when the spec names a leaf
  of a UI realm). `Resolved.DesignInput` becomes a value of three states, and an included part's `true` outranks
  `if-ui`.
- **§4.1:** the MUST "refuse before any agent session starts" holds for `true` only. For `if-ui`, Odin MUST refuse at
  the spec's acceptance, before the first node that reads the design input, with a message that names the leaves that
  need one; and at start when the project already holds a leaf of a UI realm.
- **Resume:** a run stopped there MUST continue with `ygg resume --design DIR`, which copies and records the input,
  so the spec and the design sessions already paid for are kept.
- **§18:** the row of 2026-12-05 is superseded in part, with the date and the founder's reason.

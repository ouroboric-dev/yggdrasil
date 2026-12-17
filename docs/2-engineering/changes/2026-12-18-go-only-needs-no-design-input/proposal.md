---
title: A Go-only run needs no design input
status: proposed
date: 2026-12-18
related: [delta.md, tasks.md, ../2026-12-17-go-only-accept/proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-process-library.md]
style: direction
---

# Change proposal: a Go-only run needs no design input

| | |
| --- | --- |
| **Author** | the building agent (Claude Code), at the founder's request of 2026-12-18 |
| **Part of** | the follow-up GA-T05 of [a Go-only product can run the software graph](../2026-12-17-go-only-accept/tasks.md); it has no backlog entry yet |
| **Process** | tier 2 for the recommended option (one graph, one spec paragraph); tier 3 for option B, which changes a rule the founder set |
| **Changes** | recommended: `voluspa` (a graph), `odin` (a test), `yggdrasil` (this spec), the umbrella's content smoke script. Option B instead: `gungnir`, `odin`, `voluspa`, `yggdrasil` |
| **Decision needed** | the founder picks the option (see "Left to the founder"). The tasks are written for the recommended one |

## Bottom line

A Go-only product can now start the `software` graph (B-478), but the operator still has to name a design input with
`--design`. The graph declares `design_input: true`, and Odin refuses a run without one before any session starts
(`loadDesign`, spec §4.1). For a product with no web leaf that folder is never read: the spec names no UI leaf, so
the UI design nodes skip. The operator needs a company identity folder for a product that has no screen.

This proposal removes that need for a product that has no web app, and keeps it for every product that has one.
**Recommended: a second graph, `software-go`, for a product with no UI leaf.** It serves only `helheim-go` and
`nidavellir-go`, includes no UI design part, and declares no design input. Odin and the spec's rule do not change: a
graph that declares a design input still needs one, refused at start.

## Why

- **Proved** (the content smoke on a Go-only fixture, 2026-12-18): the run ended done, and the design input it was
  given, odin's own test folder, was copied into `.factory/design/`. Every UI design node finished as "skipped: the
  spec names no leaf of a UI realm" and ran no session. The run needed the folder to start and nothing else.
- **The cost is a barrier, not a cost in money.** Someone who has an API brief and no company behind it (§4.1 says
  such an operator "gives the same shape by hand") must build a token set and a font folder to run a graph that will
  not use them.
- **The refusal itself is right for a product with a web app.** The founder decided on 2026-12-05 that the graph pack
  declares the need, so a run is refused at start and not after the design and spec sessions have been paid for
  (the decision log, §18; the rejected alternative was "the realm only, refused after the spec names the leaves").

## The options

| | What changes | What it costs | Reverses the 2026-12-05 decision? |
| --- | --- | --- | --- |
| **A. A graph for a product with no UI leaf** (recommended) | `voluspa` gains `graphs/software-go/graph.yaml`: `serves: [helheim-go, nidavellir-go]`, no `design_input`, no `voluspa/ui-design` include | a second graph to keep in step with `software` (the copies have a test that says which commit they came from); the operator chooses the graph by naming it | no: the graph declares what it needs, as today |
| **B. The need depends on the spec** | the graph says the design input is needed only when the spec names a UI leaf; Odin refuses at the spec, before the first UI session. Needs a schema change in `gungnir`, a new rule in `odin`, and a way to resume a run that stopped there with `--design` | a product with a web app, started without `--design`, spends the design and spec sessions before it is refused; the spec's "before any agent session" no longer holds for it | yes, in part: it is the rejected alternative |
| **C. A flag, `--no-design`** | the operator declares the product has no UI | the same late refusal as B, plus a flag that can contradict the graph | in part |

**Why A.** It uses what the engine already does: a graph that declares no design input needs none, and a run with none
already resumes (`loadDesign` returns early when the run holds no design hash). The `serves` list already stops a
spec from naming a web leaf for a graph that does not serve a UI realm, so a Go-only graph cannot be handed a product
with a screen by mistake. It costs a second graph, but no change to Odin's rule, the schema or the founder's decision.
B is the better design if the founder wants one graph for every product, and the proposal's delta lists what B needs.

## What a run of the new graph does

- It starts without `--design`. A `--design` given anyway is still checked against the token contract and copied, as
  for any graph (§4.1), so an operator who passes one for a product that has a UI later is not surprised.
- Its nodes are `software`'s, less the UI design part: `design`, `spec`, `conformance`, `plan`, `reuse-review`, the
  tasks, the move and the retro. The nodes that read `ui-design` read the spec only.
- Its `serves` is the two Go realms. A spec that names `midgard-react` is refused by the existing `serves` check, with
  its message, and the operator uses `software`.
- The acceptance check of B-478 applies unchanged: `helheim-go` and `nidavellir-go` each define `accept`.

## How it is checked

- **A test in `voluspa`** that fails first: the graph `software-go` exists, serves exactly the two Go realms,
  declares no `design_input`, and includes no part that does. The pin test `TestTheExistingGraphsDoNotChange` pins the
  new graph; the copy-header test names the commit it was copied from.
- **A test in `odin`** (`internal/run`, beside `go_only_accept_test.go`) that fails first: a Go-only project starts
  the new graph with no `--design`; the same project is still refused without one by `software` (it guards the
  founder's decision); a project whose spec names `midgard-react` is refused by `software-go`.
- **The proof**: `scripts/ygg-smoke-content.sh --kit smoke-content-go --graph voluspa/software-go`, with no `--design`,
  ends done and shows the `accept` of `helheim-go` passing at the move, as the run of 2026-12-18 did with `software`.
  The script gives `--design` to a graph only when it needs one.

## Found on the way

The content smoke's default design input, midgard-react's `testdata/design-input`, fails the token contract since
odin#198 added five icons (minus, fit, monitor, pause, file) to the list a design input must hold. The same cause
fails `TestTheContentSmokeDrawsAnIconOfItsDesignInput` on a clean `main`. It is not part of this change: it needs a
backlog entry of its own, and the fix is in midgard-react. It matters here because the proof of the web kit cannot
pass with the default folder until it is fixed.

## Left to the founder

1. **Which option.** A is recommended. B if one graph for every product matters more than a second graph and a late
   refusal. C is listed so it is rejected on the record.
2. **The graph's name.** The proposal calls it `software-go`: a Go-only command-line tool is not an API, so
   `software-go` would mislead, and `software-headless` says less about the realms. The founder may pick another.
3. **Whether the other `software` graphs** (`software-scenarios`, `software-checks-once`) get a Go-only twin. The
   proposal says no: they are experiments, and a twin is a task of its own when one is wanted.

## Left to the builder

How the copy is made and kept in step, the fixture's contents (Example Studio) and the exact refusal text.

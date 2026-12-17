---
title: Tasks for a Go-only run needs no design input
status: proposed
date: 2026-12-18
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a Go-only run needs no design input

The tasks are for option A of the proposal. If the founder picks B, the tasks change before work starts: the graph
schema (`gungnir`), `loadDesign` and `ygg resume --design` (`odin`) come first, and a stop-and-ask is owed.

How every task works: it starts from its repository's `origin/main`, in a worktree on a branch; it writes its test
first and sees it fail; it runs the repository's suite; it ends with one pull request, pushed with
`scripts/as-bot.sh` and opened with `scripts/pr-open.sh`. Fixtures use "Example Studio".

Sizes: S is under 100 changed lines, M is 100 to 400, L is more.

```text
DI-T01 (voluspa) ── DI-T02 (odin, the guard) ── DI-T03 (umbrella, the proof) ── DI-T04 (yggdrasil, fold)
```

## voluspa

- [ ] **DI-T01 The graph for a product with no UI leaf.** Layer `voluspa`. Size M. Depends on: nothing.
  - Accept: `graphs/software-go/graph.yaml` (the name is the founder's) has `serves: [helheim-go, nidavellir-go]`, no
    `design_input`, no `voluspa/ui-design` include, and every node reads the spec where `software`'s read `ui-design`.
    Its header names the commit of `software` it was copied from, as the other copies do. It uses the same steps and
    loops from `jormungandr`; the spec prompt does not change (so neither byte-identical copy moves).
  - Test, first: in `graphs_test.go`, the graph exists, serves exactly the two realms, declares no `design_input`
    and no included part declares one (fails: no graph); the copy-header test and `TestTheExistingGraphsDoNotChange`
    cover it. A resolve test: `process.Resolve` of `voluspa/software-go` gives `DesignInput == false`.

## odin

- [ ] **DI-T02 The guard and the proof in the engine.** Layer `odin`. Size S. Depends on: DI-T01 (the pin moved, or
  the library folder beside odin).
  - Accept: no change to `loadDesign`. A Go-only project starts `voluspa/software-go` with no `--design`;
    `software` still refuses the same project without one, with its message; a spec that names `midgard-react` is
    refused by `software-go`'s `serves`.
  - Test, first: in `internal/run`, beside `go_only_accept_test.go`, the three cases above, over fake realms (the
    third fails only if the graph is wrong, the first fails until the graph exists beside odin; skip without voluspa).

## The umbrella

- [ ] **DI-T03 The smoke runs the Go-only kit with no design input.** Layer `ouroboric` (scripts). Size S. Depends
  on: DI-T01, DI-T02.
  - Accept: `ygg-smoke-content.sh` passes `--design` only to a graph that declares a design input (it already reads
    the graph file to find a contract node; `design_input:` is read the same way, and from an included part), and does
    not require a design folder otherwise. `--kit smoke-content-go --graph voluspa/software-go` runs with none.
  - Test, first: in `scripts/tests/ygg-smoke-content.test.sh`, a graph with no design input runs without `--design`
    and without the default folder existing; a graph with one still gets it; a graph whose included part declares
    one gets it.
  - Evidence: the real run, on a real engine, ends done with the `accept` of `helheim-go` passing at the move.

## yggdrasil

- [ ] **DI-T04 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: DI-T03.
  - Accept: §4.1, process library §3.10 and §18 hold the delta's text; the pins of `voluspa` and `odin` are in this
    repo; the change folder moves to `archive/`; GA-T05 in `../2026-12-17-go-only-accept/tasks.md` is marked done
    with the link.
  - Test: the repository's pre-commit passes on the changed files.

## Later

- [ ] **DI-T05 A Go-only twin of the other `software` graphs.** Not in this change: `software-scenarios` and
  `software-checks-once` are experiments. A task of its own when an experiment needs one.
- [ ] **DI-T06 The default design input of the content smoke.** Not in this change, and no part of option A. midgard-react's
  `testdata/design-input` lacks the five icons that odin#198 added to the list (minus, fit, monitor, pause, file), so
  the web kit's smoke and `TestTheContentSmokeDrawsAnIconOfItsDesignInput` fail on a clean `main`. It needs a backlog
  entry and a midgard-react change.

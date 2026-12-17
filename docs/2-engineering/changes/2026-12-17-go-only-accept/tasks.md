---
title: Tasks for a Go-only product can run the software graph
status: proposed
date: 2026-12-17
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a Go-only product can run the software graph

How every task works: it starts from its repository's `origin/main`, in a worktree on a branch; it writes its test
first and sees it fail; it runs the repository's suite; it ends with one pull request, pushed with
`scripts/as-bot.sh` and opened with `scripts/pr-open.sh`. Fixtures use "Example Studio".

Sizes: S is under 100 changed lines, M is 100 to 400, L is more.

```text
GA-T01 (helheim-go) ──┐
GA-T02 (voluspa) ─────┼── GA-T03 (odin, the proof) ── GA-T04 (yggdrasil, fold)
```

## helheim-go

- [ ] **GA-T01 The accept check of a Go API leaf.** Layer `helheim-go`. Size M. Depends on: nothing.
  - Accept: `pack.yaml` defines `accept: [/opt/ygg/checks/accept-api.sh]`, outside `leaf.checks`, and
    `sandbox.acceptance` names a stack that holds the check and its tools; the Containerfile builds it as a target of
    its own. `accept-api.sh` does what the delta's §9.5 paragraph says, and writes the typed result. The version moves
    to 0.3.0.
  - Test, first: in the realm's Go tests, the pack defines `accept` and an acceptance stack (fails: it has none); the
    script, run on a copy of the template in a snapshot-shaped folder, passes; the same copy with one operation's
    route removed fails once and names the operation; a folder with no `openapi.yaml`, a contract with no operation
    and an API that never listens each fail closed.
  - Evidence: the realm's suite passes, and the script runs in the built acceptance image against the sandbox's
    Postgres and store.

## voluspa

- [ ] **GA-T02 The software graph serves the Go tool realm.** Layer `voluspa`. Size S. Depends on: nothing.
  - Accept: `graphs/software/graph.yaml` says `serves: [midgard-react, helheim-go, nidavellir-go]`; the spec prompt
    (`software/prompts/spec.md`) names the three realms with the versions the pins give; if the design and screen
    nodes cannot be skipped for a project with no web leaf, stop and ask the founder (proposal, left to the founder 1).
  - Test, first: `graphs_test.go` reads `serves` and expects the three (fails: two); a prompt test expects the three
    names.

## odin

- [ ] **GA-T03 The Go-only fixtures reach the plan, and the proof.** Layer `odin`. Size S. Depends on: GA-T01, GA-T02
  (the pins moved).
  - Accept: a Go-only API project and a Go-only tool project both pass `CheckAcceptance`, and a project whose leaves
    are `niflheim-local` alone is still refused; no change to `CheckAcceptance` unless the test shows it is needed.
  - Test, first: a test in `internal/run` over both fixtures with the realms at their pinned commits (fails until the
    pins carry GA-T01 and GA-T02).
  - Evidence: `scripts/ygg-smoke-content.sh --graph software` on a Go-only fixture ends at the `plan` node, and a Go-only
    API run's pointer move shows `accept-api.sh` in its ledger.

## yggdrasil

- [ ] **GA-T04 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: GA-T03.
  - Accept: the v0 spec §9.5 and §9.4 hold the delta's paragraphs and the process library spec §3.10 names the three
    realms; B-478 moves to Done with the evidence; the pins of the three leaves are in this repo; the proposal and delta
    are `accepted` once the founder merges.
  - Test: the repository's pre-commit passes on the changed files.

## Later

- [ ] **GA-T05 A graph that needs no design input when the project has no web leaf.** Not in this change. The
  `software` graphs say `design_input: true`, and Odin refuses a run without `--design` before any session starts
  (`loadDesign`), even for a project whose spec names no UI leaf and whose UI design nodes then skip. A Go-only run
  therefore still needs a design folder it does not use. The fix is a graph or an Odin rule (an input that is needed
  only when a UI leaf exists), so it needs its own proposal. Found while building GA-T02 (2026-12-17).
- [ ] **GA-T06 The pins, and the proof run.** After GA-T01 to GA-T03 are merged: move this umbrella's pins of
  `helheim-go`, `voluspa`, `jormungandr` and `odin`, run `scripts/ygg-smoke-content.sh --graph software` on a Go-only
  fixture project (it must reach the `plan` node and show `accept-api.sh` at a pointer move), and archive this change
  folder to `archive/` with B-478 moved to Done.

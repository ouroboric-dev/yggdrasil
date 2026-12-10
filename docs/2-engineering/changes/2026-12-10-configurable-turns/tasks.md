---
title: Tasks for a step's turn cap as a parameter
status: implemented
date: 2026-12-10
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a step's turn cap is a parameter

The founder chose the change on 2026-12-10.

How every task works:

- It starts from its repository's `origin/main`.
- It writes its named test first and sees it fail.
- It runs the repository's whole suite (`GOWORK=off go test ./...`) and pre-commit.
- It ends with one pull request opened with `ouroboric/scripts/pr-open.sh`.

A repository bumps its `go.mod` only after its dependency merged. Sizes: S is under 100 changed lines, M is 100 to
400. No task needs a paid run.

```text
CT-T01 (gungnir) ─┐
CT-T02 (jormungandr) ─┼─ CT-T03 (voluspa) ── CT-T04 (odin) ── CT-T05 (yggdrasil)
```

- [x] **CT-T01 A graph parameter reaches a reviewer of a loop.** Layer `gungnir`. Size M. Depends on: nothing.
  - Accept: the delta's §3.5. In `process`, a graph parameter's `sets` path may end, after a use of a loop, with a
    reviewer's id and a parameter of that reviewer's step. The reviewer's step is resolved with that value, and the
    process record lists it under the reviewer's path with the graph parameter's layer. A path to an id that is none
    of the loop's own reviewers is refused; a path to one the run's `reviewers` value removed is skipped for a value
    the operator did not give and refused for one from `--set` or `factory.yaml`, with the delta's messages. A path
    to a parameter the reviewer's step does not declare is refused as for a use.
  - Test: a graph whose loop's reviewer step declares `turns` resolves with the reviewer's `max_turns` at the graph
    parameter's default, and at a `--set` value; the record's `params` hold `tasks.implement.quality.turns`. A
    `reviewers` value without that reviewer resolves when the cap is the default and is refused, naming the loop
    and its reviewers, when the cap came from `--set`; a path to a reviewer id the loop never had is refused.
- [x] **CT-T02 Each step and the loop expose `turns`.** Layer `jormungandr`. Size S. Depends on: nothing.
  - Accept: the delta's §3.12, first item. The 12 steps' `step.yaml` and `loops/implement/loop.yaml` drop
    `max_turns` and declare `turns` (`kind: count`, `min: 1`, `max: 200`). The guard of the loop's resolved shape
    (jormungandr#22) holds the reviewers at 30.
  - Test: each step and the loop resolve with `max_turns` equal to its `turns` default; the three reviewers at 30.
- [x] **CT-T03 The graph exposes the caps; the legacy pack's reviewers go to 30.** Layer `voluspa`. Size S.
  Depends on: CT-T01 and CT-T02 merged.
  - Accept: the delta's §3.12, second and third items, in `graphs/software/graph.yaml` and `software/graph.yaml`.
  - Test: the repository's pre-commit and the prompt hash guard pass; CT-T04 proves the graph resolves.
- [x] **CT-T04 Odin runs with the caps.** Layer `odin`. Size S. Depends on: CT-T01, CT-T02 and CT-T03 merged.
  - Accept: `go.mod` pins the merged gungnir and jormungandr. The proofs of criteria 1, 2 and 9 pass with the
    sibling repos at their `main` (run beside them; they skip in CI, B-240).
  - Test: `ygg run --graph voluspa/software --set quality-turns=50` (resolved, not run: the resolver's request, as
    the process tests do) gives the reviewer `quality` of every task loop `max_turns: 50`, and the process record
    lists `tasks.implement.quality.turns` with layer `run`; `factory.yaml`'s `params:` does the same with layer
    `factory`.
- [x] **CT-T05 Fold the delta; the how-to; the pointers.** Layer `yggdrasil`. Size S. Depends on: CT-T04 merged.
  - Accept: the process library spec holds the delta; `docs/3-using/how-to/build-a-process-from-parts.md` shows
    `--set quality-turns=50` and the 13 parameters; the umbrella points at the merged commits; the three files
    of this folder say the delta is folded.
  - Test: the repository's pre-commit passes.

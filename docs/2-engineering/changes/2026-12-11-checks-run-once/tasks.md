---
title: Tasks for a commit's checks running once
status: draft
date: 2026-12-11
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a commit's checks run once

No task starts before the founder approves the proposal.

How every task works:

- It starts from its repository's `origin/main`.
- It writes its named test first and sees it fail.
- It runs the repository's whole suite (`GOWORK=off go test ./...`) and pre-commit.
- It ends with one pull request opened with `ouroboric/scripts/pr-open.sh`.

Sizes: S is under 100 changed lines, M is 100 to 400. No task needs a paid run but CO-T04.

```text
CO-T00 (fold)
CO-T01 ── CO-T02 ── CO-T03 ── CO-T04 (the next paid build)
```

CO-T00 and CO-T01 can start at once.

**The graph and the prompts.** No task changes `voluspa` or `jormungandr`. Land and move are Odin's own node kinds
(`merge`, `pointer`), inline in both `software` graphs: `voluspa/software/graph.yaml`, the legacy pack, and
`voluspa/graphs/software/graph.yaml`, the library graph. No prompt names them, and no Jormungandr step or loop
manifest holds them. The legacy pack's byte mirror in Jormungandr (`jormungandr/steps/<step>/prompt.md`, pinned by
both repos' hash tables) holds prompts only, so it is not touched either. If the founder answers Q1 with a graph field,
these tasks change: a `gungnir` schema task comes first. Then both Voluspa graphs change in one pull request set, with
`voluspa/pack_test.go`, and the process-library session hears of it before any of them opens.

## Yggdrasil

- [ ] **CO-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval.
  - Accept: the v0 spec holds the delta (§4.5, §13 and the decision log), with the answers to Q1 to Q4.
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **CO-T04 Measure it.** Layer `yggdrasil`. Size S. Depends on: CO-T03 merged, and the next paid build, which needs
  its own approval and cap.
  - Accept: the run's retro gives land's and the move's minutes a task, how many lands skipped their checks and why
    the others did not, and any task sent back by land or the move. The numbers go to this change and to B-380.

## Odin

- [ ] **CO-T01 Odin keeps a record of each passed check.** Layer `odin`. Size M. Depends on: nothing.
  - Accept:
    - `LeafRecord` gains `Checked`, the passed records of the leaf's last checked commit, and `Landed`, the commit
      the leaf's last land checked and landed. Both are `omitempty`, so a run saved before loads and resumes.
    - The loop's `Check` step writes a record when a check passes. The record holds the check, the commit, the leaf's
      `main`, the realm pin, the design hash, the consumed contract's commit (or none) and the end time. A record of
      another commit is dropped when the first record of a new commit is written.
    - A check that fails, or whose service did not answer, drops that check's record.
    - Nothing reads the records yet.
  - Test, first: after a loop passes, each check of its last attempt has a record on that attempt's commit. A check
    that failed has none. A check run again in the same attempt keeps only its last result. A state saved before
    the change loads and has no record.
  - Coordination: `odin/internal/run/state.go` and `odin/internal/engine/loop.go` are shared with the process-library
    session. Tell it before the pull request opens.
- [ ] **CO-T02 Land skips the checks on the commit the loop checked.** Layer `odin`. Size M. Depends on: CO-T01
  merged.
  - Accept:
    - `merge.Spec` gains a question, asked after the merge and before the checks: may the checks be skipped on this
      head?
    - `runMerge` says yes only under the proposal's five conditions, against the values it would give a check now.
    - When yes, no check runs. The pin on the checked commit and the `update-ref` on the old `main` stay as they
      are.
    - Land sets `Landed` to the merged commit, whether its checks ran or not.
    - The `node_finished` line's note names the commit, the loop node and the attempt (Q3).
  - Test, first:
    - **a task whose land is a fast-forward runs no leaf check**: no `check_result` line of the land node, and
      `main` at the loop's commit;
    - **a task whose `main` moved runs them all**;
    - each condition broken alone runs every check: a check that failed and was approved at the escalation, a
      commit added to the branch during a gate, a different `main`, realm pin, design hash or consumed contract, a
      record past the bound, no record;
    - a head or a `main` that moves after the skip still refuses (`WhyMoved`);
    - the existing merge gate tests unchanged.
- [ ] **CO-T03 The move runs only what is new.** Layer `odin`. Size S. Depends on: CO-T02 merged.
  - Accept:
    - `pointer.Spec`'s leaf checks run only when the commit the move goes to is not the leaf's `Landed`.
    - The acceptance check, the routing indexes, the judged-commit check, `Leaf.Guard` and the shrink guard run as
      today.
  - Test, first:
    - a move to the landed commit runs `accept` and no leaf check;
    - a move to any other commit, such as a `main` a person moved after land, runs both;
    - a move resumed after a stop behaves the same;
    - the existing pointer tests unchanged.

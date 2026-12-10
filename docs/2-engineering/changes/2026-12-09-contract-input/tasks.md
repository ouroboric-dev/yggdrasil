---
title: Tasks for the web leaf's API contract input
status: accepted
date: 2026-12-09
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the web leaf's API contract input

The founder chose the change on 2026-12-09. Each task starts from its repository's `origin/main`, writes its named
test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A
repository bumps its `go.mod` only after its dependency merged: CI-T02 to CI-T05 pin `gungnir` to the branch commit
of CI-T01 and wait as drafts, and each moves its pin to `gungnir`'s main before it leaves draft (CI-T06). Sizes: S
is under 100 changed lines, M is 100 to 400. Only CI-T09 needs a paid run.

```text
built:  CI-T01 (gungnir), CI-T02 (odin), CI-T03 (voluspa), CI-T04 (helheim-go), CI-T05 (midgard-react)
merge:  CI-T01 ── CI-T06 (pins) ── CI-T02 ── CI-T03 ── CI-T04 ── CI-T05 ── CI-T07 (fold) ── CI-T08 (free) ── CI-T09 (paid)
```

Merge order: CI-T01, CI-T02, CI-T03, CI-T04, CI-T05. A graph that declares `api_contract` needs an Odin that fills
it, and Odin refuses a realm prompt that names an input the graph's loop does not declare, so CI-T05 comes after
CI-T03.

- [x] **CI-T01 The source and the pack keys.** Layer `gungnir`. Size S. Depends on: the founder's choice.
  - Accept: `api_contract` is a built-in source that only a loop and its reviewers may declare, with its sentence;
    `leaf.contract` and `leaf.contract_copy` (`path`, `check`) load, each path a regular file of the template inside
    the leaf, the check a rung of `leaf.checks`; anything else is refused with the key's name.
  - Test: `TestOnlyALoopAndItsReviewersReadTheAPIContract`, `TestARealmNamesTheContractItOwnsAndTheCopyItKeeps`.
  - Done: [gungnir#61](https://github.com/ouroboric-dev/gungnir/pull/61).
- [ ] **CI-T02 Odin fills the input and writes the file for the rung.** Layer `odin`. Size M. Depends on: CI-T01.
  - Accept: §4.2 and §9.5 of the delta: the file of the one consumed leaf that owns a contract, at the commit the
    project records, in `.ygg-inputs/api_contract/openapi.yaml` for a session that declares the input and for the
    command of `leaf.contract_copy.check`; emptied before and removed after; never committed; no file, and the
    reason in the section, when there is none.
  - Test: `TestTheWebLoopGetsTheRecordedAPIContractAndItsCheckComparesWithIt`,
    `TestAWebLeafWithNoAPIContractGetsNoneAndItsCheckNoFile` (scripted sessions, a fake sandbox).
  - Done: [odin#136](https://github.com/ouroboric-dev/odin/pull/136) (draft until CI-T06).
- [ ] **CI-T03 The graph declares the input.** Layer `voluspa`. Size S. Depends on: CI-T01; merges after CI-T02.
  - Accept: the task loop's implementer declares `api_contract`; the reviewers do not.
  - Test: `TestTheGraphDeclaresEveryNodesTypes`.
  - Done: [voluspa#24](https://github.com/ouroboric-dev/voluspa/pull/24) (draft until CI-T06).
- [ ] **CI-T04 The API realm names its contract.** Layer `helheim-go`. Size S. Depends on: CI-T01.
  - Accept: `pack.yaml` says `leaf.contract: openapi.yaml`.
  - Test: `TestThePackNamesTheContractTheLeafOwns`.
  - Done: [helheim-go#23](https://github.com/ouroboric-dev/helheim-go/pull/23) (draft until CI-T06).
- [ ] **CI-T05 The web realm's copy, rung and prompt.** Layer `midgard-react`. Size S. Depends on: CI-T01; merges
  after CI-T03.
  - Accept: `pack.yaml` says `leaf.contract_copy: {path: contracts/api.openapi.yaml, check: contract}`;
    `web-contract.sh` runs the acceptance run's comparison when the file is there, after the lint and before the
    types, and fails with its words and the last 3000 bytes of oasdiff's report (Q7); with no file it says so and
    compares nothing; the implementer prompt says to copy the file whole and never retype it.
  - Test: `TestContractComparesTheCopyWithTheAPIContractOdinGives`,
    `TestContractCapsTheReportOfALargeBreakInItsFinding`, the case `web-contract/api-breaks` of
    `TestEveryCheckWritesATypedResult`, `TestPromptSaysToCopyTheAPIContractFromItsInput`, and the pack's test.
  - Done: [midgard-react#54](https://github.com/ouroboric-dev/midgard-react/pull/54) (draft until CI-T06).
- [x] **CI-T06 The pins move to gungnir's main.** Layers `odin`, `voluspa`, `helheim-go`, `midgard-react`. Size S.
  Depends on: CI-T01 merged.
  - Accept: each of the four pull requests pins the merged `gungnir` commit, its tests pass on it, and it leaves
    draft.
  - Test: each repository's `go test ./...` on the merged pin.
  - Done: the four pull requests pin gungnir 79d2817, which holds gungnir#61.
- [ ] **CI-T07 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: CI-T02 to CI-T05 merged.
  - Accept: the v0 spec holds the delta (§4.2, §9.4, §9.5) and a row of the decisions table for Q1 to Q7; the
    pointers of the four components move.
  - Test: the repository's pre-commit passes on the changed files.
- [ ] **CI-T08 Free proof on a real engine.** Layer `yggdrasil` (operator). Size S. Depends on: CI-T07.
  - Accept: the web stack image built from `midgard-react` runs `web-contract.sh` on a leaf whose copy lost a
    `minLength` the given contract has, and fails with the acceptance run's words; on the same leaf with no file it
    passes.
  - Test: a run through `ouroboric/scripts/ygg-engine.sh run`, with no credentials and no money.
- [ ] **CI-T09 Paid rebuild.** Layer `yggdrasil` (operator). Depends on: CI-T08, and the founder's yes and cap.
  - Accept: a rebuild on a replay of the plan of run `20261209-014714-8f75c8`; no acceptance refusal for a copy that
    lost a rule; a contract failure, when one comes, at rung 3 of the task's attempt.

## Follow-ups

The founder accepted Q1 to Q7 in the review of yggdrasil#210. Two answers ask for later work, outside this change's
tasks; each goes to the backlog.

- [x] **Q4: refuse two contract owners at `ready`** (backlog B-317). "No input, with a reason" brings back the original
  problem: the loop works blind, and only the acceptance run catches the copy, after the money is spent. It cannot
  happen with `software` today. Later, the readiness check (`ready`) refuses a leaves file in which a leaf that keeps
  a copy (`leaf.contract_copy`) consumes two leaves that own a contract (`leaf.contract`), before any task runs. The
  process library already checks `serves` at that point.
- [x] **Q5: give the reviewers the contract, compared by runs** (backlog B-318). Next to problem 5 of the rebuild
  (reviewers pull against each other): T016's fight between the simplicity and quality reviewers was about this rule,
  the client-side check of an 8-character password, and the contract is the natural referee for it. Once the process
  library lands, compare by runs a loop whose reviewers get `api_contract` with one whose reviewers do not.

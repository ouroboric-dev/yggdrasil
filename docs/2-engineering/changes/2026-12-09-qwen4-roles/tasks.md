---
title: Tasks for the Qwen roles on Qwen4-35B-A3B
status: proposed
date: 2026-12-09
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the Qwen roles on Qwen4-35B-A3B

The tasks start after the founder's answers to Q1 to Q4. A code or script task starts from its repository's
`origin/main`, writes its named test first and sees it fail, and ends with one pull request opened with
`ouroboric/scripts/pr-open.sh`. Sizes: S is under 100 changed lines. QR-T01, QR-T02 and QR-T04 are paid; the
founder starts them with their own key.

```text
QR-T00 ─┬─ QR-T01 ─┬─ QR-T03 ── QR-T04 ── QR-T05
        └─ QR-T02 ─┘
```

- [ ] **QR-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's answers.
  - Accept: the v0 spec's §18 holds the new row with the founder's answers; the proposal, the delta and these
    tasks say `accepted`.
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **QR-T01 The hosted reviewer bench.** Layer `ouroboric`. Size S, paid (about $0.30).
  - Accept: `scripts/ygg-reviewer-bench.sh` with 5 sessions on each of P0 to P4, for `qwen/qwen3.8-27b` at
    `medium` and `qwen/qwen4-35b-a3b` at `low`, and one session of `qwen/qwen4-35b-a3b` at `medium` to see what
    OpenRouter does with it. Passes when Qwen4 at `low` gives 25 valid reports, makes no claim on P0, and finds at
    least as many planted faults as Qwen 3.8. The tables go into the proposal.
  - Test: the bench's own summary, kept in the run's output folder.
- [ ] **QR-T02 The image check.** Layer `gleipnir`. Size S, paid (under $0.30: three runs of a test capped at $0.10).
  - Accept: `TestAnAttachedImageReachesTheModel` runs 3 times (`-count=3`), and each run asks both `qwen/qwen4-35b-a3b` and
    `qwen/qwen3.8-27b`. Passes when Qwen4 names the planted difference in every run. A misread letter is recorded,
    not failed: a screen reviewer compares two pictures and does not read words letter by letter.
  - Test: the existing paid test, unchanged.
- [ ] **QR-T03 The proof run's default reviewer.** Layer `ouroboric`. Size S. Depends on: QR-T01 and QR-T02 passed.
  - Accept: `ygg-proof-run.sh` defaults to `--reviewer opencode:openrouter/qwen/qwen4-35b-a3b` and
    `--reviewer-reasoning low`; the proof-run guide (`yggdrasil docs/3-using/operations/proof-runs.md`) names the
    new defaults and says that a run compared with an older run passes that run's reviewer and effort.
  - Test: `scripts/tests/ygg-proof-run.test.sh`, a check that a run with no `--reviewer` writes the Qwen4 reviewer
    at `low` into `factory.yaml`.
- [ ] **QR-T04 One proof run with the new reviewer.** Layer `ouroboric`, paid. Depends on: QR-T03.
  - Accept: a proof run whose only change from a recent run is the reviewer; its report compares the reviewers'
    findings, the run's outcome and the reviewers' cost with that run. The founder reads it and decides QR-T05.
  - Test: `ygg-proof-run.sh --baseline RUN_ID`.
- [ ] **QR-T05 The planner, designer and retrospective.** Layer: the operator's run configurations. Depends on:
  QR-T04 and the founder's yes.
  - Accept: the run configurations set `planner` and `designer` to `openrouter/qwen/qwen4-35b-a3b` at `low`, and
    `retrospective` at `high`; the v0 spec's row says it is done.
  - Test: the next run's plan (`--dry-run`) shows the four roles on Qwen4.

---
title: Tasks for a first look on the last attempt
status: accepted
date: 2026-12-09
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a first look on the last attempt

The founder chose the rule on 2026-12-09. Each task starts from its repository's `origin/main`, writes its named
test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A repository
bumps its `go.mod` only after its dependency merged. Sizes: S is under 100 changed lines, M is 100 to 400. No task
needs a paid run.

```text
FL-T00 (fold) ─┐
FL-T01 ────────┴─ FL-T02 ── FL-T03 (counted in the next paid build)
```

FL-T00 and FL-T01 can start at once.

- [ ] **FL-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's choice (given).
  - Accept: the v0 spec holds the delta (§4.2, §7.3 and the decision log); B-310 names this change and its tasks.
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [x] **FL-T01 The loop gives the extra attempt.** Layer `jormungandr`. Size S. Depends on: nothing.
  - Accept: the rule and its bounds (proposal); the state keeps `FirstLook` and `Extra`, and `Extend` and `Reopen`
    keep both; a state saved before `FirstLook` existed reads it from `Looked`; the detail of an
    `attempts-exhausted` escalation after the extra attempt says so.
  - Test: the loop's tests with scripted steps: two attempts fail a check and the third gets one major, then a
    fourth attempt passes; the extra attempt is given once; none when the reviewers looked at an earlier attempt;
    none when the last attempt fails a check; none after an extension or a reopening of a loop whose reviewers
    looked; once after an extension of a loop that no reviewer saw; a resume in the middle of the first look's
    round; an old state.
  - Done: [jormungandr#19](https://github.com/ouroboric-dev/jormungandr/pull/19).
- [ ] **FL-T02 Odin shows the extra attempt.** Layer `odin`. Size S. Depends on: FL-T01 merged.
  - Accept: `go.mod` names the merged `jormungandr`; the ledger line that starts the extra attempt says that it is
    one more than the bound, because the reviewers first looked at the attempt before; the gate file of a loop that
    gave up after it carries the escalation's detail; a run saved before this change resumes as before.
  - Test: an engine test with a scripted loop whose first two attempts fail a check and whose third gets a major:
    the run goes on to a fourth attempt with the ledger's note, and passes.
- [ ] **FL-T03 Count it.** Layer `yggdrasil`. Size S. Depends on: FL-T02 merged, and the next paid build, which
  needs its own yes and cap.
  - Accept: the run's retro counts the loops that took the extra attempt, and how each ended; the numbers go to
    B-310.

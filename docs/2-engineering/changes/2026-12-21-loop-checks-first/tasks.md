---
title: "Jormungandr loop runs checks before the first session tasks"
status: draft
date: 2026-12-21
related: ["proposal.md"]
---

## loop-checks-first-T001: Move the Gungnir pin to Gungnir main

- **Acceptance criteria:**
  - [ ] go.mod requires github.com/ouroboric-dev/gungnir at a pseudo-version of Gungnir main that has the ChecksFirst field of the loop node.
  - [ ] go.sum matches go.mod.
  - [ ] go build ./..., go vet ./... and go test ./... pass in the leaf.
  - [ ] Only go.mod, go.sum and the test file change.
- **Named test:** gungnir_pin_test.go: TestGungnirPinHasChecksFirst
- **Layer:** engine/jormungandr
- **Size:** S
- **Depends on:** nothing

### What the plan says

In engine/jormungandr, move the require of github.com/ouroboric-dev/gungnir in go.mod (now v0.0.0-20261217020245-0920516bbabe) to the pseudo-version of Gungnir's main head. Run go get github.com/ouroboric-dev/gungnir@main and go mod tidy so go.sum is right. Add no other dependency. Create the test file gungnir_pin_test.go (new). TestGungnirPinHasChecksFirst builds a gungnir.Node (the type that process.Expand returns for a loop node; find the exact type in the new Gungnir version) with ChecksFirst set to true and reads the field back. It fails to compile before the pin moves. If other Gungnir changes break the build or tests of the leaf, fix only what the new Gungnir API forces, with the least change, and say so in the commit message. Do not change loop behaviour in this task. This is its own commit.

## loop-checks-first-T002: Run the checks before the first session when ChecksFirst is set

- **Acceptance criteria:**
  - [ ] With ChecksFirst true and every check passing, Run returns Outcome Kind Passed with Attempts 1, calls Implement and Review never, and State.Passed is true.
  - [ ] With ChecksFirst true and a check failing, Run calls Implement for attempt 1, and its Input.Open holds the findings of that check. Checks after the failed one did not run in the early run.
  - [ ] A loop with ChecksFirst false calls Check, Implement and Review in the same order as before this change.
  - [ ] A State saved by the early run (Phase 'checks') resumed by Run does not lose a finding of a rung already saved. A State saved with Phase 'implement' or 'ladder' reads back and runs as before.
- **Named test:** checks_first_test.go: TestChecksFirstPassedStartsNoSession
- **Layer:** engine/jormungandr
- **Size:** M
- **Depends on:** loop-checks-first-T001

### What the plan says

Files: loop.go (change) and checks_first_test.go (new). Write the tests first; use the fake Steps of loop_test.go for the calls. Tests: TestChecksFirstPassedStartsNoSession, TestChecksFirstFailureReachesFirstSession, TestChecksFirstOffKeepsOrder, TestChecksFirstResume (save the State after the first rung of an early run, with the second failing, then run again from the saved copy). Search the existing tests for one that pins 'a loop always starts with a session' and change it only if it must.

Changes in loop.go:

1. Config gets a field ChecksFirst bool, with a comment: run the checks before the first implementer session (scoped checks design 5.3).
2. Add const PhaseChecks Phase = "checks": the early run of the checks, before any session.
3. NewState(cfg): when cfg.ChecksFirst is true and len(cfg.Checks) > 0, Phase is PhaseChecks, else PhaseImplement as now. Attempt is 1 and Limit is cfg.Attempts as now. Reopen and Extend do not change: they never set PhaseChecks.
4. Run: before the PhaseImplement block, if st.Phase == PhaseChecks, call ladder with a new parameter early=true (add the bool parameter to ladder; the existing call passes false). In early mode ladder runs the checks in order with the same recording and saving per rung, the same unavailable handling and the same stop at the first failed check. Then it skips settleDisputes and round. If every check passed and the book has no blocking finding, it sets st.Passed, saves, and returns Outcome{Kind: Passed, Attempts: st.Attempt}, done true. Otherwise it returns not done. In Run, when the early ladder is not done, set st.Phase = PhaseImplement, leave st.Attempt as it is (1), and go on to the session: Input.Open carries the failed check's findings from st.Book.Open(). The next boundary saves as today.
5. When the early run ends as check-unavailable, the State stays in PhaseChecks, so a person who sends it back runs the checks again and no session starts.

Do not change Steps, State json tags or any other leaf. A State from before this change has Phase 'implement' or 'ladder' and must run as before. Odin does not pass ChecksFirst yet and is not edited.

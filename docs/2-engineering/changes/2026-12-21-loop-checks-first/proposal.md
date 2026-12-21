---
title: "Jormungandr loop runs checks before the first session proposal"
status: draft
date: 2026-12-21
related: []
---

## Why

The scoped checks design (§5.3) says no agent should run while the suite is green. Jormungandr's loop always starts with an implementer session, so a loop whose checks already pass still pays for one. Gungnir now has the loop field checks_first (B-496), but Jormungandr's pin on Gungnir is older than that field. This change makes the loop honour the flag.

## What changes

- Task one, on its own: the pin on Gungnir in the jormungandr module moves to Gungnir's main.
- A loop whose expanded node has checks_first true runs its checks before its first implementer session.
- If every check passes in that early run, the loop ends as passed and starts no session.
- If a check fails in that early run, the loop starts its first session and gives it the failure, as it does for a failure found after a session.
- A loop without checks_first, or with it false, runs as it does today.

## What does not change

- A loop without the flag starts with a session, judges it with the checks and reviewers in the same order, and uses the same attempt counts.
- Attempts, the extra attempt after the reviewers' first look, escalation, dispute handling, budget caps and quota pauses behave as before.
- The saved loop state in run.json still reads back for runs that began before this change.
- The interfaces that the loop calls stay in Gungnir; this leaf adds none.
- No other leaf, library, realm or the umbrella changes. Engine/gungnir, engine/odin and engine/gleipnir keep their files.
- No approval point, sandbox setting, policy, ruleset or security test is weakened, and no module dependency is added beyond the new version of the existing Gungnir one.

## Leaves

The leaves the change expects to touch:

- engine/jormungandr

## Success criteria

- A test of a loop with checks_first true and passing checks fails first because a session starts, and passes after the change with no session started.
- A test of a loop with checks_first true and a failing check shows the first session starts and receives that failure.
- A test of a loop without the flag shows the same calls in the same order as before.
- The go.mod pin on Gungnir names a version of Gungnir's main that has checks_first, and it is its own commit before the loop change.
- The full test run and the vet run of the leaf pass.
- Only files of engine/jormungandr are changed.

## Risks

- Odin builds the loop's settings from the expanded node in its own leaf. If Jormungandr only gains a setting that Odin does not pass, a real run behaves as before until Odin changes. This request forbids editing Odin.
- The pin move may pull in other Gungnir changes since December 17 that break the leaf's build or tests.
- A test may pin the rule that a loop always starts with a session.
- The early check run is a new path in the saved state. A run that stops and resumes in the middle of it must not repeat the checks or lose a finding.
- Reviewers may or may not look at a loop that passes with no session; see q1.

## Decisions

- **Decided 2026-12-21:** Change only the leaf engine/jormungandr, and move the Gungnir pin in a task of its own before the loop change.
  The request says so, and the new field is in Gungnir main, not in the current pin.
- **Decided 2026-12-21:** A loop without checks_first, or with it false, keeps its present behaviour.
  The request asks that such a loop be unchanged.

## Open questions

- **q1:** When the early checks pass, does the loop end at once as passed, or do the reviewers still look at the work first? The request says end the loop when the checks pass, which reads as no reviewers.
  (Who can answer: The owner of the scoped checks design)
- **q2:** Odin sets the loop's settings from the expanded node in engine/odin. Is it enough that Jormungandr accepts the flag, with Odin passing it in a later change, or must the request wait until the flag reaches the loop from Odin?
  (Who can answer: The backlog owner)
- **q3:** Does the early check run count as an attempt, or does attempt 1 stay the first session?
  (Who can answer: The owner of the scoped checks design)

## Notes

- The leaf engine/jormungandr has no guardrails.yaml in the copy, so no guarded path was found for it. Guardrails files exist for gleipnir, gungnir and odin.
- The pin in the copy is gungnir v0.0.0-20261217020245-0920516bbabe. Gungnir's own files in the copy hold ChecksFirst in its loop part and graph node.
- Odin's loop code builds the loop Config from Attempts and Checks only; it does not pass checks_first. This is outside the leaf and is not part of the change.

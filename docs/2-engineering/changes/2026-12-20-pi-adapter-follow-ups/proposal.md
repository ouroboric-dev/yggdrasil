---
title: "Pi adapter follow-ups: Node floor, shared acceptance table, idle timeout proposal"
status: draft
date: 2026-12-20
related: []
---

## Why

Three small gaps remain from adding the pi adapter to Gleipnir. First, nothing tests the Node version of the pinned work image, so a later pin to an older Node would pass every test and break pi (pi 1.10.0 needs Node 22.19 or later). Second, the pi bridge and the submit tracker each decide in their own code what a submit acceptance is, and the spec says they match byte for byte, but no test runs both on the same inputs. Third, pi gives up on a silent model request after 5 minutes whatever the role's inactivity says, so a slow local model fails as a transient error and is retried. The request asks for all three in one change, inside the gleipnir leaf.

## What changes

- An integration test runs the Node version check in the built tools stage of the work image and fails when the version is below 22.19. Its message names the pinned image.
- One table of inputs, each with the wanted answer, lives under the sandbox test data. A Go test checks the submit tracker against every row. The existing pi stub driver checks the bridge against the same rows. A change to one rule fails until the other follows.
- The table covers at least: a bare acceptance, an acceptance with a note, a newline inside the note, an opening parenthesis with no closing one, another contract's acceptance, and an unknown contract.
- The settings the pi adapter writes for a session now carry pi's own idle timeout, set from the role's inactivity and at least as long as it. A role with inactivity of 30m gives a pi wait of at least 30 minutes, so a slow first token is no longer cut at 5 minutes.
- A golden test pins the generated settings for a role with inactivity of 30m.

## What does not change

- The tracker and the bridge keep their acceptance rule as it is today. The table pins it. Making the two agree on odd whitespace is a fix the request does not ask for, unless a table row shows a real difference (see q1).
- The settings keep compaction off and retries on, three at most. Sessions with no inactivity set keep today's default of 5 minutes for the adapter's own guard.
- The pinned Node image, the pi version and the work image build do not change.
- No other leaf changes: engine/gungnir, engine/jormungandr and engine/odin stay as they are. No library, realm or umbrella file changes, and no module dependency is added.
- The existing parity test data for submit validation keeps its files and meaning.
- Guardrails, approval points, sandbox settings, policies, rulesets and security tests are not weakened.

## Leaves

The leaves the change expects to touch:

- engine/gleipnir

## Success criteria

- The new Node test fails, with the pinned image's name in the message, when its floor is set above the image's version, and passes at 22.19.
- A row that only the tracker or only the bridge answers right makes the shared-table tests fail on the other side.
- The tracker and the bridge give the wanted answer for every row of the table.
- The generated settings for a role with inactivity of 30m contain an idle timeout of at least 30 minutes, in milliseconds, and the golden test passes.
- Each new test was seen to fail for the reason its item gives before the code that satisfies it was written.
- The settings for a role with no inactivity keep compaction off and retries at three.
- The existing tests of the gleipnir leaf still pass.
- No file outside engine/gleipnir is edited.

## Risks

- The sandbox directory is guarded by the leaf's guardrails (sandbox/**). Items B-501 and B-502 edit tests, test data and the stub driver there, so the run will stop for a person. The proposal does not plan around that stop.
- The existing settings test pins the exact settings text. It must be updated with the new field, and any other test that compares the text will change too.
- The shared table may show a real difference between the two rules, such as the whitespace the request names. Fixing it would go beyond the request.
- The Node test needs a built image, so it runs only in the integration build and may be skipped where that build is not run.
- A very large idle timeout could hold a dead server for a long time. The adapter's own inactivity guard and the task's time limit still bound the session.
- The request says opencode may have the same default. That was not checked and is not part of this change.

## Decisions

- **Decided 2026-12-20:** Touch only the gleipnir leaf, in all three items.
  The request sets that rule.
- **Decided 2026-12-20:** The user document line in docs/3-using/operations/README.md that says inactivity does not lengthen pi's own wait is not edited here. It follows this change, outside the leaf.
  The request puts that file outside the leaf and says to leave it.
- **Decided 2026-12-20:** The Node floor lives in the new test, not in a spec.
  B-501 says the floor moves to an adapter's spec only when another adapter needs a Node version.

## Open questions

- **q1:** If a table row shows the two rules really differ (for example on U+FEFF or U+0085), should this change fix the difference, or record it and leave the rules alone?
  (Who can answer: The owner of the request.)
- **q2:** How should the pi idle timeout be set when the role has no inactivity (default 5 minutes) or inactivity 0 (guard off)? Keep pi's own default, or set a value anyway?
  (Who can answer: The owner of the request.)
- **q3:** Should the idle timeout equal the role's inactivity, or exceed it by a margin? The request says only at least as long.
  (Who can answer: The owner of the request.)

## Notes

- The user document line in docs/3-using/operations/README.md (the inactivity bullet of the pi section) is outside the gleipnir leaf. It currently says pi gives up on a silent request after 5 minutes whatever inactivity says. A later change must drop that sentence.
- engine/gleipnir/guardrails.yaml guards sandbox/**, checks/** and scan/**. The pi directory is not guarded.
- I did not find httpIdleTimeoutMs in the project copy; the request cites research §5, which I did not read. The claim about pi's default is the request's own.
- The project already has a sandbox/testdata/submit/parity folder, but it holds validation cases for submit documents, not acceptance texts. The new table is a separate file.

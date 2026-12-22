---
title: "Check records carry their form tasks"
status: draft
date: 2026-12-20
related: ["proposal.md"]
---

## check-record-form-T001: A check record has a form, and full records stay with their commit

- **Acceptance criteria:**
  - [ ] A CheckRecord with no form reads as full (Full() is true); a record written by an old run.json loads and reads as full.
  - [ ] KeepPassed of a record of commit B leaves a full record of commit A in Checked, beside B's record, and drops a scoped record of A.
  - [ ] KeepPassed of a second record of the same check on the same commit replaces the first.
  - [ ] DropPassedOn(check, commit) drops the check's scoped records and its records of that commit, and keeps a full record of another commit.
- **Named test:** internal/run/checked_test.go: TestCheckedFullRecordSurvivesNextCommit
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** nothing

### What the plan says

Change internal/run/state.go. Add constants FormFull = "full" and FormScoped = "scoped". Add to CheckRecord the field a `Form` string field tagged `json:"form,omitempty"` (the form the check ran in; empty means full) and a method `(c CheckRecord) Full() bool` that is true when Form is empty or FormFull. Change `(*LeafRecord).KeepPassed(c)`: it drops every record of the same check and the same commit as c, and every record of another commit that is not Full(). Full records of other commits stay. Add `(*LeafRecord).DropPassedOn(check, commit string)`: it drops the records of check that are not Full() or whose Commit is commit, and sets Checked to nil when none are left. Keep `DropPassed(check)` as it is. Update the doc comments of Checked, CheckRecord and KeepPassed to say so. No other file changes. Write the test first in internal/run/checked_test.go (the file exists: add to it; the test calls t.Parallel() first). Old run.json without `form` must load: add a case that unmarshals a record with no form and checks Full().

## check-record-form-T002: The loop writes each record's form and names it in the check_result note

- **Acceptance criteria:**
  - [ ] Every record the loop keeps for a passed check has Form full.
  - [ ] The check_result event of a check names the form: the note ends with 'form: full', joined to any other note with '; '.
  - [ ] A check that fails or whose service did not answer drops its record with DropPassedOn on the head commit, and a full record of an earlier commit stays.
  - [ ] The check of the next commit does not drop the full record of the earlier commit.
- **Named test:** internal/engine/checked_test.go: TestCheckedFullRecordHeldAfterNextCommit
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** check-record-form-T001

### What the plan says

Change internal/engine/loop.go. In `(*loopSteps).judge`, add the form to the event note: with a form `form` (the constant run.FormFull, since every check runs full until a later item sets the scope), set ev.Note to `form: full` when the note is empty, otherwise to the note + "; form: full". Do this after the typed-result and service notes are set. In `passedRecord`, set `c.Form = run.FormFull`. In `recordCheck`, when the check did not pass, read the head with `lf.Head(ctx)` (the leaf from r.Leaf(n.Repo)) and call `rec.DropPassedOn(name, head)`; when the head cannot be read, call `rec.DropPassed(name)` as before. Do not change the scenarios rung, which has no record. Update the tests in internal/engine that pin an exact check_result note or only the latest commit's records (for example in checked_test.go and loop_test.go) to the new note and to the new retention, without weakening what they guard. Write the new test first in internal/engine/checked_test.go: check commit A (full record kept), make commit B and check it, assert rec.Checked still holds A's full record beside B's. The test calls t.Parallel() first.

## check-record-form-T003: A land with recheck: changed keeps only full records

- **Acceptance criteria:**
  - [ ] With recheck: changed, a land whose only record of a check is scoped runs the checks.
  - [ ] With recheck: changed, a land whose records are full, of the head commit, with the same main, realm, design, contract, bound variables and under 24 hours old, runs no check, as before.
  - [ ] A full record of an older commit is never kept: the land runs the checks.
  - [ ] A record with no form is kept as full.
- **Named test:** internal/engine/landkept_test.go: TestLandRunsChecksWhenOnlyRecordIsScoped
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** check-record-form-T001, check-record-form-T002

### What the plan says

Change internal/engine/land.go, a guarded path: the guardrail stops the run for a person to approve this change; the code must not weaken any hard stop. In `keptChecks`, pick for each check name the record with `c.Check == name && c.Commit == head && c.Full()` (use slices.IndexFunc with that predicate instead of the check name alone), so a scoped record, or a record of another commit, is a no. Leave every other condition as it is (main, realm hash, design hash, contract commit, bound key, ended time, recheckBound). In `landedNote`, the loop over rec.Checked already filters on rec.Landed; also skip records that are not Full(). Write the test first in internal/engine/landkept_test.go, as the existing tests there do: a record with Form run.FormScoped and no other; assert the gate runs the checks. It must fail before the change because the scoped record is kept. Add a case where the full record is of an older commit. The test calls t.Parallel() first.

## check-record-form-T004: ygg metrics prints the scoped passes that a later full run refused

- **Acceptance criteria:**
  - [ ] The text output has a line that gives the number of attempts whose check passed in form scoped and was refused by a later check_result of form full in the same leaf.
  - [ ] The count is 0 for a run with no scoped check_result.
  - [ ] The run record's JSON has one new field scoped_refused with the count; every other figure and its JSON stay as they are.
  - [ ] A scoped pass that no later full run refuses, and a full failure before the scoped pass, are not counted.
- **Named test:** internal/metrics/scoped_test.go: TestScopedRefusedCount
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** check-record-form-T002

### What the plan says

Create internal/metrics/scoped.go (new) with `func (r *Run) scopedRefused(state *record, events []gungnir.Event)`. Read the check_result events in ledger order. A scoped pass is an event whose Result ends in ': exit 0' and whose Note contains 'form: scoped'. A refusal is a later event of the same leaf whose Note contains 'form: full' and whose Result does not end in ': exit 0' (a failure or a timeout; a skipped rung says 'skipped' and is not a refusal). Map an event's Node to its leaf the way the other measures do (see internal/metrics/measures.go and the Leaves Group). Count each (node, attempt) of a scoped pass once, whatever the number of refusals after it. Add a `ScopedRefused` int field tagged `json:"scoped_refused"` to `Run` in internal/metrics/types.go. Call scopedRefused from `Collect` in internal/metrics/collect.go after r.measure. In `(*Run).WriteText` in internal/metrics/render.go add a line `line(w, "scoped:", "%d scoped passes were refused by a later full run of the same leaf", r.ScopedRefused)` after the review line; it prints 0 when there is no scoped run. Do not add it to compare.go. Write the test first in internal/metrics/scoped_test.go with hand-made ledger lines (use the helpers in helpers_test.go): one scoped pass then a full failure in the same leaf gives 1; a run with only full lines gives 0. Existing render and JSON tests that pin the whole text or JSON change only by the new line and field.

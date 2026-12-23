---
title: "Tracker protocol: add, update and delete tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## tracker-protocol-update-delete-T001: The protocol gains add, update, delete and the two new error kinds

- **Acceptance criteria:**
  - [ ] `ValidateTrackerRequest` accepts `{"version":1,"op":"add","id":"a1","title":"T","body":"","state":"open"}`, `{"version":1,"op":"delete","key":"K-1"}` and the three update requests of the text, and refuses the four bad update requests of the text.
  - [ ] `ValidateTrackerAnswer` accepts `{"version":1,"op":"update"}`, `{"version":1,"op":"delete"}`, an add answer with an item, `unknown_state` with and without `states`, and `transition_refused`; it refuses `not_found` with `states`.
  - [ ] The schema's `error.kind` enum equals `AllTrackerErrorKinds()` element by element: nine kinds, `unknown_state` and `transition_refused` last.
  - [ ] `TrackerRequest` with `Expected` and `TrackerError` with `States` write those fields only when set, and what they write passes the schema.
  - [ ] `go test ./...` passes in the leaf: report and create still work in this task.
- **Named test:** schema/tracker_protocol_test.go TestValidateTrackerRequestChecksUpdate
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** nothing

### What the plan says

Add the operations add, update and delete, and the error kinds unknown_state and transition_refused, to the tracker adapter protocol. Do NOT remove report, create, `TrackerMove`, `TrackerRequest.Move` or the `can` fields `move`/`create` in this task: package `trackertest` still uses them, and a later task removes them. The version stays 1 and the schema title stays `ygg.tracker-protocol/v1`.

Files: `tracker_protocol.go`, `schema/tracker-protocol.schema.json` (guarded by `guardrails.yaml`: the run stops for a person to approve), `tracker_protocol_test.go`, `schema/tracker_protocol_test.go`.

Go (`tracker_protocol.go`):

- `TrackerOp` gains `TrackerOpAdd` (`add`), `TrackerOpUpdate` (`update`) and `TrackerOpDelete` (`delete`), after `TrackerOpList`.
- Doc comment of `TrackerOpUpdate`: an update changes what the request holds of the item (title, body, state, comment) and nothing else, and answers only version and op. With `expected`, when the item is no longer in that state, the adapter changes nothing and answers the error `moved` with `state` set to the state the item is in now. A comment sent twice with the same `id` leaves one comment. A state the tracker does not have gets `unknown_state`; a state it has but will not move the item to gets `transition_refused`.
- Doc comment of `TrackerOpDelete`: removes the one item of `key` and answers only version and op; after it, `get` of that key answers `not_found`. An adapter whose tracker cannot delete, or whose credential may not, answers `unsupported` and removes nothing.
- `TrackerErrorKind` gains `TrackerErrorUnknownState` (`unknown_state`) and `TrackerErrorTransitionRefused` (`transition_refused`). `AllTrackerErrorKinds` returns nine, in this order: not_found, credential_refused, rate_limited, unreachable, unsupported, moved, invalid, unknown_state, transition_refused. Its doc comment says nine.
- `TrackerError` gains `States []string` with JSON `states,omitempty`: for unknown_state, the states the tracker has, when the adapter can list them. transition_refused has no field of its own: the tracker's reason is in `message`.
- `TrackerRequest` gains `Expected string` with JSON `expected,omitempty` (update: the state the item must be in). Update the field comments: `Key` serves get, update, delete; `ID` serves add (the request's id) and update (the comment's id); `Title`, `Body`, `State` serve add and update.

Schema (`schema/tracker-protocol.schema.json`), added beside the existing defs:

- `request-add`: what `request-create` holds, with `op` const `add`: required version, op, id (text), title (`tracker-item.schema.json#/$defs/title`), body (string, may be empty), state (text); optional target, labels, depends_on (words), type, parent (strings); additionalProperties false.
- `request-update`: required version, op (`update`), key (text); optional target, title (title), body (string), state (text), comment (text), expected (text), id (text); additionalProperties false; `anyOf` requiring one of title, body, state, comment; `expected` only with `state` (`dependentRequired: {"expected": ["state"]}`); `id` required with `comment` and allowed only with it (`dependentRequired: {"comment": ["id"], "id": ["comment"]}`).
- `request-delete`: required version, op (`delete`), key (text); optional target; nothing else.
- `answer-add`: required version, op (`add`), item (`#/$defs/item`); nothing else. `answer-update` and `answer-delete`: required version and op, nothing else.
- Add the six to the `request` and `answer` oneOf lists. `answer-failed.op` enum: describe, get, list, report, create, add, update, delete (report and create leave in a later task).
- `error.kind` enum: the nine kinds in the order above. `error.states`: array of text, minItems 1, uniqueItems true. Allowed only when kind is `unknown_state` (an `if` kind const unknown_state ... `else` `not` required states, combined with the existing moved rule through `allOf`).

Tests, written first:

- `schema/tracker_protocol_test.go`: new `TestValidateTrackerRequestChecksUpdate`, which accepts `{"version":1,"op":"update","key":"K-1","state":"done","expected":"open"}`, `{"version":1,"op":"update","key":"K-1","id":"c1","comment":"hi"}` and `{"version":1,"op":"update","key":"K-1","title":"T","body":""}`, and refuses `{"version":1,"op":"update","key":"K-1"}`, `{"version":1,"op":"update","key":"K-1","expected":"open"}`, `{"version":1,"op":"update","key":"K-1","comment":"hi"}` and `{"version":1,"op":"update","key":"K-1","state":"done","move":{"to":"done","expected":"open"}}`. Extend `TestValidateTrackerRequestAcceptsEachOperation` and `TestValidateTrackerAnswerAcceptsEachOperation` with add, update and delete (delete with only version, op and key). New test: unknown_state with and without `states` and transition_refused (message `the workflow does not allow open to done`) pass; `{"version":1,"op":"update","error":{"kind":"not_found","message":"m","states":["open"]}}` is refused. Rename `TestValidateTrackerAnswerAcceptsOnlyTheSevenErrorKinds` to `TestValidateTrackerAnswerAcceptsOnlyTheNineErrorKinds` and assert the schema's `error.kind` enum equals `AllTrackerErrorKinds()` element by element. Extend the "accepts what the Go type writes" tests with an update with `Expected`, a delete with only `Key`, an add, and an error with `States`.
- `tracker_protocol_test.go`: `TestTrackerProtocolConstants` asserts the words of add, update and delete and that the version is 1; the "writes only its operation's fields" tests cover add, update with `expected`, delete with only `key`, and `TrackerError` writing `states` only when set.

## tracker-protocol-update-delete-T002: The suite and the sample adapter use add and update in place of create and report

- **Acceptance criteria:**
  - [ ] With no arguments, `Check` on the sample adapter reports every case `Passed`, with the names describe, required-fields, list-pages, write-refused, update-moved, update-once, add-once, errors/not_found, errors/credential_refused, errors/rate_limited, errors/unreachable, credential-redirect, hostile-body, read-after-write, credential-not-in-output, abilities, in that order.
  - [ ] `-break=update-moved` fails update-moved with a reason holding `moved`; `-break=update-once` fails update-once with `update: the same id sent twice left 2 comments on ITEM-1, want 1`; `-break=add-once` fails add-once with `add: the same id sent twice made 2 items titled "trackertest add-once", want 1`.
  - [ ] update-moved passes only when the error `moved` carries `state` equal to the item's seeded state A.
  - [ ] No request the suite sends has op `report` or `create`, and no case name holds `report`, `create` or `move-skipped`.
- **Named test:** trackertest/trackertest_test.go TestCheckSampleAdapterPasses
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-protocol-update-delete-T001

### What the plan says

Move package `trackertest` and its sample adapter from the operations report and create to update and add, and rename three cases. The `can` fields stay `comment`, `move`, `create` in this task (a later task renames them); read `can.move` where a case needs to change a state and `can.create` where it needs to add.

Files: `trackertest/check.go` (the `cases` table), `trackertest/cases_report.go` (`canReport`, `caseWriteRefused`, `caseMoveSkipped`, `caseReportOnce`), `trackertest/cases_create.go` (`canCreate`, `createReq`, `caseCreateOnce`, `caseHostileBody`, `caseReadAfterWrite`), `trackertest/cases_credential.go` (`caseAbilities`), `trackertest/run.go` (doc comment of `newID`), `trackertest/testdata/adapter/main.go` (`main`, `createOp`, `reportOp`), `trackertest/sampletracker_test.go` (`handleMove`), `trackertest/trackertest_test.go`. Rename `cases_report.go` to `cases_update.go` and `cases_create.go` to `cases_add.go`, and name the functions after the new names (`caseUpdateMoved`, `caseUpdateOnce`, `caseAddOnce`, `addReq`, `canAdd`).

Cases (order and names in `cases`): describe, required-fields, list-pages, write-refused, update-moved, update-once, add-once, then the rest as now.

- write-refused: sends `update` with the item's `key`, a new `id` and a `comment`. Its fail reason is `update: the tracker refused the write but the answer reports no error`.
- update-moved (was move-skipped): seeds a `ready` item (state A) and an `active` item (state B); Skipped when A equals B. Sends `update` for the first key with `state` B and `expected` B, no comment. Passes when the error kind is `moved` and its `state` is A, and, when `Inspect` is supported, the item is still in A. Fails when there is no error or another kind (`update: want error kind moved, got <kind>`), when the error's state is not A (`update: error moved has state <s>, want <A>`), or when the state changed (`update: the item moved from A to B though it was not in the expected state`).
- update-once (was report-once): sends the same `update` twice: same `key`, `id` and `comment`, nothing else. Reasons start with `update:` (`update: the same id sent twice left %d comments on %s, want 1`). Its Inspect skip reason stays `the setup cannot inspect the tracker (Inspect: unsupported)`.
- add-once (was create-once): as create-once with op `add`; the title is `trackertest add-once`; reason `add: the same id sent twice made %d items titled %q, want 1`.
- hostile-body and read-after-write: send `add` in place of `create`; reasons say `add` (`get ITEM-7 after add: title "x", want "y"`). The state part of read-after-write sends `update` with `state` B and `expected` A.
- abilities: `can.comment` needs update-once, `can.move` needs update-moved, `can.create` needs add-once.

Sample adapter (`testdata/adapter/main.go`): op `add` does what `createOp` does; op `update` replaces `reportOp`: when the request has `state`, it first posts the move (`to` = state, `expected` = the request's `expected`, empty when absent) and answers `moved` with the item's state on a 409, changing nothing else; then, when the request has `comment`, it posts the comment with the request's `id`. It answers `{"version":1,"op":"update"}` on success. A request with `title` or `body` in an update answers `unsupported` for now. report and create answer `unsupported` (default branch). Break modes renamed: `-break=update-moved` reads the item's current state and sends it as the expected one; `-break=update-once` sends a random comment id; `-break=add-once` sends a random add id; `-break=write-refused` and `-break=abilities` (answers success with no comment written) as now.

Sample tracker (`sampletracker_test.go`, `handleMove`): an empty `expected` moves without the check.

Tests, first: `TestCheckSampleAdapterPasses` wants the new names; `TestBrokenAdapterFailsItsCase` rows for update-moved (`moved`), update-once and add-once with the reasons of the criteria, and abilities with `can.comment is claimed but update-once was failed`; `TestUnsupportedSetupSkips` and `TestAbilitiesNamesSkippedCase` use `update-once`. Keep every other case's checks as they are.

## tracker-protocol-update-delete-T003: describe claims the five abilities, and report and create are gone

- **Acceptance criteria:**
  - [ ] `ValidateTrackerRequest` refuses `{"version":1,"op":"report","id":"r1","key":"K-1","comment":"hi"}` and `{"version":1,"op":"create","id":"c1","title":"T","body":"","state":"open"}`; `ValidateTrackerAnswer` refuses `{"version":1,"op":"report"}` and a create answer with an item.
  - [ ] A describe answer whose `can` lacks any one of comment, edit, state, add, delete, or holds `move` or `create`, is refused by `ValidateTrackerAnswer`.
  - [ ] `TestTrackerProtocolConstants` asserts version 1 and exactly the six operations describe, get, list, add, update, delete; `TrackerOpReport`, `TrackerOpCreate`, `TrackerMove` and `TrackerRequest.Move` no longer exist.
  - [ ] `Check` on the sample adapter still reports every case `Passed`.
- **Named test:** schema/tracker_protocol_test.go TestValidateTrackerAnswerRefusesACanWithoutEachAbility
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-protocol-update-delete-T002

### What the plan says

Rename the describe abilities and remove the operations report and create, with no alias. The version stays 1.

Files: `tracker_protocol.go`, `schema/tracker-protocol.schema.json` (guarded: a person approves), `tracker_protocol_test.go`, `schema/tracker_protocol_test.go`, `trackertest/cases_update.go` and `trackertest/cases_add.go`, `trackertest/cases_credential.go` (`caseAbilities`), `trackertest/testdata/adapter/main.go`, `trackertest/trackertest_test.go` where it names the old fields.

Go:

- `TrackerCan` holds five booleans, in this order: `Comment` (`comment`: an update may carry a comment), `Edit` (`edit`: an update may change the title and the body), `State` (`state`: an update may change the state), `Add` (`add`) and `Delete` (`delete`). Doc comment of `TrackerCan`: an adapter answers the error `unsupported`, and changes nothing, to an operation or a part of an update that it claims false: add when add is false, delete when delete is false, an update with comment when comment is false, with title or body when edit is false, with state when state is false. delete may also answer unsupported when delete is true, when the credential does not allow it.
- Remove `TrackerOpReport`, `TrackerOpCreate`, `TrackerMove` and the field `TrackerRequest.Move`. `TrackerOp` has six constants in this order: describe, get, list, add, update, delete.

Schema:

- Remove `request-report`, `request-create`, `answer-report`, `answer-create` and their entries in the `request` and `answer` lists. `answer-failed.op` enum is exactly describe, get, list, add, update, delete.
- `answer-describe.can`: required comment, edit, state, add, delete, each boolean; additionalProperties false.
- `description`: `The tracker adapter protocol, version 1: one request and one answer for each of describe, get, list, add, update and delete.`

Suite: cases that read `can.move` read `can.state`; cases that read `can.create` read `can.add`; the skip reasons say `state` and `add`. abilities: `can.comment` needs update-once, `can.state` needs update-moved, `can.add` needs add-once (edit and delete come in later tasks).
Sample adapter: describe answers `can` with comment, state and add true, and edit and delete false; it keeps answering `unsupported` to an update with title or body, and to delete.

Tests, first: in `schema/tracker_protocol_test.go`, new `TestValidateTrackerAnswerRefusesACanWithoutEachAbility` (a describe answer lacking each of the five in turn, and one holding `move`, one holding `create`, are refused); the report and create requests and answers above are refused (in `TestValidateTrackerRequestRefusesBadRequests` and `TestValidateTrackerAnswerRefusesBadAnswers`); the "accepts each operation" tests hold exactly the six, with `can` of five; the "what the Go type writes" tests use the five abilities. In `tracker_protocol_test.go`, `TestTrackerProtocolConstants` asserts the six operations with their words.

## tracker-protocol-update-delete-T004: Case update-edit checks a change of title and body

- **Acceptance criteria:**
  - [ ] The sample adapter claims `can.edit`, and `Check` with no arguments reports update-edit `Passed`, after update-once and before add-once.
  - [ ] With `-break=update-edit` (the adapter writes the title but not the body), update-edit is `Failed` with a reason holding `body`.
  - [ ] With a setup whose `Inspect` returns `ErrUnsupported`, update-edit is `Skipped` with a reason that names `Inspect`, never `Passed`.
  - [ ] abilities fails with `can.edit is claimed but update-edit was ...` when edit is claimed and update-edit did not pass.
- **Named test:** trackertest/trackertest_test.go TestBrokenAdapterFailsItsCase/update-edit
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-protocol-update-delete-T003

### What the plan says

Add the case update-edit and the parts it needs.

Files: `trackertest/types.go` (`Inspection`), `trackertest/check.go` (`cases`), `trackertest/cases_update.go` (new function `caseUpdateEdit`), `trackertest/cases_credential.go` (`caseAbilities`), `trackertest/sampletracker_test.go` (`inspect`, a new handler for an edit), `trackertest/testdata/adapter/main.go` (the update op and describe), `trackertest/trackertest_test.go`.

- `Inspection` gains `Title string` and `Body string` after `State` and `Comments`: what the tracker itself holds of the item.
- Case `update-edit`, in `cases` right after `update-once`: needs `can.edit` (Skipped with the reason `the adapter does not say it can edit` when false; a later task checks the refusal). The suite seeds one item in stage `ready`. When `Inspect` of its key returns `ErrUnsupported`, it is Skipped with `the setup cannot inspect the tracker (Inspect: unsupported)`. It sends `update` with the key, the title `trackertest edited title` and the body `edited body`. It passes when the answer has no error and `Inspect` shows that title and that body, byte for byte. It fails otherwise, naming the field: `update ITEM-1: Inspect shows title "seed", want "trackertest edited title"`, and the same with `body`.
- abilities: `can.edit` true needs update-edit passed.
- Sample tracker: a new route `POST /items/{key}/edit` with JSON `{"title"?: string, "body"?: string}` sets the fields it holds (pointers, so an empty body is set); 404 for an unknown key; it is a POST, so the write-refused fault refuses it. `inspect` fills `Title` and `Body`.
- Sample adapter: describe claims `edit` true. Update with `title` or `body` posts the edit, after the state move (so a `moved` error changes nothing) and before the comment. `-break=update-edit` sends the title but drops the body.

Tests, first: `TestCheckSampleAdapterPasses` wants update-edit in its place; `TestBrokenAdapterFailsItsCase` gets the row `{"update-edit", "update-edit", "body"}`; `TestUnsupportedSetupSkips` gets the row for update-edit.

## tracker-protocol-update-delete-T005: Case delete checks that an item is removed

- **Acceptance criteria:**
  - [ ] The sample adapter claims `can.delete`, implements `delete`, and `Check` with no arguments reports delete `Passed`, right after add-once.
  - [ ] With `-break=delete` (answers success and keeps the item), delete is `Failed` with `delete ITEM-1: get answers the item after delete, want not_found`.
  - [ ] When the adapter answers `unsupported` to delete while claiming it, the case passes only when `get` of that key still answers the item.
  - [ ] After a delete, the sample setup's `Inspect` of that key returns an error that is not `ErrUnsupported`; with an `Inspect` that returns `ErrUnsupported`, delete is `Skipped` with a reason naming `Inspect`.
- **Named test:** trackertest/trackertest_test.go TestBrokenAdapterFailsItsCase/delete
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-protocol-update-delete-T004

### What the plan says

Add the case delete and the parts it needs.

Files: `trackertest/types.go` (doc comment of `Setup`), `trackertest/check.go` (`cases`), new `trackertest/cases_delete.go` (`caseDelete`), `trackertest/cases_credential.go` (`caseAbilities`), `trackertest/sampletracker_test.go` (new `handleDelete`), `trackertest/testdata/adapter/main.go` (new delete op, describe), `trackertest/trackertest_test.go`.

- Doc comment of `Setup`: after an item is deleted, `Inspect` of its key returns an error that is not `ErrUnsupported`.
- Case `delete`, in `cases` right after `add-once`: needs `can.delete` (Skipped with `the adapter does not say it can delete` when false; a later task checks the refusal). The suite seeds two items in stage `ready`. When `Inspect` of the first key returns `ErrUnsupported`, it is Skipped with `the setup cannot inspect the tracker (Inspect: unsupported)`. It sends `delete` for the first key.
  - The answer is the error `unsupported` (the credential may not delete): passes when `get` of the first key still answers the item; else fails with `delete ITEM-1: answered unsupported but get no longer finds the item`.
  - The answer has no error: passes when `get` of the first key answers the error `not_found`, `Inspect` of the first key returns an error, and `get` of the second key still answers its item. Reasons: `delete ITEM-1: get answers the item after delete, want not_found`, `delete ITEM-1: Inspect still finds the item`, `delete ITEM-1: get of ITEM-2 answers <error>, want the item`.
  - Any other error kind fails: `delete: want no error or error kind unsupported, got <kind>`.
- abilities: `can.delete` true needs delete passed.
- Sample tracker: `DELETE /items/{key}` removes the item (404 when unknown); keep the keys of the other items unchanged. Later `GET`, `inspect` and posts on that key answer not found. The write-refused fault refuses DELETE too.
- Sample adapter: describe claims `delete` true; op `delete` sends the DELETE and answers `{"version":1,"op":"delete"}`, or `not_found` on a 404. `-break=delete` answers success and sends nothing.

Tests, first: `TestCheckSampleAdapterPasses` wants delete in its place; `TestBrokenAdapterFailsItsCase` gets the row `{"delete", "delete", "get answers the item after delete, want not_found"}`; `TestUnsupportedSetupSkips` gets the row for delete.

## tracker-protocol-update-delete-T006: Cases errors/unknown_state and errors/transition_refused tell the two kinds apart

- **Acceptance criteria:**
  - [ ] `FaultTransitionRefused` (`transition_refused`) exists, the sample setup provokes it, and `Check` with no arguments reports both new cases `Passed`, after errors/unreachable.
  - [ ] `-break=errors/unknown_state` (answers transition_refused to an unknown state) fails errors/unknown_state with `update: want error kind unknown_state, got transition_refused`; `-break=errors/transition_refused` fails errors/transition_refused with `update: want error kind transition_refused, got unknown_state`.
  - [ ] With a setup whose `Fault` returns `ErrUnsupported`, errors/transition_refused is `Skipped` with `the setup cannot provoke a refused transition (Fault: unsupported)`.
  - [ ] abilities fails when `can.state` is claimed and errors/unknown_state did not pass.
- **Named test:** trackertest/trackertest_test.go TestBrokenAdapterFailsItsCase/errors/unknown_state
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-protocol-update-delete-T005

### What the plan says

Add the fault and the two error cases.

Files: `trackertest/types.go` (`FaultKind`), `trackertest/check.go` (`cases`), `trackertest/cases_errors.go` (new `caseErrUnknownState`, `caseErrTransitionRefused`), `trackertest/cases_credential.go` (`caseAbilities`), `trackertest/sampletracker_test.go` (`handleMove`, a `transitionRefused` flag), `trackertest/trackertest_test.go` (`sampleSetup.Fault`), `trackertest/testdata/adapter/main.go` (the update op, `errKind`).

- `FaultKind` gains `FaultTransitionRefused FaultKind = "transition_refused"`: after it, the tracker refuses, by a rule of its own, every change of state of the seeded items until `Cleanup`. A setup that cannot provoke it returns `ErrUnsupported`.
- Order in `cases`: ... errors/unreachable, errors/unknown_state, errors/transition_refused, credential-redirect ...
- errors/unknown_state: needs `can.state` (Skipped when false). Seeds one `ready` item and sends `update` with its key and `state` `trackertest-no-such-state`. Passes when the error kind is `unknown_state`, its `states`, when given, do not hold `trackertest-no-such-state`, and, when `Inspect` is supported, the item is still in its seeded state.
- errors/transition_refused: needs `can.state` and `Fault(FaultTransitionRefused)`; on `ErrUnsupported` it is Skipped with `the setup cannot provoke a refused transition (Fault: unsupported)`, never Passed. Seeds a `ready` item (A) and an `active` item (B); Skipped when A equals B. Provokes the fault, then sends `update` for the first key with `state` B and no `expected`. Passes when the error kind is `transition_refused`, and, when `Inspect` is supported, the item is still in A.
- Both fail when the answer has no error or another kind: `update: want error kind <want>, got <kind or no error>`; when the item changed: `update: the item moved from A to <s>`; when states hold the sent word: `update: states hold trackertest-no-such-state`.
- abilities: `can.state` true needs update-moved and errors/unknown_state passed (not errors/transition_refused).
- Sample tracker: a move to a state not among `sampleStates`' values answers 422 with `{"error":"unknown_state","states":[...the six states, sorted]}`; when the `transitionRefused` flag is set, any move answers 422 with `{"error":"transition_refused","message":"the workflow refuses this move"}`. The sample setup's `Fault(FaultTransitionRefused)` sets the flag.
- Sample adapter: maps the 422 `unknown_state` to the error `unknown_state` with `states`, and `transition_refused` to `transition_refused` with the tracker's message. `-break=errors/unknown_state` and `-break=errors/transition_refused` swap the two kinds.

Tests, first: `TestCheckSampleAdapterPasses` wants the new names; two `TestBrokenAdapterFailsItsCase` rows with the reasons of the criteria; `TestUnsupportedSetupSkips` gets the errors/transition_refused row.

## tracker-protocol-update-delete-T007: An ability claimed false must answer unsupported

- **Acceptance criteria:**
  - [ ] With `-deny=<ability>` for each of comment, edit, state, add and delete, the case of that ability (update-once, update-edit, update-moved, add-once, delete) is `Passed`.
  - [ ] With `-deny-broken=<ability>` for each of the five, that case is `Failed` with a reason that holds `unsupported` and names the ability, such as `update: can.edit is false, want error kind unsupported, got no error`.
  - [ ] With `-deny=comment`, write-refused is `Skipped`; with `-deny=state`, errors/unknown_state and errors/transition_refused are `Skipped`; with `-deny=add`, hostile-body and read-after-write are `Skipped`.
  - [ ] With no arguments, `Check` still reports every case `Passed`.
- **Named test:** trackertest/trackertest_test.go TestDeniedAbilityAnswersUnsupported
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-protocol-update-delete-T006

### What the plan says

When describe claims one of the five abilities false, its own case checks that the adapter refuses it.

Files: `trackertest/cases_update.go` (`caseUpdateOnce`, `caseUpdateEdit`, `caseUpdateMoved`), `trackertest/cases_add.go` (`caseAddOnce`), `trackertest/cases_delete.go` (`caseDelete`), a new helper `checkRefused` in `trackertest/cases_update.go`, `trackertest/testdata/adapter/main.go`, `trackertest/trackertest_test.go`.

- When the ability is false (describe passed): update-once sends `update` with a seeded key, a new `id` and a `comment`; update-edit sends `update` with a `title`; update-moved seeds a `ready` and an `active` item and sends `update` for the first with `state` set to the active item's state word; add-once sends `add` (state of a seeded `triage` item); delete seeds an item and sends `delete` of its key. The case passes when the answer carries the error kind `unsupported` and, when `Inspect` is supported, the item is unchanged (state, comments, title and body as before; after delete, `Inspect` still finds it; after add, a `list` of that state holds no item with that title). It fails otherwise, naming the ability: `<op>: can.<ability> is false, want error kind unsupported, got <kind or no error>`, or `<op>: can.<ability> is false but the item changed`.
- When describe failed, these cases stay Skipped with `describe failed`. The other cases that need an ability (write-refused, errors/unknown_state, errors/transition_refused, hostile-body, read-after-write) stay Skipped when it is claimed false.
- Sample adapter: new flag `-deny=<ability>` claims that ability false in describe and answers `unsupported` (changing nothing) to the operation or update part of it; `-deny-broken=<ability>` claims it false but still does it. Abilities: comment, edit, state, add, delete. Any other value makes the adapter print an error on stderr and exit 1.

Tests, first: new `TestDeniedAbilityAnswersUnsupported`, table-driven over the five abilities with their cases, asserting `Passed` with `-deny`; new `TestDeniedAbilityBrokenFails` asserting `Failed` with `unsupported` in the reason with `-deny-broken`; and the Skipped cases of the third criterion.

## tracker-protocol-update-delete-T008: The architecture page names the six operations, nine kinds and new cases

- **Acceptance criteria:**
  - [ ] `TestTheArchitecturePageNamesTheTrackerItemAndProtocol` asserts the page holds `describe, get, list, add, update and delete`, `unknown_state` and `transition_refused`, and not `report and create`.
  - [ ] `TestTheArchitecturePageNamesTheTrackerAdapterSuite` asserts the twenty case names, from update-moved, update-once, update-edit, add-once and delete to errors/unknown_state and errors/transition_refused, and `FaultTransitionRefused`, and that the page holds no `report-once`, `create-once` or `move-skipped`.
  - [ ] Both tests fail on the parent commit and pass after it; the bullets keep their order.
- **Named test:** docs_test.go TestTheArchitecturePageNamesTheTrackerAdapterSuite
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** tracker-protocol-update-delete-T006

### What the plan says

Update `docs/architecture.md`, section Responsibilities, and `docs_test.go`.

- The bullet on the tracker item and the tracker adapter protocol (around line 120): replace `with the five operations describe, get, list, report and create, and the seven error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved and invalid` with `with the six operations describe, get, list, add, update and delete, and the nine error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved, invalid, unknown_state and transition_refused`. The rest of the bullet stays; it still ends with ``These are not the agent adapters of `schema.Adapters` and package `agent`.``
- The bullet on the tracker adapter suite (around line 133): the cases are describe, required-fields, list-pages, write-refused, update-moved, update-once, update-edit, add-once, delete, errors/not_found, errors/credential_refused, errors/rate_limited, errors/unreachable, errors/unknown_state, errors/transition_refused, credential-redirect, hostile-body, read-after-write, credential-not-in-output and abilities. Say that `Inspect` returns an item's state, comments, title and body, and that `Fault` can also provoke a refused transition (`FaultTransitionRefused`). The rest of the bullet stays.
- Tests, first: extend `TestTheArchitecturePageNamesTheTrackerItemAndProtocol` and `TestTheArchitecturePageNamesTheTrackerAdapterSuite` in `docs_test.go` as the criteria say; drop the old names from the want list.

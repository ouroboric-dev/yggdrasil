---
title: "Tracker item and adapter protocol in Gungnir tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## tracker-item-protocol-T001: TrackerStage, TrackerWireItem and TrackerItem with their Check methods

- **Acceptance criteria:**
  - [ ] AllTrackerStages() returns the six stages in the order triage, ready, active, review, done, dropped, and their JSON values are exactly those words.
  - [ ] TrackerItem.Check refuses an item that lacks any one of ref, key, title, state or stage, and the error names the field. An empty body is accepted.
  - [ ] TrackerItem.Check refuses the stages "Ready", "in-progress" and "", a title that holds a NUL, a line feed or a carriage return, and an approved with an empty by or an at of "2026-12-22" or "yesterday".
  - [ ] Decoding a wire item JSON that carries "stage":"ready" into TrackerWireItem with DisallowUnknownFields fails, and TrackerWireItem.Check applies the same rules as TrackerItem.Check without the stage.
  - [ ] An item with state "closed:not_planned", priority "P1", labels ["ygg:ready","Bug"] and type "Epic" passes Check and keeps those exact values after json.Marshal and json.Unmarshal.
- **Named test:** tracker_item_test.go: TestTrackerItemCheckRefusesAMissingField
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** nothing

### What the plan says

Add the tracker work item to package gungnir, beside tracker.go. Do not change tracker.go or tracker_test.go.

New file tracker_item.go, new test file tracker_item_test.go. Write the tests first.

Types:

- type TrackerStage string, with constants TrackerStageTriage = "triage", TrackerStageReady = "ready", TrackerStageActive = "active", TrackerStageReview = "review", TrackerStageDone = "done", TrackerStageDropped = "dropped". func AllTrackerStages() []TrackerStage returns a new slice of the six in that order.
- type TrackerApproval struct { By string `json:"by"`; At string `json:"at"` }: by is the tracker's account name, at an RFC 3339 timestamp such as "2026-12-22T10:30:00Z".
- type TrackerWireItem struct, the item as an adapter sends it, with these JSON fields: ref, key, title, body, state (strings, always written); url, parent, priority, type (strings, omitempty); depends_on, labels ([]string, omitempty); approved (*TrackerApproval, omitempty). Go field names: Ref, Key, Title, Body, State, URL, Parent, DependsOn, Priority, Labels, Type, Approved. It has no stage field.
- type TrackerItem struct { TrackerWireItem; Stage TrackerStage `json:"stage"` }. The embedded struct has no JSON tag, so its fields are flattened: the item's JSON is the wire item's fields plus stage.

func (w TrackerWireItem) Check() error returns an error that names the field for the first fault it finds, nil otherwise:

- ref, key, title or state is the empty string (body may be empty);
- title holds a NUL byte (U+0000), a line feed or a carriage return (the body may hold them);
- an element of depends_on or labels is the empty string;
- approved is set and by is empty, or time.Parse(time.RFC3339, at) fails.

func (i TrackerItem) Check() error runs i.TrackerWireItem.Check(), then refuses a stage that is not one of AllTrackerStages(), naming the field stage and the value.

No function changes the text of state, priority, labels or type: no trimming, no change of case, no fixed set of values. Check never mutates the item.

Tests (table-driven): a valid item {ref gh:1234567, key acme/shop#12, title Add login, body Users sign in with email., state open, stage triage} passes; removing each of ref, key, title, state, stage in turn fails with the field's name in the error; body "" passes; each bad stage, each bad title, each bad approved fails; the tracker-words round trip of the criteria; decoding {"ref":"r","key":"k","title":"t","body":"","state":"open","stage":"ready"} into TrackerWireItem with a json.Decoder and DisallowUnknownFields returns an error.

## tracker-item-protocol-T002: TrackerRevision: the SHA-256 of title, NUL and body

- **Acceptance criteria:**
  - [ ] TrackerRevision("Add login", "Users sign in with email.") is "sha256:b8f61e994080ab78b20d40b43f3a16bbf76333728f36d35549eadec819bcc194".
  - [ ] Two items with the same title and body and different ref, key, state, stage, url, parent, depends_on, priority, labels, type and approved have the same Revision().
  - [ ] Changing the title alone, or the body alone, changes the revision.
  - [ ] Title "Add login" with body "x" has a different revision from title "Add" with body " login\nx", and from every other split of the same text tried by the test.
- **Named test:** tracker_item_test.go: TestTrackerRevisionIsPinned
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** tracker-item-protocol-T001

### What the plan says

Add the item's revision to tracker_item.go (from T001), with its tests in tracker_item_test.go. Write the tests first.

func TrackerRevision(title, body string) string returns "sha256:" followed by the 64 lower-case hex digits of the SHA-256 (crypto/sha256, encoding/hex) of: the title's bytes, one NUL byte (0x00), then the body's bytes. No normalisation: no trimming, no Unicode normalisation, no line-ending change.

func (i TrackerItem) Revision() string returns TrackerRevision(i.Title, i.Body).

The revision is not a field of TrackerItem or TrackerWireItem and is never marshalled.

Tests: the pinned value of the criteria; two items differing in every field but title and body give the same Revision(); a changed title, a changed body each give a different one; for title "Add login" with body "x", the splits ("Add", " login\nx"), ("Add ", "login\nx"), ("Add login\n", "x") and ("", "Add login\x00x") each give a different revision; a body with "\r\n" differs from the same body with "\n".

## tracker-item-protocol-T003: tracker-item.schema.json and schema.ValidateTrackerItem

- **Acceptance criteria:**
  - [ ] schema.ValidateTrackerItem accepts {"ref":"gh:1234567","key":"acme/shop#12","title":"Add login","body":"Users sign in with email.","state":"open","stage":"triage"} and returns nil.
  - [ ] For each of ref, key, title, body, state and stage, the valid item without that field is refused by ValidateTrackerItem with a *ValidationError, and, for ref, key, title, state and stage, the same item decoded into gungnir.TrackerItem is refused by Check. A missing body is refused by the schema; Check reads it as an empty body, which is allowed.
  - [ ] ValidateTrackerItem refuses an unknown field, the stages "Ready", "in-progress" and "", the title "Add\nlogin", approved without by, without at, with by "", and with at "2026-12-22" or "yesterday"; it accepts at "2026-12-22T10:30:00Z".
  - [ ] An item with state "closed:not_planned", priority "P1", labels ["ygg:ready","Bug"] and type "Epic" is accepted.
  - [ ] go test ./... and go vet ./... pass, including TestEveryContractHasItsSchema, TestSchemasUseOnlyTheSharedKeywords, TestSchemaPatternsMeanTheSameInGoAndJS, TestSchemasDefineOnlyWhatTheyUse and the about tests, unchanged.
- **Named test:** schema/tracker_item_test.go: TestValidateTrackerItemRefusesAMissingField
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-item-protocol-T001

### What the plan says

Add the item's JSON Schema to package schema. This touches schema/, which guardrails.yaml guards: the run stops for a person to approve it. Do not change any existing schema file or any existing test.

New file schema/tracker-item.schema.json, $schema https://json-schema.org/draft/2020-12/schema, $id <https://github.com/ouroboric-dev/gungnir/schema/tracker-item.schema.json>, title ygg.tracker-item/v1, and a description in plain words (the tracker work item: an item of any task tracker, with its stage). Use only the shared keywords listed in schema/contract_test.go (sharedKeywords): no format, no allOf, no anyOf. Every object with properties sets additionalProperties to false.

Shape: an object with required ref, key, title, body, state, stage and optional url, parent, depends_on, priority, labels, type, approved; no other field. Put the reusable shapes in `$defs` so that T007 can refer to them by file name (`tracker-item.schema.json#/$defs/<name>`), and refer to each from this file's properties so each `$def` is used:

- $defs/text: a string with minLength 1 (ref, key, state);
- $defs/title: a string with minLength 1 and the pattern ^[^\x00\n\r]+$ (no NUL, line feed or carriage return; spell the classes out, no \s, \S or dot, as TestSchemaPatternsMeanTheSameInGoAndJS asks);
- $defs/words: an array of $defs/text (depends_on, labels);
- $defs/approved: an object with required by ($defs/text) and at, a string with the pattern `^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\.[0-9]+)?(Z|[+-][0-9]{2}:[0-9]{2})$`, no other field;
- $defs/stage: a string with enum triage, ready, active, review, done, dropped.

body, url, parent, priority and type are plain strings (body may be empty). state, priority, labels and type are not limited to a set of values.

Register the schema as a contract in schema/contract.go: a constant ContractTrackerItem Contract = "ygg.tracker-item/v1", an entry in schemaNames (tracker-item.schema.json) and in Contracts() (append it at the end). Do not add it to agentOutputs: no session returns it. The existing test TestEveryContractHasItsSchema needs this, since every embedded schema must belong to a contract.

New file schema/tracker_item.go: func ValidateTrackerItem(data []byte) error returns Validate(ContractTrackerItem, data): nil, or a *ValidationError whose errors point at the faulty field. Return a plain nil on success, never a typed nil.

New test file schema/tracker_item_test.go, written first: the valid item of the criteria; each of the six required fields removed in turn is refused by ValidateTrackerItem with a *ValidationError (errors.As) and, for ref, key, title, state and stage, the same JSON decoded into gungnir.TrackerItem is refused by Check; the stage, title, approved and unknown-field cases of the criteria; the tracker-words item is accepted.

## tracker-item-protocol-T004: TrackerStages with Check, State and Apply

- **Acceptance criteria:**
  - [ ] TrackerStages{"ready":{"open"},"triage":{"open"}}.Check() returns an error that names the state open and both stages ready and triage; Check also refuses an unknown stage, a listed stage with no states, an empty state and a state twice under one stage.
  - [ ] With {"done":["closed:completed","merged"]}, State(TrackerStageDone) returns "closed:completed" and nil; State of a stage the map leaves out, and of TrackerStage("nope"), returns "" and an error.
  - [ ] With {"ready":["ygg:ready"]}, Apply of a wire item in state "ygg:ready" returns a TrackerItem with every field of the wire item and stage ready, and a nil error.
  - [ ] Apply of a wire item in a state the map does not name returns the zero TrackerItem and an error for which errors.Is(err, ErrTrackerUnknownState) holds and whose text names the state; the stage is never ready.
- **Named test:** tracker_stages_test.go: TestTrackerStagesApplyRefusesAnUnknownState
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-item-protocol-T001

### What the plan says

Add the stage map to package gungnir. New file tracker_stages.go, new test file tracker_stages_test.go. Write the tests first.

`type TrackerStages map[TrackerStage][]string`: for each stage, the tracker's state words that belong to it. A stage may be left out. The first state listed is the one a move to that stage sets.

var ErrTrackerUnknownState = errors.New("the stage map does not name the state") (exported sentinel).

func (m TrackerStages) Check() error refuses, with an error that says which and where:

- a key that is not one of AllTrackerStages();
- a listed stage with no states;
- an empty state;
- a state listed twice under one stage;
- a state listed under two stages: the error names the state and both stages, such as: the state "open" is listed under both ready and triage (name the stages in the order of AllTrackerStages(), so the message is stable).

func (m TrackerStages) State(stage TrackerStage) (string, error) returns the first state listed for the stage. For a value that is not a stage, or a stage the map leaves out or lists with no states, it returns "" and an error naming the stage.

func (m TrackerStages) Apply(w TrackerWireItem) (TrackerItem, error): find the stage that lists w.State (an exact, case-sensitive match; look through stages in the order of AllTrackerStages()). Found: return TrackerItem{TrackerWireItem: w, Stage: that stage}, nil. Not found: return TrackerItem{}, fmt.Errorf("...%q...: %w", w.State, ErrTrackerUnknownState). Apply works on one item only; it never defaults to ready and never filters or counts a list.

Tests: the duplicate-across-stages case and each Check fault; the State cases of the criteria; Apply of a full wire item (every optional field set) returns all fields unchanged with the stage; Apply of state "Ygg:Ready" with the map {"ready":["ygg:ready"]} returns the zero item and an error that errors.Is ErrTrackerUnknownState and contains Ygg:Ready.

## tracker-item-protocol-T005: tracker-stages.schema.json and schema.ValidateTrackerStages

- **Acceptance criteria:**
  - [ ] ValidateTrackerStages accepts {"triage":["open"],"ready":["ygg:ready"],"done":["closed:completed"],"dropped":["closed:not_planned"]} and {}.
  - [ ] ValidateTrackerStages refuses with a *ValidationError a key such as "blocked" or "Ready", a listed stage with [], a state "", a state twice under one stage, and a value that is not an array of strings.
  - [ ] Every map the schema refuses in the test is also refused by gungnir.TrackerStages.Check after decoding, and {"ready":["open"],"triage":["open"]}, which the schema accepts, is refused by Check.
  - [ ] go test ./... and go vet ./... pass, the existing schema tests unchanged.
- **Named test:** schema/tracker_stages_test.go: TestValidateTrackerStagesRefusesAnUnknownStage
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** tracker-item-protocol-T003, tracker-item-protocol-T004

### What the plan says

Add the stage map's JSON Schema. This touches schema/, which guardrails.yaml guards: the run stops for a person to approve it. Do not change any existing schema file or any existing test.

New file schema/tracker-stages.schema.json, $schema https://json-schema.org/draft/2020-12/schema, $id <https://github.com/ouroboric-dev/gungnir/schema/tracker-stages.schema.json>, title ygg.tracker-stages/v1, and a plain-words description (the stage map: for each stage, the tracker states that belong to it; the first is the one a move sets). Shared keywords only. Shape: an object with properties triage, ready, active, review, done and dropped, none required, additionalProperties false. Each is an array with minItems 1 and uniqueItems true of strings with minLength 1 (one $def for that array, referred to by each property).

Register it in schema/contract.go: ContractTrackerStages Contract = "ygg.tracker-stages/v1", in schemaNames and appended to Contracts(); not in agentOutputs.

In schema/tracker_item.go (from T003) add func ValidateTrackerStages(data []byte) error returning Validate(ContractTrackerStages, data): nil or a *ValidationError.

New test file schema/tracker_stages_test.go, written first, with the cases of the criteria. The schema cannot see a state under two stages; Check (T004) does, and the test shows both.

## tracker-item-protocol-T006: TrackerRequest, TrackerAnswer and TrackerError Go types

- **Acceptance criteria:**
  - [ ] TrackerProtocolVersion is the integer constant 1, and the five TrackerOp constants have the JSON values describe, get, list, report and create.
  - [ ] The seven TrackerErrorKind constants have the JSON values not_found, credential_refused, rate_limited, unreachable, unsupported, moved and invalid, and AllTrackerErrorKinds() returns them in that order.
  - [ ] A TrackerRequest and a TrackerAnswer for each operation, and an error answer, marshal to JSON that holds version 1, op and only the fields that operation names, and decode back equal with unknown fields refused.
  - [ ] A list answer with an empty, non-nil Items marshals "items":[]; a TrackerAnswer whose item carries "stage" fails to decode with unknown fields refused.
- **Named test:** tracker_protocol_test.go: TestTrackerAnswerWritesOnlyItsOperationsFields
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-item-protocol-T001

### What the plan says

Add the Go types of the tracker adapter protocol to package gungnir. They are not the agent adapters of schema.Adapters and package agent: do not use or change those, and name no new type Adapter. New file tracker_protocol.go, new test file tracker_protocol_test.go. Write the tests first.

- const TrackerProtocolVersion = 1.
- type TrackerOp string: TrackerOpDescribe "describe", TrackerOpGet "get", TrackerOpList "list", TrackerOpReport "report", TrackerOpCreate "create".
- type TrackerErrorKind string: TrackerErrorNotFound "not_found", TrackerErrorCredentialRefused "credential_refused", TrackerErrorRateLimited "rate_limited", TrackerErrorUnreachable "unreachable", TrackerErrorUnsupported "unsupported", TrackerErrorMoved "moved", TrackerErrorInvalid "invalid"; func AllTrackerErrorKinds() []TrackerErrorKind in that order.
- type TrackerError struct { Kind TrackerErrorKind `json:"kind"`; Message string `json:"message"`; State string `json:"state,omitempty"` }, with func (e *TrackerError) Error() string returning kind and message. State is the state the item is in now: required for moved, optional otherwise (the schema in T008 enforces it).
- type TrackerMove struct { To string `json:"to"`; Expected string `json:"expected"` }.
- type TrackerCan struct { Comment bool `json:"comment"`; Move bool `json:"move"`; Create bool `json:"create"` }.
- type TrackerRequest struct: `` Version int `json:"version"` ``, `` Op TrackerOp `json:"op"` ``, then the operation fields, each omitempty (strings, slices, pointers): key (get, report), states []string (list), id, comment, move *TrackerMove (report), id, title, body, state, labels, depends_on, type, parent (create). create's body is required on the wire even when empty: make it `` Body *string `json:"body,omitempty"` `` so an empty body is written as "".
- type TrackerAnswer struct: `` Version int `json:"version"` ``, `` Op TrackerOp `json:"op"` ``, `` Error *TrackerError `json:"error,omitempty"` ``, and the results, each omitted when unset: versions []int, tracker string, fields []string, can `*TrackerCan`, public string (yes, no or unknown) for describe; item `*TrackerWireItem` for get and create; items `` []TrackerWireItem `json:"items,omitzero"` `` for list, so a nil slice is left out and an empty one is written as [].

No Go validation of the protocol is asked for: the schemas of T007 and T008 check it. The item on the wire is TrackerWireItem (no stage).

Tests: one request and one answer for each operation and one error answer, marshalled and compared with the expected JSON text, then decoded with a json.Decoder with DisallowUnknownFields and compared with reflect.DeepEqual; the empty list answer; a get answer whose item carries "stage":"ready" fails to decode with unknown fields refused.

## tracker-item-protocol-T007: tracker-protocol.schema.json requests and schema.ValidateTrackerRequest

- **Acceptance criteria:**
  - [ ] ValidateTrackerRequest accepts {"version":1,"op":"describe"}, {"version":1,"op":"get","key":"B-525"}, {"version":1,"op":"list","states":["open","ygg:ready"]}, a report with id, key, comment and move {to, expected}, and a create with id, title, body "", state, labels, depends_on, type and parent.
  - [ ] For each of the five operations, a valid request without version, or with version 2, "1" or 1.5, is refused with a *ValidationError.
  - [ ] ValidateTrackerRequest refuses a field the operation does not name (such as key on describe), an unknown op, a get with key "", a list with states [] or a state twice, a report move with only to or only expected, and a create title "Add\nlogin".
  - [ ] A create request that carries a field stage, such as "stage":"ready", is refused.
  - [ ] go test ./... and go vet ./... pass, the existing schema tests unchanged.
- **Named test:** schema/tracker_protocol_test.go: TestValidateTrackerRequestRefusesAMissingVersion
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-item-protocol-T003, tracker-item-protocol-T006

### What the plan says

Add the tracker adapter protocol's schema, with its requests and the wire item. This touches schema/, which guardrails.yaml guards: the run stops for a person to approve it. Do not change any existing schema file or any existing test.

New file schema/tracker-protocol.schema.json, $schema https://json-schema.org/draft/2020-12/schema, $id <https://github.com/ouroboric-dev/gungnir/schema/tracker-protocol.schema.json>, title ygg.tracker-protocol/v1, and a plain-words description (the tracker adapter protocol, version 1: one request and one answer for each of describe, get, list, report and create). Shared keywords only; every object with properties sets additionalProperties false; every $def is referred to somewhere (TestSchemasDefineOnlyWhatTheyUse).

Top level: oneOf [{"$ref":"#/$defs/request"}] in this task (T008 adds the answer to the same oneOf).

$defs:

- version: an integer with const 1.
- request: oneOf the five request shapes below.
- request-describe: required version, op; op const describe; no other field.
- request-get: required version, op (const get), key (tracker-item text).
- request-list: required version, op (const list), states: an array of text, minItems 1, uniqueItems true.
- request-report: required version, op (const report), id (text), key (text), comment (text); optional move: an object with required to and expected (both text), no other field.
- request-create: required version, op (const create), id (text), title (tracker-item title), body (string, may be empty), state (text); optional labels and depends_on (tracker-item words), type and parent (strings).

Every request shape sets additionalProperties false and version {"$ref":"#/$defs/version"}. Use the shapes of tracker-item.schema.json by file name: "$ref":"tracker-item.schema.json#/$defs/text", #/$defs/title and #/$defs/words. No request carries a whole item, so the wire item's $def comes in T008 with the answers that use it.

Register it in schema/contract.go: ContractTrackerProtocol Contract = "ygg.tracker-protocol/v1", in schemaNames and appended to Contracts(); not in agentOutputs.

New file schema/tracker_protocol.go: func ValidateTrackerRequest(data []byte) error validates the document against tracker-protocol.schema.json#/$defs/request. Compile it once with sync.OnceValues around compile("tracker-protocol.schema.json#/$defs/request") (compile in schema.go compiles base + name, so a fragment works), and follow validateDoc in contract.go: a document that is not one JSON document, or that fails, gives &ValidationError{Contract: ContractTrackerProtocol, Errors: ...} (use pointers(ve) for a schema failure). Return a plain nil on success.

New test file schema/tracker_protocol_test.go, written first: the valid requests of the criteria; for each operation, the request without version and with 2, "1" and 1.5; the refusals of the criteria. Also marshal one gungnir.TrackerRequest of each operation (T006) and check ValidateTrackerRequest accepts it. Test also that a create request with a field stage is refused.

## tracker-item-protocol-T008: tracker-protocol.schema.json answers and errors, and schema.ValidateTrackerAnswer

- **Acceptance criteria:**
  - [ ] ValidateTrackerAnswer accepts a describe answer with versions [1], tracker "github", fields [], can {comment, move, create} and each of public "yes", "no" and "unknown"; it refuses public true, "true", "maybe" and a missing public.
  - [ ] For each of the five operations, a valid answer without version, or with version 2, "1" or 1.5, is refused; a get answer whose item carries "stage":"ready" is refused; a list answer with items [] is accepted; a list answer with both error and items is refused.
  - [ ] An error answer is accepted for each of the seven kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved (with state) and invalid; kind "timeout" or "moved_by_someone_else" is refused, a moved error without state is refused, and an error with message "" is refused.
  - [ ] A report answer with only version and op is accepted, and a report answer with any other field is refused; a create answer with the created item is accepted.
  - [ ] go test ./... and go vet ./... pass, the existing schema tests unchanged.
- **Named test:** schema/tracker_protocol_test.go: TestValidateTrackerAnswerAcceptsOnlyTheSevenErrorKinds
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-item-protocol-T007

### What the plan says

Add the answers, the wire item and the errors to schema/tracker-protocol.schema.json (from T007). This touches schema/, which guardrails.yaml guards: the run stops for a person to approve it. Keep the shared keywords only, additionalProperties false on every object with properties, and every $def referred to.

Add to the top-level oneOf {"$ref":"#/$defs/answer"}. Add $defs:

- item, the wire item: an object with required ref, key, title, body, state and optional url, parent, depends_on, priority, labels, type, approved, and no other field, so stage is refused. Refer to tracker-item.schema.json by file name: #/$defs/text for ref, key and state, #/$defs/title, #/$defs/words for depends_on and labels, #/$defs/approved; body, url, parent, priority and type are strings.
- answer: oneOf the six shapes below. Each sets additionalProperties false, so an answer has either error or its result, never both.
- answer-describe: required version, op (const describe), versions (array of integers, minimum 1, minItems 1, uniqueItems true), tracker (text), fields (array, uniqueItems true, items enum url, parent, depends_on, priority, labels, type, approved; may be empty), can (object with required booleans comment, move, create, no other field), public (enum yes, no, unknown).
- answer-get: required version, op (const get), item ($defs/item).
- answer-list: required version, op (const list), items (array of $defs/item, may be empty).
- answer-report: required version, op (const report); no other field.
- answer-create: required version, op (const create), item ($defs/item).
- answer-failed: required version, op (enum describe, get, list, report, create), error ($defs/error); no other field.
- error: an object with required kind (enum not_found, credential_refused, rate_limited, unreachable, unsupported, moved, invalid) and message (text), optional state (text), no other field; plus if {properties: {kind: {const: moved}}, required: [kind]} then {required: [state]}. Do not put type object on the if and then nodes.

In schema/tracker_protocol.go add func ValidateTrackerAnswer(data []byte) error, built like ValidateTrackerRequest against tracker-protocol.schema.json#/$defs/answer, returning nil or a *ValidationError with Contract ContractTrackerProtocol.

Tests in schema/tracker_protocol_test.go, written first: the describe answers of the criteria; for each operation, a valid answer without version and with 2, "1" and 1.5; the get answer with a stage on its item; the empty list; error with items; each of the seven kinds accepted (moved with state "closed"), the two unknown kinds, moved without state, an empty message; the report and create answers. Also marshal one gungnir.TrackerAnswer of each operation and one error answer (T006) and check ValidateTrackerAnswer accepts them.

## tracker-item-protocol-T009: The architecture page names the tracker item, protocol and stage map

- **Acceptance criteria:**
  - [ ] docs/architecture.md has a new Responsibilities bullet directly after the bullet that begins 'Defines `Tracker`, and the `Board`, `Card` and `Column`', and that bullet is unchanged word for word.
  - [ ] The new bullet names `TrackerItem`, `tracker-item.schema.json`, the revision, `TrackerRequest`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, version 1, the five operations, the seven error kinds, `TrackerStages`, `tracker-stages.schema.json`, `Apply` and `State`, and says these are not the agent adapters of `schema.Adapters` and package `agent`.
  - [ ] A new test in docs_test.go fails before the bullet is written and passes after; the existing docs tests pass unchanged.
- **Named test:** docs_test.go: TestTheArchitecturePageNamesTheTrackerItemAndProtocol
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** tracker-item-protocol-T002, tracker-item-protocol-T005, tracker-item-protocol-T008

### What the plan says

Add one bullet to docs/architecture.md, section Responsibilities, right after the existing bullet 'Defines `Tracker`, and the `Board`, `Card` and `Column` it returns: ...'. Do not change that bullet or any other line.

The bullet says, in the page's style (short sentences, names in backticks): Gungnir defines the tracker work item (`TrackerItem`, `tracker-item.schema.json`, `ygg.tracker-item/v1`) and its revision (`TrackerRevision`: sha256: and the hex SHA-256 of the title, one NUL byte and the body); the tracker adapter protocol (`TrackerRequest`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, `ygg.tracker-protocol/v1`), version 1 (`TrackerProtocolVersion`), with the operations describe, get, list, report and create and the seven error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved and invalid; an item on the wire (`TrackerWireItem`) has no stage; and the stage map (`TrackerStages`, `tracker-stages.schema.json`, `ygg.tracker-stages/v1`) with `Check`, `State` and `Apply`, where a state the map does not name is an error (`ErrTrackerUnknownState`). It says these are not the agent adapters of `schema.Adapters` and package `agent`. `ValidateTrackerItem`, `ValidateTrackerRequest`, `ValidateTrackerAnswer` and `ValidateTrackerStages` check the schemas.

Write the test first, in docs_test.go, following TestTheArchitecturePageNamesTheTrackerAndTheBoard: TestTheArchitecturePageNamesTheTrackerItemAndProtocol reads docs/architecture.md and fails for each of `TrackerItem`, `tracker-item.schema.json`, `TrackerRequest`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, `TrackerStages`, `tracker-stages.schema.json`, `Apply`, `schema.Adapters` and credential_refused that it does not contain. It also checks that the Tracker bullet's two lines are present unchanged and that the new bullet comes after them.

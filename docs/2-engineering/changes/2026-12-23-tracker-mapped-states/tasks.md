---
title: "Tracker requests say which state words the project maps tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## tracker-mapped-states-T001: A tracker request may carry mapped_states, and request definitions accept unnamed fields

- **Acceptance criteria:**
  - [ ] `json.Marshal(TrackerRequest{Version: 1, Op: TrackerOpDescribe, MappedStates: []string{"open", "ygg:ready"}})` writes `{"version":1,"op":"describe","mapped_states":["open","ygg:ready"]}`, which decodes strictly back to the same value; every existing case of `TestTrackerRequestWritesOnlyItsOperationsFields` writes what it writes today.
  - [ ] `ValidateTrackerRequest` accepts a request of each of the six operations that carries `mapped_states`, and accepts `{"version":1,"op":"get","key":"K-1","future":{"x":1}}`; it refuses an empty `mapped_states`, a word twice, an empty word and a non-array with a `*ValidationError` of `ygg.tracker-protocol/v1`.
  - [ ] `ValidateTrackerAnswer` refuses `{"version":1,"op":"delete","mapped_states":["open"]}` and `{"version":1,"op":"update","future":1}`, and every existing answer test passes unchanged.
  - [ ] Validated against the root of `tracker-protocol.schema.json`, each valid request of `trackerRequests` and each valid answer of `trackerAnswers`, the describe answer included, is accepted.
  - [ ] `TrackerProtocolVersion` is still 1 and `go test -race ./...` passes.
- **Named test:** schema/tracker_protocol_test.go: TestValidateTrackerRequestAcceptsMappedStates
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** nothing

### What the plan says

Write the tests first. They fail on the parent commit because a request cannot carry `mapped_states`.

```text
    ## Go type: `tracker_protocol.go`
```

- Add to `TrackerRequest` the field `MappedStates []string` with the tag `json:"mapped_states,omitempty"`, just before `Target`, with the line comment `// every operation, optional`.
- Replace the comment of `TrackerRequest` (today `// TrackerRequest is a request to a tracker adapter; each operation names its own fields.`) with one that says four things: (1) each operation names its own fields; (2) every operation may carry `mapped_states`: every state word of every stage of the project's stage map, each once. It only tells the adapter which words are states, so that the adapter can tell a state from another word of the tracker, such as a GitHub label. It never says which stage a word belongs to: ygg alone applies the map; (3) an adapter ignores a request field that it does not know; (4) a future request field that an adapter must not ignore needs a new protocol version; it is never added to version 1.
- Do not change `TrackerProtocolVersion` (1), `TrackerAnswer`, `TrackerWireItem`, `TrackerTarget`, `TrackerCan` or the error kinds.
- In `tracker_protocol_test.go`, add a case to `TestTrackerRequestWritesOnlyItsOperationsFields` (or a new test `TestTrackerRequestWritesMappedStates`): `TrackerRequest{Version: 1, Op: TrackerOpDescribe, MappedStates: []string{"open", "ygg:ready"}}` writes `{"version":1,"op":"describe","mapped_states":["open","ygg:ready"]}` and decodes back with `decodeStrict` to the same value. Leave every existing case as it is: `TrackerRequest{Version: 1, Op: TrackerOpDescribe}` still writes `{"version":1,"op":"describe"}`.

```text
    ## Schema: `schema/tracker-protocol.schema.json` (guarded: the run stops for a person to approve)
```

- Add `$defs/mapped-states`: `{"type": "array", "items": {"$ref": "tracker-item.schema.json#/$defs/text"}, "minItems": 1, "uniqueItems": true}`, with a `description` that says: every state word of every stage of the project's stage map, each once; it tells an adapter which words are states and never which stage a word belongs to.
- In each of `request-describe`, `request-get`, `request-list`, `request-add`, `request-update` and `request-delete`: add the property `"mapped_states": {"$ref": "#/$defs/mapped-states"}` (not required), and remove `"additionalProperties": false`. Keep every other property, `required`, and the `not`/`if`/`then`/`else`/`oneOf` of `request-update` as they are.
- Keep `"additionalProperties": false` on `target`, `item`, `error`, `can` and every `answer-*` definition.
- At the root, change `"oneOf": [{"$ref": "#/$defs/request"}, {"$ref": "#/$defs/answer"}]` to `"anyOf"` with the same two refs. Reason: an open `request-describe` now also matches a valid describe answer, and a root `oneOf` would refuse that answer.
- `schema/tracker_protocol.go` does not change: `ValidateTrackerRequest` compiles `#/$defs/request` and `ValidateTrackerAnswer` compiles `#/$defs/answer`.

```text
    ## Schema tests: `schema/tracker_protocol_test.go`
```

- New `TestValidateTrackerRequestAcceptsMappedStates`: `ValidateTrackerRequest` returns nil for each of: `{"version":1,"op":"describe","mapped_states":["open","closed:completed"]}`; `{"version":1,"op":"get","key":"K-1","mapped_states":["open"]}`; `{"version":1,"op":"list","states":["open"],"mapped_states":["open","ygg:ready"]}`; `{"version":1,"op":"add","id":"a1","title":"T","body":"","state":"open","mapped_states":["open"]}`; `{"version":1,"op":"update","key":"K-1","state":"ygg:ready","mapped_states":["open","ygg:ready"]}`; `{"version":1,"op":"delete","key":"K-1","mapped_states":["open"]}`. The same test marshals each request of `TestValidateTrackerRequestAcceptsWhatTheGoTypeWrites` with `MappedStates: []string{"open", "ygg:ready"}` set and checks that `ValidateTrackerRequest` accepts it. It fails on the parent commit: the Go field does not exist and the schema refuses the field.
- New `TestValidateTrackerRequestRefusesBadMappedStates`: each of these is refused with `isValidation(err)` true: `{"version":1,"op":"describe","mapped_states":[]}`; `{"version":1,"op":"get","key":"K-1","mapped_states":["open","open"]}`; `{"version":1,"op":"get","key":"K-1","mapped_states":[""]}`; `{"version":1,"op":"get","key":"K-1","mapped_states":"open"}`.
- New `TestValidateTrackerRequestAcceptsUnnamedFields`: nil for `{"version":1,"op":"get","key":"K-1","future":{"x":1}}`, `{"version":1,"op":"describe","key":"B-1"}`, `{"version":1,"op":"add","id":"a1","title":"T","body":"","state":"open","stage":"ready"}` and `{"version":1,"op":"delete","key":"K-1","state":"done"}`.
- In `TestValidateTrackerRequestRefusesBadRequests`, remove only the three entries "extra field on describe", "add with stage" and "delete with state" (they move to the test above as accepted). Every other entry stays refused. `TestValidateTrackerRequestChecksUpdate`, `TestValidateTrackerRequestRefusesAMissingVersion` and `TestValidateTrackerRequestRefusesABadTarget` stay unchanged and pass.
- New `TestValidateTrackerAnswerRefusesUnnamedFields`: `ValidateTrackerAnswer` refuses `{"version":1,"op":"delete","mapped_states":["open"]}` and `{"version":1,"op":"update","future":1}`. The existing refusal of a get answer whose item carries `"stage":"ready"` stays.
- New `TestTrackerProtocolRootAcceptsEachDocument`: compile the whole file (use `compile("tracker-protocol.schema.json")`, the helper `tracker_protocol.go` already uses) and validate, with `jsonschema.UnmarshalJSON`, each document of `trackerRequests` and `trackerAnswers` with `VER` replaced by `1`. Each is accepted, the describe answer included.

```text
    ## Docs: `docs/architecture.md`, §Responsibilities, the tracker adapter protocol paragraph
```

After the sentence that ends `a credential is never part of a request.`, add: every request may carry an optional `mapped_states` (`TrackerRequest.MappedStates`), every state word of every stage of the project's stage map, each once, non-empty when present; it tells an adapter which words are states and never which stage a word belongs to, since ygg alone applies the map. An adapter ignores a request field it does not know, and the request definitions of `tracker-protocol.schema.json` accept a field they do not name, while the answer definitions refuse one. A future request field that must not be ignored needs a new protocol version.

Run `go test -race ./...` and `go vet ./...`; both pass.

## tracker-mapped-states-T002: The conformance suite sends mapped_states on every request

- **Acceptance criteria:**
  - [ ] Against the sample adapter, every request `Check` sends, describe included, carries a non-empty `mapped_states` with no word twice, holding all six of `Triage`, `Ready`, `Doing`, `Review`, `Done` and `Dropped`, and each passes `schema.ValidateTrackerRequest`.
  - [ ] The describe case seeds one item of each of the six stages and still ends `Passed` against the sample adapter; `TestCheckSampleAdapterPasses` still holds.
  - [ ] An adapter run with `-own-request` (a request type of its own without `mapped_states`, decoded without refusing unknown fields) ends `describe`, `required-fields` and `read-after-write` `Passed`, and its get answer for a seeded key holds that item.
  - [ ] The `Setup` interface keeps exactly `Seed`, `Inspect`, `Fault` and `Cleanup`, and its comment says Seed has to manage every one of the six stages.
- **Named test:** trackertest/trackertest_test.go: TestEveryRequestCarriesMappedStates
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-mapped-states-T001

### What the plan says

`gungnir.TrackerRequest` now has `MappedStates []string` (JSON `mapped_states`, left out when empty). Make the suite in package `trackertest` put it on every request. Write the tests first.

```text
    ## Behaviour
```

- In `trackertest/run.go`, add to `state` a field `mapped []string`: every distinct word of every `Seeded.States` that Seed returned so far in this run of `Check` or `Run`, in the order first seen. Add a method (for example `func (st *state) addMapped(words []string)`) that appends each word not yet held; an empty word is not added.
- In `runOne` (`trackertest/run.go`), set `req.MappedStates` to a copy of `st.mapped` before `json.Marshal`, next to where `req.Version` is set. When `st.mapped` is empty, the field stays nil and is left out.
- In `trackertest/check.go`, `(*env).withTracker`: after a successful `e.cfg.Setup.Seed`, call `e.st.addMapped(seeded.States)` before `fn(seeded)`. So the words of a case's seed are in place before the case sends its first request. Every case seeds through `withTracker`, so no case file changes for this.
- In `caseDescribe` (`trackertest/check.go`), seed one item of each of the six stages instead of `SeedRequest{}`: `gungnir.TrackerStageTriage`, `TrackerStageReady`, `TrackerStageActive`, `TrackerStageReview`, `TrackerStageDone`, `TrackerStageDropped`, each with a title such as `describe <stage>` and body `body`. The rest of the case is unchanged. A failed seed still ends the case `Failed` with `seed: ...`.
- In `trackertest/types.go`, extend the comment of `Setup`: Seed has to manage every one of the six stages (triage, ready, active, review, done and dropped), because the describe case seeds one item of each, and the suite sends every state word Seed returned, each once, as `mapped_states` on every request. This asks it of the suite's setup only: a real project may leave a stage out of its map. Do not change the methods of `Setup`.
- Do not rename, reorder or change the meaning of any case.

```text
    ## Test adapter: `trackertest/testdata/adapter/main.go`
```

- New flag `-record <path>`: before answering, the adapter appends the raw bytes it read from standard input, trimmed, as one line, to that file (create it if missing, mode 0600). Read standard input whole first (`io.ReadAll`), then decode from those bytes, so the recorded line is exactly what the suite sent.
- New flag `-own-request`: the adapter decodes each request into a type of its own declared in `main.go` (for example `ownRequest`) that has every field of `gungnir.TrackerRequest` except `MappedStates`, with the same JSON tags, using `json.Unmarshal` (which does not refuse unknown fields). It copies the fields into a `gungnir.TrackerRequest` and goes on as today. Without the flag, behaviour is unchanged.

```text
    ## Tests: `trackertest/trackertest_test.go`
```

- `TestEveryRequestCarriesMappedStates`: run `Check` with `cfgFor(10*time.Second, "-record="+path)` where `path` is under `t.TempDir()`. Read the file; there is at least one line, and the first line is a describe request. For each line: unmarshal into a struct with `` MappedStates []string `json:"mapped_states"` ``; it is non-empty, no word twice, and holds all of `Triage`, `Ready`, `Doing`, `Review`, `Done`, `Dropped`; and `schema.ValidateTrackerRequest(line)` returns nil. Fails on the parent commit: no request carries `mapped_states`.
- `TestAdapterThatDoesNotKnowMappedStates`: run `Check` with `cfgFor(10*time.Second, "-own-request")`; the cases `describe`, `required-fields` and `read-after-write` end `Passed`.
- `TestCheckSampleAdapterPasses` stays as it is and passes.

Run `go test -race ./...` and `go vet ./...`; both pass.

## tracker-mapped-states-T003: The unmapped-label case, with an optional LabelSetup

- **Acceptance criteria:**
  - [ ] `TestCheckSampleAdapterPasses` lists `unmapped-label` between `read-after-write` and `credential-not-in-output`, and every case, `unmapped-label` included, ends `Passed`.
  - [ ] `Check` with a setup that implements only `Setup` reports `unmapped-label` as `Skipped` with a reason that names `LabelSetup`, and no case that was `Passed` before is `Failed`.
  - [ ] When `Label` returns an error that `errors.Is(err, ErrUnsupported)` holds for, `unmapped-label` ends `Skipped`; another error ends it `Failed` with a reason that starts `label:`.
  - [ ] When the adapter answers the labelled item's get with a state other than `Seeded.States[0]`, `unmapped-label` ends `Failed` with a reason that starts `get:`.
- **Named test:** trackertest/trackertest_test.go: TestUnmappedLabel
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-mapped-states-T002

### What the plan says

The suite now sends `mapped_states` (the setup's state words) on every request. Add a case that puts a word that is not a state on an item and checks that the adapter still answers its state right. Write the tests first.

```text
    ## `trackertest/types.go`
```

- New interface, beside `Setup` (do not change `Setup`):

```go
// LabelSetup is a Setup that can also put a word on an item that is not a state. A Setup may implement it; the case
// unmapped-label is skipped when it does not.
type LabelSetup interface {
	// Label puts word on the item key as a label (or the tracker's like word) that is not a state, until Cleanup.
	// It may return ErrUnsupported.
	Label(ctx context.Context, key string, word string) error
}
```

- Update the comment of `ErrUnsupported` so it also names `Label`.

```text
    ## New case: `trackertest/cases_label.go` (new file)
```

- `caseUnmappedLabel(ctx context.Context, e *env) outcome`. Add `{"unmapped-label", caseUnmappedLabel}` to `cases` in `trackertest/check.go`, right after `read-after-write` and before `credential-not-in-output`.
- It seeds `SeedRequest{Items: []SeedItem{readyItem}}` through `e.withTracker`. With no key or no state seeded: `fail("seed: no item seeded")`.
- If `e.cfg.Setup` does not implement `LabelSetup` (type assertion): `skip("the setup cannot put a label that is not a state (no LabelSetup)")`.
- Call `Label(ctx, s.Keys[0], "trackertest-not-a-state")`. If `errors.Is(err, ErrUnsupported)`: `skip("the setup cannot put a label that is not a state (Label: unsupported)")`. Another error: `fail("label: %v", err)`.
- Send `get` of `s.Keys[0]`, then `list` with `States: []string{s.States[0]}`, both with `Target: s.Target` and the token `s.Token`, through `runOne` (which adds `mapped_states`). A `runOne` error ends `Failed` with that error.
- Get: an answer error gives `fail("get: error %s", kind)`; no item gives `fail("get: the answer has no item")`; another key gives `fail("get: answered key %s, want %s", ...)`; another state gives `fail("get: state %s, want %s", got, s.States[0])` (for example `get: state trackertest-not-a-state, want Ready`).
- List: an answer error gives `fail("list: error %s", kind)`; when no item has the key, `fail("list: %s missing from state %s", key, s.States[0])`.
- Otherwise `pass()`. The case never ends `Passed` when the setup cannot provoke it.

```text
    ## Sample setup and tracker (test files)
```

- `trackertest/sampletracker_test.go`: give `sampleItem` a field `` Labels []string `json:"labels,omitempty"` `` and add `func (t *sampleTracker) label(key, word string) bool` that appends `word` to the item's labels under `t.mu`, and returns false when no item has the key. The item's `State` does not change.
- `trackertest/trackertest_test.go`: `func (s *sampleSetup) Label(_ context.Context, key, word string) error`: an error when no tracker is seeded or no item has the key; else nil.
- `unsupportedSetup`, `noURLSetup`, `wipeSetup` and `findingSetup` embed the sample setup and so implement `LabelSetup`; leave them so.

```text
    ## Tests: `trackertest/trackertest_test.go`
```

- `TestUnmappedLabel`, with subtests:
  - `passes`: `caseOf(t, cfgFor(10*time.Second), "unmapped-label")` is `Passed`.
  - `no LabelSetup`: a setup type that holds a `*sampleSetup` in a named field (not embedded) and forwards only `Seed`, `Inspect`, `Fault` and `Cleanup`. `Check` holds a case `unmapped-label` with status `Skipped` and a reason that contains `LabelSetup`. Every case that `TestCheckSampleAdapterPasses` sees `Passed` is not `Failed` here.
  - `unsupported`: a setup whose `Label` returns `fmt.Errorf("x: %w", ErrUnsupported)`: `Skipped`.
  - `label error`: a setup whose `Label` returns `errors.New("boom")`: `Failed` with a reason that starts `label:`.
  - `wrong state`: a setup whose `Label` also moves the item's state to the word (through the sample tracker), so the adapter answers state `trackertest-not-a-state`: `Failed` with a reason that starts `get:`.
- In `TestCheckSampleAdapterPasses`, add `"unmapped-label"` to `want` between `"read-after-write"` and `"credential-not-in-output"`.

```text
    ## Docs: `docs/architecture.md`, §Responsibilities, the tracker adapter suite paragraph
```

Replace `hostile-body, read-after-write, credential-not-in-output and abilities.` with: ` hostile-body, read-after-write, unmapped-label, credential-not-in-output and abilities. Every request the suite sends carries `mapped_states` : each state word the setup returned in `Seeded.States` during the run, once; the describe case seeds one item of each stage. A setup may also implement `LabelSetup` ( `Label` , which may answer `ErrUnsupported` ) to put a word that is not a state on an item; without it, `unmapped-label` is `Skipped`.`

Run `go test -race ./...` and `go vet ./...`; both pass.

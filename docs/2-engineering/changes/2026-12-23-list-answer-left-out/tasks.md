---
title: "A list answer can say how many items were left out tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## list-answer-left-out-T001: A successful list answer carries an optional left_out count in the schema and in TrackerAnswer

- **Acceptance criteria:**
  - [ ] `ValidateTrackerAnswer` returns nil for `{"version":1,"op":"list","items":[],"left_out":2}`, for the same answer with `left_out` 0, and for a list answer without `left_out`.
  - [ ] `ValidateTrackerAnswer` returns a `*ValidationError` for a list answer whose `left_out` is -1, 1.5 or "2", and for a describe, get, add, update, delete or failed list answer that carries `left_out`.
  - [ ] `json.Marshal` of `TrackerAnswer{Version: 1, Op: TrackerOpList, Items: []TrackerWireItem{}, LeftOut: 3}` is `{"version":1,"op":"list","items":[],"left_out":3}` and passes `ValidateTrackerAnswer`; with LeftOut 0 it is `{"version":1,"op":"list","items":[]}`.
  - [ ] `TrackerProtocolVersion` is still 1, the schema title is still `ygg.tracker-protocol/v1`, and `go test ./...` passes.
- **Named test:** schema/tracker_protocol_test.go TestValidateTrackerAnswerAcceptsLeftOut
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Let a successful `list` answer of the tracker adapter protocol (`ygg.tracker-protocol/v1`) carry an optional `left_out`: the number of items the adapter holds and could not give. The protocol version stays 1. Change three files and two test files, all in this leaf.

1. `schema/tracker-protocol.schema.json`, `$defs/answer-list`: add one property, `"left_out": {"type": "integer", "minimum": 0}`. Keep `additionalProperties: false` and `required: ["version", "op", "items"]`. Do not touch `answer-describe`, `answer-get`, `answer-add`, `answer-update`, `answer-delete` or `answer-failed`: each already sets `additionalProperties: false`, so they keep refusing `left_out`. The schema's `title` stays `ygg.tracker-protocol/v1`, and `$defs/version` stays the constant 1. This file is under `schema/**`, which `guardrails.yaml` guards: the run stops there for a person to approve. That is expected; do not edit `guardrails.yaml`.

2. `tracker_protocol.go`, `type TrackerAnswer`: add, after `Items`, the field `LeftOut int` with the tag `json:"left_out,omitempty"` and the comment `// list: the items the adapter holds and could not give`. Change no other field or tag. `TrackerProtocolVersion` stays 1. With `omitempty`, a 0 writes no key, so every answer written today is written byte for byte as before.

3. `docs/architecture.md`, the list item that defines the tracker work item and the tracker adapter protocol: just before the sentence `An item on the wire (`TrackerWireItem`) has no stage.`, insert: ` A successful `list` answer may carry an optional `left_out` ( `TrackerAnswer.LeftOut`), a whole number of 0 or more: the number of items the adapter holds and could not give. No other answer takes it, a failed answer included, and the Go type leaves it out when it is 0.` Keep the rest of the item as it is.

Tests, written first:

- `schema/tracker_protocol_test.go`, new `TestValidateTrackerAnswerAcceptsLeftOut`: `ValidateTrackerAnswer` returns nil for `{"version":1,"op":"list","items":[],"left_out":2}` and for `{"version":1,"op":"list","items":[],"left_out":0}`. The existing check of `{"version":1,"op":"list","items":[]}` stays. On the parent commit the test fails: the schema refuses the unknown field `left_out`.
- Same file, new `TestValidateTrackerAnswerRefusesBadLeftOut`: a `list` answer with `left_out` -1, 1.5 or "2" gives an error for which `isValidation` is true.
- Same file, new `TestValidateTrackerAnswerRefusesLeftOutOutsideList`: `isValidation` is true for each of: the valid describe answer of `trackerAnswers` with `"left_out":1` added; the valid get answer with `"left_out":0` added; the valid add answer with `"left_out":1` added; `{"version":1,"op":"update","left_out":1}`; `{"version":1,"op":"delete","left_out":1}`; `{"version":1,"op":"list","error":{"kind":"unreachable","message":"down"},"left_out":1}`. The same answers without `left_out` pass.
- Same file, new `TestValidateTrackerAnswerAcceptsWhatTheGoTypeWritesForLeftOut`: `json.Marshal(gungnir.TrackerAnswer{Version: 1, Op: gungnir.TrackerOpList, Items: []gungnir.TrackerWireItem{}, LeftOut: 3})` is exactly `{"version":1,"op":"list","items":[],"left_out":3}`, and `ValidateTrackerAnswer` returns nil for those bytes.
- `tracker_protocol_test.go`, `TestTrackerAnswerWritesOnlyItsOperationsFields`: add a case `list left_out` for `TrackerAnswer{Version: 1, Op: TrackerOpList, Items: []TrackerWireItem{}, LeftOut: 3}`, written as `{"version":1,"op":"list","items":[],"left_out":3}`. The `list empty` case (LeftOut 0) stays `{"version":1,"op":"list","items":[]}`. Add a check that unmarshalling `{"version":1,"op":"list","items":[],"left_out":2}` into a `TrackerAnswer` gives `LeftOut` 2.

Limits: do not change `trackertest` or its sample adapter. Add no dependency to `go.mod`. Every existing test passes under `go test ./...`.

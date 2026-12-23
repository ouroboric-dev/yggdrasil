---
title: "A list answer can say how many items were left out delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in engine/gungnir schema/tracker-protocol.schema.json, $defs/answer-list
  - Will read: The `answer-list` definition keeps `additionalProperties: false` and still requires `version`, `op` and `items`. It adds one optional property, `left_out`: `{"type": "integer", "minimum": 0}`, the number of items the adapter holds and could not give. `ValidateTrackerAnswer` returns nil for `{"version":1,"op":"list","items":[],"left_out":2}`, for `{"version":1,"op":"list","items":[],"left_out":0}` and, as today, for `{"version":1,"op":"list","items":[]}`. It returns a `*schema.ValidationError` for a `list` answer whose `left_out` is -1, 1.5 or "2". The schema's `title` stays `ygg.tracker-protocol/v1`, and `version` stays the constant 1.
  - Reads now: "answer-list": {

    ```text
      "type": "object",
      "additionalProperties": false,
      "required": ["version", "op", "items"],
      "properties": {
        "version": {"$ref": "#/$defs/version"},
        "op": {"const": "list"},
        "items": {"type": "array", "items": {"$ref": "#/$defs/item"}}
      }
    }
    ```

- **R2** (added), in engine/gungnir schema/tracker-protocol.schema.json, $defs/answer-describe, answer-get, answer-add, answer-update, answer-delete and answer-failed
  - Will read: Only a successful `list` answer takes `left_out`. The definitions `answer-describe`, `answer-get`, `answer-add`, `answer-update`, `answer-delete` and `answer-failed` stay unchanged, with `additionalProperties: false`. So `ValidateTrackerAnswer` returns a `*schema.ValidationError` for each of these answers when it carries `left_out`: a valid describe answer with `"left_out":1` added; a valid get answer with `"left_out":0` added; a valid add answer with `"left_out":1` added; `{"version":1,"op":"update","left_out":1}`; `{"version":1,"op":"delete","left_out":1}`; and the failed list answer `{"version":1,"op":"list","error":{"kind":"unreachable","message":"down"},"left_out":1}`. The same answers without `left_out` still pass.
- **R3** (modified), in engine/gungnir tracker_protocol.go, type TrackerAnswer
  - Will read: `TrackerAnswer` gains one field, `LeftOut int` with the tag `json:"left_out,omitempty"` and the comment `// list: the items the adapter holds and could not give`. Every other field and tag stays as it is, and `TrackerProtocolVersion` stays 1. When `LeftOut` is 0, `json.Marshal` writes no `left_out` key, so every answer written today is written byte for byte as before; `TrackerAnswer{Version: 1, Op: TrackerOpList, Items: []TrackerWireItem{}}` is still `{"version":1,"op":"list","items":[]}`. `TrackerAnswer{Version: 1, Op: TrackerOpList, Items: []TrackerWireItem{}, LeftOut: 3}` is written as `{"version":1,"op":"list","items":[],"left_out":3}`, and `schema.ValidateTrackerAnswer` returns nil for those bytes. Unmarshalling `{"version":1,"op":"list","items":[],"left_out":2}` into a `TrackerAnswer` gives `LeftOut` 2.
  - Reads now: // TrackerAnswer is a tracker adapter's answer; each operation names its own fields.
    type TrackerAnswer struct {

    ```text
    Version  int               `json:"version"`
    Op       TrackerOp         `json:"op"`
    Error    *TrackerError     `json:"error,omitempty"`
    Versions []int             `json:"versions,omitempty"` // describe
    Tracker  string            `json:"tracker,omitempty"`
    Fields   []string          `json:"fields,omitempty"`
    Can      *TrackerCan       `json:"can,omitempty"`
    Public   string            `json:"public,omitempty"` // yes, no or unknown
    Item     *TrackerWireItem  `json:"item,omitempty"`   // get, add
    Items    []TrackerWireItem `json:"items,omitzero"`   // list: nil is left out, empty is written as []
    ```

    }
- **R4** (modified), in engine/gungnir docs/architecture.md, the list item that defines the tracker work item and the tracker adapter protocol
  - Will read: - Defines the tracker work item (`TrackerItem`, `tracker-item.schema.json`, `ygg.tracker-item/v1`) and its revision
      (`TrackerRevision`: `sha256:` and the hex SHA-256 of the title, one NUL byte and the body). Defines the tracker adapter
      protocol (`TrackerRequest`, `TrackerTarget`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, `ygg.tracker-protocol/v1`),
      version 1 (`TrackerProtocolVersion`), with the six operations describe, get, list, add, update and delete, and the nine
      error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved, invalid, unknown_state and
      transition_refused. Every request may
      carry an optional `target` (`TrackerTarget`): the optional `scope` (the board, repository or path in the tracker) and
      `url` (the tracker's URL), as the operator's config names them, and nothing else; a credential is never part of a
      request. A successful `list` answer may carry an optional `left_out` (`TrackerAnswer.LeftOut`), a whole number of 0 or more: the number of items the adapter holds and could not give. No other answer takes it, a failed answer included, and the Go type leaves it out when it is 0. An item on the wire (`TrackerWireItem`) has no stage. Defines the stage map (`TrackerStages`, `tracker-stages.schema.json`,
      `ygg.tracker-stages/v1`) with `Check`, `State` and `Apply`; a state the map does not name is an error
      (`ErrTrackerUnknownState`). `ValidateTrackerItem`, `ValidateTrackerRequest`, `ValidateTrackerAnswer` and
  - Reads now: - Defines the tracker work item (`TrackerItem`, `tracker-item.schema.json`, `ygg.tracker-item/v1`) and its revision
      (`TrackerRevision`: `sha256:` and the hex SHA-256 of the title, one NUL byte and the body). Defines the tracker adapter
      protocol (`TrackerRequest`, `TrackerTarget`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, `ygg.tracker-protocol/v1`),
      version 1 (`TrackerProtocolVersion`), with the six operations describe, get, list, add, update and delete, and the nine
      error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved, invalid, unknown_state and
      transition_refused. Every request may
      carry an optional `target` (`TrackerTarget`): the optional `scope` (the board, repository or path in the tracker) and
      `url` (the tracker's URL), as the operator's config names them, and nothing else; a credential is never part of a
      request. An item on the wire (`TrackerWireItem`) has no stage. Defines the stage map (`TrackerStages`, `tracker-stages.schema.json`,
      `ygg.tracker-stages/v1`) with `Check`, `State` and `Apply`; a state the map does not name is an error
      (`ErrTrackerUnknownState`). `ValidateTrackerItem`, `ValidateTrackerRequest`, `ValidateTrackerAnswer` and
- **R5** (added), in engine/gungnir schema/tracker_protocol_test.go and tracker_protocol_test.go
  - Will read: The leaf's tests cover the change. A new schema test asserts that `ValidateTrackerAnswer` returns nil for `{"version":1,"op":"list","items":[],"left_out":2}`; on the parent commit it fails, because the schema refuses the unknown field `left_out`. Schema tests cover each value and each answer that R1 and R2 name. A Go test asserts the JSON that R3 gives for `LeftOut` 3 and 0, and that the count-3 answer passes `ValidateTrackerAnswer`. Every existing test of the leaf still passes under `go test ./...`. The tracker adapter suite `trackertest` and its sample adapter keep their cases and behaviour, and `go.mod` gains no dependency.

## Leaves

The leaves the change touches:

- engine/gungnir

## Notes

- R2 refuses `left_out` on a failed answer because of the owner's decision q1: only a successful list answer carries it.
- R3 leaves `left_out` out when it is 0 (`omitempty`) because of decision q2 (agent's call). The schema still accepts a 0 that an adapter writes itself (R1).
- `ygg backlog list` (odin) does not show the count in this change, because of decision q3 (B-565). No other leaf changes.
- No new case in trackertest, because of decision q4 (agent's call).
- R2 needs no edit to the other answer definitions. Each already sets `additionalProperties: false`, so adding `left_out` to `answer-list` alone refuses it everywhere else.
- `schema/tracker-protocol.schema.json` is under `schema/**`, which the leaf's `guardrails.yaml` guards. The run is expected to stop there until a person approves it.
- The leaf's AGENTS.md says a change here comes with a PR in each affected component. The field is optional and no adapter exists yet, so no other component has to change now.
- The design document docs/1-product/design/2026-12-22-tracker-adapters-design.md lies outside the leaf and is not changed.

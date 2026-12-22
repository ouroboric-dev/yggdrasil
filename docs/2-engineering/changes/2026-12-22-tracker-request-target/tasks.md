---
title: "A tracker request carries the operator's scope and URL tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## tracker-request-target-T001: TrackerRequest holds an optional TrackerTarget, and the architecture doc names it

- **Acceptance criteria:**
  - [ ] `TrackerTarget` has exactly the fields `Scope` (`scope,omitempty`) and `URL` (`url,omitempty`), and `TrackerRequest.Target` is a `*TrackerTarget` tagged `target,omitempty`.
  - [ ] A request with `Target` nil writes the same JSON as before: the expected JSON in `TestTrackerRequestWritesOnlyItsOperationsFields` is unchanged and passes.
  - [ ] `&TrackerTarget{Scope: "acme/shop", URL: "https://api.github.com"}` writes `"target":{"scope":"acme/shop","url":"https://api.github.com"}`, `&TrackerTarget{}` writes `"target":{}`, and both read back strictly to an equal value.
  - [ ] `docs/architecture.md` names `TrackerTarget` and `target` in the tracker protocol paragraph, checked by `TestArchitectureNamesTheTrackerTarget`.
- **Named test:** tracker_protocol_test.go TestTrackerRequestWritesItsTarget
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Work in the module root of this leaf (package gungnir). Write the tests first.

Change `tracker_protocol.go`:

- Add a type `TrackerTarget` beside `TrackerMove`, with exactly two fields and no other: `Scope string` with JSON tag `scope,omitempty` (the board, repository or path in the tracker, as the operator's config names it) and `URL string` with JSON tag `url,omitempty` (the tracker's URL, as the operator's config names it). Its doc comment says that a credential is never part of a request.
- Add to `TrackerRequest` a field `Target *TrackerTarget` with JSON tag `target,omitempty`, after `Parent`, commented as for every operation, optional.

Behaviour:

- A request with `Target` nil writes no `target` key: its JSON is byte for byte what it is today. Do not change any expected JSON in the case table of `TestTrackerRequestWritesOnlyItsOperationsFields`.
- A request with `Target: &TrackerTarget{Scope: "acme/shop", URL: "https://api.github.com"}` writes `"target":{"scope":"acme/shop","url":"https://api.github.com"}` as its last key. `&TrackerTarget{Scope: "acme/shop"}` writes `"target":{"scope":"acme/shop"}`. `&TrackerTarget{}` writes `"target":{}`.
- That JSON, read back with the existing helper `decodeStrict` (a `json.Decoder` with `DisallowUnknownFields`), gives a value `reflect.DeepEqual` to the one written.

Tests, in `tracker_protocol_test.go`: add `TestTrackerRequestWritesItsTarget`. Its case table covers the five operations (describe, get, list, report, create, built as in `TestTrackerRequestWritesOnlyItsOperationsFields`), each with the full target, plus a get with only `Scope`, a get with only `URL` and a describe with `&TrackerTarget{}`. For each case it checks the exact JSON string and the strict read-back. It also checks `reflect.TypeOf(TrackerTarget{}).NumField() == 2`, so that no token field is added unnoticed. Before the change it fails to compile, since `TrackerTarget` does not exist.

Do not change `TrackerProtocolVersion` (it stays 1), `TrackerAnswer`, `TrackerWireItem`, `TrackerError` and its kinds, or the stage map. Add no module dependency. Do not touch `schema/`.

Docs: in `docs/architecture.md`, replace the list item that begins "Defines the tracker work item" with exactly this text (continuation lines indented by two spaces, as now):

- Defines the tracker work item (`TrackerItem`, `tracker-item.schema.json`, `ygg.tracker-item/v1`) and its revision
  (`TrackerRevision`: `sha256:` and the hex SHA-256 of the title, one NUL byte and the body). Defines the tracker adapter
  protocol (`TrackerRequest`, `TrackerTarget`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, `ygg.tracker-protocol/v1`),
  version 1 (`TrackerProtocolVersion`), with the five operations describe, get, list, report and create, and the seven
  error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved and invalid. Every request may
  carry an optional `target` (`TrackerTarget`): the optional `scope` (the board, repository or path in the tracker) and
  `url` (the tracker's URL), as the operator's config names them, and nothing else; a credential is never part of a
  request. An item on the wire (`TrackerWireItem`) has no stage. Defines the stage map (`TrackerStages`, `tracker-stages.schema.json`,
  `ygg.tracker-stages/v1`) with `Check`, `State` and `Apply`; a state the map does not name is an error
  (`ErrTrackerUnknownState`). `ValidateTrackerItem`, `ValidateTrackerRequest`, `ValidateTrackerAnswer` and
  `ValidateTrackerStages` check the schemas. These are not the agent adapters of `schema.Adapters` and package `agent`.

Add to `docs_test.go` a test `TestArchitectureNamesTheTrackerTarget` that reads `docs/architecture.md` as the other tests there do and fails unless it mentions `TrackerTarget`, `` `target` ``, `` `scope` ``, `` `url` `` and the words "a credential is never part of a". It fails before the doc change.

## tracker-request-target-T002: The tracker protocol schema accepts an optional target on every request

- **Acceptance criteria:**
  - [ ] `ValidateTrackerRequest` returns nil for each of the five requests with `target` holding `scope` and `url`, only one of them, or `{}`; this test fails on the parent commit.
  - [ ] `ValidateTrackerRequest` returns a *ValidationError for a `target` that is a string, an array or null, that holds `token` or `token_env`, whose `scope` or `url` is not a string, or whose `scope` or `url` is empty.
  - [ ] `ValidateTrackerRequest` returns nil for `{"version":1,"op":"describe","target":{"url":"not a url"}}`.
  - [ ] `ValidateTrackerRequest` returns nil for what `TrackerRequest` writes for each operation, with `Target` nil and with it set; all existing tests of the leaf pass unchanged.
- **Named test:** schema/tracker_protocol_test.go TestValidateTrackerRequestAcceptsATarget
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** tracker-request-target-T001

### What the plan says

Work in `schema/` of this leaf. The Go type `gungnir.TrackerTarget` and the field `TrackerRequest.Target` (`*TrackerTarget`, fields `Scope` and `URL`) already exist in `tracker_protocol.go`. Changing `schema/tracker-protocol.schema.json` trips the `schema/**` guardrail of `guardrails.yaml`; the run stops for a person to approve. That stop is expected. Write the tests first.

Change `schema/tracker-protocol.schema.json`:

- Add a definition `$defs/target`: `{"type": "object", "additionalProperties": false, "properties": {"scope": {"$ref": "tracker-item.schema.json#/$defs/text"}, "url": {"$ref": "tracker-item.schema.json#/$defs/text"}}}`, with a `description` saying it holds the operator's scope (the board, repository or path in the tracker) and the tracker's URL, and never a credential. No `required`. `url` has no `format` and no `pattern`: the schema does not check that it is a URL. `tracker-item.schema.json#/$defs/text` is a string of at least one character, so an empty `scope` or `url` is refused, and `{}` is accepted.
- In each of the five definitions `request-describe`, `request-get`, `request-list`, `request-report` and `request-create`, add to `properties` the entry `"target": {"$ref": "#/$defs/target"}`. Do not add `target` to any `required` list. Keep `additionalProperties: false` on each.
- Change nothing else: not `$defs/version` (the constant 1), not the title `ygg.tracker-protocol/v1`, not the file name, not the operations' own fields or their required lists, not the answer definitions, not `$defs/item`.

`ValidateTrackerRequest` in `schema/tracker_protocol.go` needs no change; it checks this schema.

Tests, in `schema/tracker_protocol_test.go`:

- New `TestValidateTrackerRequestAcceptsATarget`: for each entry of `trackerRequests` (with VER replaced by 1), insert `,"target":{"scope":"acme/shop","url":"https://api.github.com"}` before the closing brace and expect nil. It fails on the parent commit, because each request definition has `additionalProperties: false` and refuses `target`. In the same test, expect nil for each of the five with `"target":{"scope":"acme/shop"}`, with `"target":{"url":"https://api.github.com"}` and with `"target":{}`, and for `{"version":1,"op":"describe","target":{"url":"not a url"}}`.
- New `TestValidateTrackerRequestRefusesABadTarget`: on `{"version":1,"op":"get","key":"B-1","target":X}`, expect `isValidation(err)` for each X of `"acme/shop"`, `[]`, `null`, `{"scope":"acme/shop","token":"x"}`, `{"token_env":"X"}`, `{"scope":1}`, `{"url":true}`, `{"scope":""}` and `{"url":""}`.
- Extend `TestValidateTrackerRequestAcceptsWhatTheGoTypeWrites`: run its list of requests once as it is (with `Target` nil) and once with `Target` set to `&gungnir.TrackerTarget{Scope: "acme/shop", URL: "https://api.github.com"}` on each; every one gives nil. Keep the existing requests unchanged.

All existing tests of the leaf still pass, with their expected JSON unchanged. Add no module dependency.

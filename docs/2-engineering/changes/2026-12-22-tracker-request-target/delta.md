---
title: "A tracker request carries the operator's scope and URL delta"
status: draft
date: 2026-12-22
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in gungnir schema/tracker-protocol.schema.json ($defs request-describe, request-get, request-list, request-report, request-create)
  - Will read: Each of the five request definitions, request-describe, request-get, request-list, request-report and request-create, lists an optional property `target` that refers to one shared definition `$defs/target`. `target` is never required. Example: `ValidateTrackerRequest` returns nil for `{"version":1,"op":"get","key":"B-1","target":{"scope":"acme/shop","url":"https://api.github.com"}}`, and for the same request with `target` holding only `scope`, only `url`, or `{}`. The same holds for describe, list, report and create.
- **R2** (added), in gungnir schema/tracker-protocol.schema.json ($defs/target)
  - Will read: `$defs/target` is a JSON object with `additionalProperties: false` and two optional properties: `scope` (the board, repository or path in the tracker, as the operator's config names it) and `url` (the tracker's URL, as the operator's config names it). Each refers to `tracker-item.schema.json#/$defs/text`, a string of at least one character. An empty object `{}` is accepted. `ValidateTrackerRequest` returns a *ValidationError for a request whose `target` is: not an object (`"target":"acme/shop"`, `"target":[]`, `"target":null`); an object with any other property (`{"scope":"acme/shop","token":"x"}`, `{"token_env":"X"}`); an object whose `scope` or `url` is not a string (`{"scope":1}`, `{"url":true}`); or an object whose `scope` or `url` is the empty string (`{"scope":""}`, `{"url":""}`).
- **R3** (added), in gungnir schema/tracker-protocol.schema.json ($defs/target)
  - Will read: The schema does not check that `url` is a URL: `url` has no `format` and no `pattern`. `ValidateTrackerRequest` returns nil for `{"version":1,"op":"describe","target":{"url":"not a url"}}`.
- **R4** (added), in gungnir tracker_protocol.go (TrackerRequest)
  - Will read: Package gungnir defines a type `TrackerTarget` with the fields `Scope string` (JSON tag `scope,omitempty`) and `URL string` (JSON tag `url,omitempty`), and no other field. `TrackerRequest` gains a field `Target *TrackerTarget` with the JSON tag `target,omitempty`. A `TrackerRequest` whose `Target` is nil is written to JSON without a `target` key, byte for byte as today. A `TrackerRequest` whose `Target` is set is written with `target`, holding only the fields that are set: `&TrackerTarget{Scope: "acme/shop", URL: "https://api.github.com"}` writes `"target":{"scope":"acme/shop","url":"https://api.github.com"}`, and `&TrackerTarget{}` writes `"target":{}`. JSON written from a `TrackerRequest` with a `Target`, read back with a `json.Decoder` that has `DisallowUnknownFields`, gives a value equal (`reflect.DeepEqual`) to the one written.
- **R5** (added), in gungnir schema/tracker_protocol_test.go (TestValidateTrackerRequestAcceptsWhatTheGoTypeWrites)
  - Will read: `ValidateTrackerRequest` returns nil for the JSON that `TrackerRequest` writes for each of the five operations, both with `Target` nil and with `Target` set to `&TrackerTarget{Scope: "acme/shop", URL: "https://api.github.com"}`.
- **R6** (added), in gungnir tracker_protocol.go and schema/tracker-protocol.schema.json (what stays)
  - Will read: These stay as they are: `TrackerProtocolVersion` is 1 and the schema's `$defs/version` is the constant 1; the contract is `ygg.tracker-protocol/v1` in `tracker-protocol.schema.json`; each operation's own fields, required and optional, are unchanged; every request that `ValidateTrackerRequest` accepts today it still accepts; `TrackerAnswer`, the answer definitions, `$defs/item`, `TrackerWireItem`, the seven error kinds and the stage map do not change. No request carries a credential: `TrackerTarget` has no field for a token or for the name of its environment variable, and the schema refuses one (R2). No module dependency is added. All existing tests of gungnir pass, with their expected JSON unchanged.
- **R7** (added), in gungnir tracker_protocol_test.go and schema/tracker_protocol_test.go
  - Will read: The tests come first. A new test in `schema/tracker_protocol_test.go` sends each of the five requests with `"target":{"scope":"acme/shop","url":"https://api.github.com"}` to `ValidateTrackerRequest` and expects nil; on the parent commit it fails because each request definition has `additionalProperties: false` and refuses `target`. New tests also cover the refusals of R2, the empty and one-property targets of R1, the any-string `url` of R3, and the writing and strict read-back of R4.
- **R8** (modified), in gungnir docs/architecture.md (the paragraph on the tracker item and the tracker adapter protocol)
  - Will read: - Defines the tracker work item (`TrackerItem`, `tracker-item.schema.json`, `ygg.tracker-item/v1`) and its revision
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
  - Reads now: - Defines the tracker work item (`TrackerItem`, `tracker-item.schema.json`, `ygg.tracker-item/v1`) and its revision
      (`TrackerRevision`: `sha256:` and the hex SHA-256 of the title, one NUL byte and the body). Defines the tracker adapter
      protocol (`TrackerRequest`, `TrackerAnswer`, `TrackerError`, `tracker-protocol.schema.json`, `ygg.tracker-protocol/v1`),
      version 1 (`TrackerProtocolVersion`), with the five operations describe, get, list, report and create, and the seven
      error kinds not_found, credential_refused, rate_limited, unreachable, unsupported, moved and invalid. An item on the
      wire (`TrackerWireItem`) has no stage. Defines the stage map (`TrackerStages`, `tracker-stages.schema.json`,
      `ygg.tracker-stages/v1`) with `Check`, `State` and `Apply`; a state the map does not name is an error
      (`ErrTrackerUnknownState`). `ValidateTrackerItem`, `ValidateTrackerRequest`, `ValidateTrackerAnswer` and
      `ValidateTrackerStages` check the schemas. These are not the agent adapters of `schema.Adapters` and package `agent`.

## Leaves

The leaves the change touches:

- engine/gungnir

## Notes

- R1 to R5 and R7 come from the proposal's first decision (B-533: an optional `target` with only the optional strings `scope` and `url`, in the schema and the Go type, test first). R6 comes from its second decision (the version stays 1 and no credential is part of a request).
- R2: `scope` and `url` must be non-empty strings (the shared text type), and an empty `target` object is accepted. Owner's decision empty-values (proposal q1).
- R3: owner's decision url-unchecked (proposal q2).
- R8: owner's decision architecture-doc (proposal q3).
- The tracker adapters design (docs/1-product/design/2026-12-22-tracker-adapters-design.md §5.2, §5.4) already says that a request carries everything the adapter needs. The proposal edits no umbrella file, so this delta leaves that doc alone. Reading `scope` and `url` from factory.yaml is left to B-527 and the items after it.
- Changing `schema/tracker-protocol.schema.json` trips the `schema/**` guardrail in gungnir's guardrails.yaml, so the run stops for a person to approve. That stop is expected.
- An Odin built on the old schema refuses a request that has `target`. No caller sends one yet, and Odin is not touched.

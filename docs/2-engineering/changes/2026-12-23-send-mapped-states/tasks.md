---
title: "ygg sends the mapped state words to an adapter tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## send-mapped-states-T001: Config.Do sends mapped_states on every tracker request

- **Acceptance criteria:**

  - [ ] With `Tracker.Stages` `{triage: [open], ready: ["ygg:ready"], done: [closed]}` and the entry `scope: acme/shop`, `url: https://api.github.com`, `Do(ctx, TrackerRequest{Op: TrackerOpGet, Key: "K-1"})` writes exactly `{"version":1,"op":"get","key":"K-1","mapped_states":["open","ygg:ready","closed"],"target":{"scope":"acme/shop","url":"https://api.github.com"}}` to the adapter's standard input; `{done: [closed], triage: [open, new]}` gives `["open","new","closed"]`; an empty map gives no `mapped_states` key.
  - [ ] For each of the six operations, with the R2 map and with an empty map, `schema.ValidateTrackerRequest` returns nil for the bytes `Do` writes.
  - [ ] Every recorded request of `ygg backlog list`, `get`, `add`, `update` and `delete --yes` (describe included), and of a run started with `ygg run start --item` (start describe and get, the revision get at a stop, the update of each moment, `ended: given up` from `ygg run rm`, a pending update sent again), carries `"mapped_states":["open","ygg:ready","closed"]`; output, standard error, exit codes and written files are as before.
  - [ ] go.mod requires github.com/ouroboric-dev/gungnir v0.0.0-20261223153558-2e407a6d3cb7, go.sum holds its two tool-computed lines and none of the old version, and `GOWORK=off go build ./...`, `go vet ./...` and `go test ./...` pass.
  - [ ] docs/architecture.md's `ygg backlog` paragraph holds the new sentences on `mapped_states`.

- **Named test:** internal/backlog/adapter_test.go TestDoMappedStates
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Every request ygg sends to a tracker adapter gains the field `mapped_states` (gungnir's `TrackerRequest.MappedStates`, `json:"mapped_states,omitempty"`, declared just before `Target`). It lists every state word of the project's stage map, so an adapter can tell a state from another word such as a label. It says nothing about stages: ygg alone still applies the map.

Write the tests first; they fail now because no request carries `mapped_states`.

1. The gungnir pin. In `go.mod`, change the requirement `github.com/ouroboric-dev/gungnir v0.0.0-20261223131940-27a569af9137` to `v0.0.0-20261223153558-2e407a6d3cb7` (the merge of gungnir #138, the first with `MappedStates`). Update `go.sum` with the Go tool only (`GOWORK=off go mod download github.com/ouroboric-dev/gungnir@v0.0.0-20261223153558-2e407a6d3cb7`, or `GOWORK=off go mod tidy`): it must hold that version's module line and `/go.mod` line, and no line of the old version. Never write a checksum by hand; if the tool cannot reach the module in the sandbox, say so in the report. Change no other dependency and add no module.

1. The code, in `internal/backlog/adapter.go`, function `(*Config).Do`. Beside `req.Version = ...` and `req.Target = ...`, set `req.MappedStates` whatever the caller put there: walk `gungnir.AllTrackerStages()` in order (triage, ready, active, review, done, dropped), and for each stage append the words of `c.Tracker.Stages[stage]` in the order the map lists them, each word once (skip a word already added). Do not sort. A stage missing from the map adds nothing. When no word results, set `req.MappedStates = nil`, so the key is left out (never `[]`). A small unexported helper in the same file is fine. Change nothing else: not the answer checks (version, op, token redaction, item checks), not `Resolve`, not `TrackerStages.Check`, and add no refusal of a map with no words.

1. Tests in `internal/backlog/adapter_test.go`. Add `TestDoMappedStates` (t.Parallel()), using the existing `fakeAdapter` and `doRetry` helpers, setting `c.Tracker.Stages` and `c.Entry.URL` as needed:

- R2 map `gungnir.TrackerStages{"triage": {"open"}, "ready": {"ygg:ready"}, "done": {"closed"}}`, entry URL `https://api.github.com`, scope `acme/shop`: a get of `K-1` writes exactly the bytes `{"version":1,"op":"get","key":"K-1","mapped_states":["open","ygg:ready","closed"],"target":{"scope":"acme/shop","url":"https://api.github.com"}}` (compare the recorded `stdin` with whitespace trimmed).
- `{done: [closed], triage: [open, new]}` gives `["open","new","closed"]`.
- A caller that sets `MappedStates: []string{"x"}` still gets the map's words.
- An empty map (`gungnir.TrackerStages{}`) writes no `mapped_states` key.
- For each of describe, get, list, add, update and delete, with the R2 map and with an empty map, `schema.ValidateTrackerRequest(stdin)` (package `github.com/ouroboric-dev/gungnir/schema`) returns nil. Give each op the fields its schema needs (for example a key for get, update and delete, a title for add).

Any existing test of `internal/backlog` or `internal/cli` that pins the bytes of a request gains only the `mapped_states` key; no other expected byte changes.

1. Tests in `internal/cli`. Every new top-level test calls `t.Parallel()` first or has a `// serial: <why>` line.

- In `internal/cli/backlog_test.go`, add `TestBacklogMappedStates`: use `backlogSetup`, then overwrite the project's `umbrella.yaml` with the same owner, visibility and tracker type as `backlogUmbrella` but `stages: {triage: [open], ready: ["ygg:ready"], done: [closed]}`. Run `list`, `get <key>`, `add`, `update` and `delete <key> --yes` through `runBacklog` with answers that use those states. With the `requests` helper, check that every recorded request, the describe each sends first included, has `MappedStates` equal to `["open","ygg:ready","closed"]`, and that exit codes and output are what the same commands give today.
- In `internal/cli/runitem_test.go`, add `TestRunItemMappedStates`: build a run project as the existing run-item tests do (`itemSetup`, then `itemEdit` to replace the stages block with the R2 map), start with `ygg run start --item <key>` against the recording adapter, and drive the run through its moments as `TestRunItemStarted`, `TestRunItemStops`, `TestRunItemGivenUp` and the pending-resend test do (`started`, `needs you` with its revision get, `delivered`, `ended: given up` from `ygg run rm`, and an update sent again from `tracker-pending.json`). Check every recorded request carries `["open","ygg:ready","closed"]`, and that the fake token appears in no file the run writes. The R2 map has no `active` or `review` state: a move to such a stage behaves as it does today with such a map; assert only on what today's code does.

1. Docs. In `docs/architecture.md`, in the `ygg backlog` paragraph, right after the sentence that ends `with a fixed 60-second limit.`, add: "Every request carries `mapped_states`: every state word of the stage map, each once, in stage flow order (triage, ready, active, review, done, dropped) and then as the map lists them. It says nothing about stages; `ygg` alone applies the map. With no state word in the map, the field is left out." Keep the front matter.

The token stays out of every request and every file, as today. No path that odin's guardrails.yaml guards is changed. Run the changed packages, then `GOWORK=off go build ./...` and `GOWORK=off go vet ./...`.

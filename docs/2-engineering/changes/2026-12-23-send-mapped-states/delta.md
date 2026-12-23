---
title: "ygg sends the mapped state words to an adapter delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in odin internal/backlog/adapter.go (Config.Do)
  - Will read: `Config.Do` sets `MappedStates` on every request it sends, as it already sets `Version` and `Target`, whatever the caller put there. This covers every operation: describe, get, list, add, update and delete. `MappedStates` holds every state word listed under `tracker.stages` in the project's umbrella.yaml (`Config.Tracker.Stages`), each word once. It holds no other word, and it never says which stage a word belongs to: `ygg` alone still applies the stage map.
- **R2** (added), in odin internal/backlog/adapter.go (Config.Do)
  - Will read: The words of `mapped_states` go in stage flow order, as `gungnir.AllTrackerStages()` gives it (triage, ready, active, review, done, dropped), and within a stage in the order umbrella.yaml lists them. They are not sorted. A stage the map leaves out adds no word. Example: for `tracker.stages: {triage: [open], ready: ["ygg:ready"], done: [closed]}`, every request carries `"mapped_states":["open","ygg:ready","closed"]`, exactly these three words in this order. For `{done: [closed], triage: [open, new]}` it is `["open","new","closed"]`.
- **R3** (added), in odin internal/backlog/adapter.go (Config.Do)
  - Will read: When `tracker.stages` lists no state word at all (for example an empty map `{}`), the request carries no `mapped_states` key: ygg never sends `"mapped_states":[]`. ygg adds no new refusal of such a project: a command that worked with it before still works, and fails or is refused exactly as before.
- **R4** (added), in odin internal/backlog/adapter.go (Config.Do)
  - Will read: Every other field of a request is sent as today: `version` stays 1, the operation's own fields are unchanged, and `target` holds the entry's `scope` and `url` as before. Only the key `mapped_states` is new, written just before `target` (the field order of `gungnir.TrackerRequest`). Example: with the stage map of R2 and the factory.yaml entry `scope: acme/shop`, `url: https://api.github.com`, `Do(ctx, TrackerRequest{Op: TrackerOpGet, Key: "K-1"})` writes to the adapter's standard input exactly `{"version":1,"op":"get","key":"K-1","mapped_states":["open","ygg:ready","closed"],"target":{"scope":"acme/shop","url":"https://api.github.com"}}`. An existing test of `internal/backlog` or `internal/cli` that pins the bytes of a request gains only the `mapped_states` key; no other expected byte changes.
- **R5** (added), in odin internal/backlog/adapter.go (Config.Do)
  - Will read: Each request ygg sends passes gungnir's tracker protocol schema check: `schema.ValidateTrackerRequest` (package `github.com/ouroboric-dev/gungnir/schema`) returns nil for the bytes `Do` writes, for each of the six operations, with the stage map of R2 and with an empty stage map.
- **R6** (added), in odin docs/architecture.md (ygg backlog)
  - Will read: With a test adapter that records every request it receives (as the `fakeAdapter` and `backlogSetup` helpers of the tests do) and the stage map of R2, every request of `ygg backlog list`, `ygg backlog get`, `ygg backlog add`, `ygg backlog update` and `ygg backlog delete --yes`, the describe each sends first included, carries `"mapped_states":["open","ygg:ready","closed"]`. The output, standard error and exit code of each command are the same as before the change.
- **R7** (added), in odin docs/architecture.md (ygg run start --item)
  - Will read: With a test adapter that records every request it receives and the stage map of R2, every request a run started with `ygg run start --item <key>` sends carries `"mapped_states":["open","ygg:ready","closed"]`: the describe and get at the start, the get that checks the item's revision at a stop, the comment and move updates at each moment (`started`, `needs you`, `delivered`, and `ended: given up` from `ygg run rm`), and a pending update sent again from `tracker-pending.json`. What the run does, writes (run.json, `item.json`, `tracker-pending.json`, the ledger) and prints is the same as before the change, and the token is written nowhere.
- **R8** (added), in odin docs/architecture.md (ygg backlog)
  - Will read: How ygg reads and checks an adapter's answer stays as it is: the version check, the op check, the redaction of the token from an adapter's message, and the refusal of an item whose state the stage map does not name. The format of umbrella.yaml and factory.yaml and the checks on the stage map (`TrackerStages.Check`) do not change.
- **R9** (added), in odin docs/architecture.md (ygg backlog)
  - Will read: The `ygg backlog` paragraph of docs/architecture.md gains this, after the sentence on how `ygg` runs the adapter program: "Every request carries `mapped_states`: every state word of the stage map, each once, in stage flow order (triage, ready, active, review, done, dropped) and then as the map lists them. It says nothing about stages; `ygg` alone applies the map. With no state word in the map, the field is left out." The doc keeps its front matter and every link leads to a file that exists.
- **R10** (modified), in odin go.mod (require)
  - Will read: github.com/ouroboric-dev/gungnir v0.0.0-20261223153558-2e407a6d3cb7
  - Reads now: github.com/ouroboric-dev/gungnir v0.0.0-20261223131940-27a569af9137
- **R11** (modified), in odin go.sum (gungnir)
  - Will read: go.sum holds the two lines of `github.com/ouroboric-dev/gungnir v0.0.0-20261223153558-2e407a6d3cb7` (the module and its `/go.mod`), with the checksums the Go tool computes for that commit (`GOWORK=off go mod download` or `go mod tidy`), and no line of the old version. No checksum is written by hand. If the tool cannot compute them in the sandbox, the builder says so in the report and does not invent one. No other dependency of go.mod or go.sum changes, and no module is added.
  - Reads now: github.com/ouroboric-dev/gungnir v0.0.0-20261223131940-27a569af9137 h1:4wGJsvgqCx0D2OzZB7jymgd6MLroh9WAVoja9u9CRZY=
    github.com/ouroboric-dev/gungnir v0.0.0-20261223131940-27a569af9137/go.mod h1:coYoIfeNPl4mj0AugSV4byvz4cFeRxSTMZd5iAe2ASo=
- **R12** (added), in odin internal/backlog/adapter_test.go and internal/cli/backlog_test.go
  - Will read: Test first: a new test, written before the code, fails on the parent commit because a request ygg sends carries no `mapped_states` (for example, the recorded standard input of a get through `Config.Do` with the stage map of R2 has no `mapped_states` key), and passes after the change. A new top-level test in `internal/cli` calls `t.Parallel()` first or has a `// serial: <why>` line, as odin's AGENTS.md asks.
- **R13** (added), in odin (whole module)
  - Will read: After the change `go build ./...`, `go vet ./...` and `go test ./...` in engine/odin pass, also with `GOWORK=off`. No path that odin's guardrails.yaml guards is changed.

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- R2 follows decision q1 (flow order, then as listed; not sorted). R3 follows decision q3 (leave the field out when the map has no word; no new refusal). R10 and R11 follow decision q2 (move the gungnir pin to v0.0.0-20261223153558-2e407a6d3cb7, the merge of gungnir #138, the commit the project holds through go.work). R1, R6 and R7 follow the owner's decision of 2026-12-23 that every request carries mapped_states; only engine/odin changes, per the second decision.
- The pin move is needed: the pinned gungnir 27a569af9137 is dated 13:19 on 2026-12-23, before #138 (15:35), and odin builds with GOWORK=off against its pin. odin's go.mod and go.sum are not paths guardrails.yaml guards.
- From the code read: every request goes through `Config.Do` in internal/backlog/adapter.go (`Describe`, internal/cli/backlog.go and internal/cli/runitem.go all call it), so one change there covers R6 and R7. The tests of R6 and R7 still check each command and the run, so a later path around Do would be caught.
- The proposal's success criterion names `ygg backlog show`; the command is `ygg backlog get` (docs/architecture.md), and R6 uses that name.
- `TrackerStages.Check` already refuses a word in two stages, so the words are unique by the map; R1 still asks for each word once.
- If odin is held to the nidavellir-go rule 'the sibling changes and is released first, then this leaf moves its pin in a change of its own': gungnir #138 is merged, and this change is odin's own, so R10 fits it. A pseudo-version is allowed for github.com/ouroboric-dev/ modules until B-408.

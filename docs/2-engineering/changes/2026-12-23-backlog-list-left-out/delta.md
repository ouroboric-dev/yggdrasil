---
title: "ygg backlog list says what an adapter left out delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in odin internal/cli/backlog.go, ygg backlog list (docs/architecture.md, `ygg backlog`)
  - Will read: When the adapter's answer to `list` has `left_out` above 0, `ygg backlog list` writes one line on standard error: `the adapter left out <n> items`, where `<n>` is the value of `left_out`. Example: an answer `{"version":1,"op":"list","items":[],"left_out":3}` gives the line `the adapter left out 3 items` on standard error. The line does not name the adapter's command.
- **R2** (added), in odin internal/cli/backlog.go, ygg backlog list
  - Will read: The adapter's line is separate from the line `left out <n> items whose state the stage map does not name`. That line keeps its words and counts only the items whose state the stage map does not name; it never adds `left_out`. When both counts are above 0, both lines are written on standard error. Example: an answer with `left_out` 2 and one item whose state the stage map does not name gives both `the adapter left out 2 items` and `left out 1 items whose state the stage map does not name`.
- **R3** (added), in odin internal/cli/backlog.go, ygg backlog list
  - Will read: With `--json`, the adapter's line goes to standard error too, never into the JSON on standard output. Standard output stays the JSON array of the items, the same as for the same answer without `left_out`.
- **R4** (added), in odin internal/cli/backlog.go, ygg backlog list
  - Will read: With `left_out` above 0, standard output and the exit code of `ygg backlog list` are the same as for the same answer without `left_out`: the tab-separated lines (`<key>`, stage, state, title) or the `--json` array, and exit 0. A `left_out` above 0 is not a failure. With `left_out` absent or 0, standard error is the same as before the change: no new line.
- **R5** (added), in odin internal/cli/backlog_test.go
  - Will read: A new test in odin's backlog tests, written before the code, runs `ygg backlog list` against a fake adapter whose `list` answer has `left_out` 3, and checks that standard error holds `the adapter left out 3 items`. It fails on the parent commit. Further cases check: `left_out` 2 with one item of an unnamed state gives both lines (R2); `--json` keeps the line out of standard output (R3); `left_out` absent and `left_out` 0 add no line; standard output and exit code match the answer without `left_out` (R4). Every new top-level test calls `t.Parallel()` first. The existing subtest `state the map does not name` passes unchanged. `go test ./...` and `go vet ./...` pass in engine/odin.
- **R6** (modified), in odin README §Usage (`ygg backlog`)
  - Will read: `ygg backlog` works on the items of the project's tracker through the adapter program that factory.yaml names; it is not `ygg view board`, which shows a run's own tasks. `ygg backlog list` shows the items in the stages triage, ready, active and review, or the stages `--stage` names (repeat it), one `<key>`, stage, state and title per line, tab-separated; an item whose state the stage map does not name is left out and counted on standard error. When the adapter says it left items out (`left_out` above 0 in its answer), `ygg backlog list` also says so on standard error, on a line of its own: `the adapter left out <n> items`. `ygg backlog get <key>` shows one item. `--json` prints the items with their `stage`. It writes no file in the project.
  - Reads now: `ygg backlog` works on the items of the project's tracker through the adapter program that factory.yaml names; it is not `ygg view board`, which shows a run's own tasks. `ygg backlog list` shows the items in the stages triage, ready, active and review, or the stages `--stage` names (repeat it), one `<key>`, stage, state and title per line, tab-separated; an item whose state the stage map does not name is left out and counted on standard error. `ygg backlog get <key>` shows one item. `--json` prints the items with their `stage`. It writes no file in the project.
- **R7** (modified), in odin go.mod and go.sum (the gungnir requirement)
  - Will read: odin's go.mod requires github.com/ouroboric-dev/gungnir at commit 18d844deef8967fe81a2ee0113f7c96b296201bd (B-564, gungnir #136) or a later commit of gungnir's main, as the pseudo-version that `go get github.com/ouroboric-dev/gungnir@18d844deef8967fe81a2ee0113f7c96b296201bd` writes, and go.sum holds its hashes. The new pin gives `gungnir.TrackerAnswer.LeftOut` (JSON `left_out`), which `ygg backlog list` reads. No other requirement of go.mod changes, and no `replace` is added.
  - Reads now: github.com/ouroboric-dev/gungnir v0.0.0-20261223041617-1cf5a554b3d8

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- R1–R4 come from decision 2026-12-23 (report `left_out` on standard error, only above 0, as its own line), and the line's words from decision q2: `the adapter left out <n> items`, without the adapter's command.
- R7 comes from decision q1: the gungnir pin moves in this change, to 18d844deef8967fe81a2ee0113f7c96b296201bd or later. The copy of gungnir at that commit has `` TrackerAnswer.LeftOut int `json:"left_out,omitempty"` `` (tracker_protocol.go:119). The exact pseudo-version timestamp is not in the copy, so R7 names it by the commit and lets `go get` write it. The 'siblings pinned by version, move the pin in a change of its own' rule is from the nidavellir-go tool template; odin's own AGENTS.md has no such rule, and q1 settles it for this change.
- R5 follows decision 2026-12-23 (odin alone, failing test first) and odin's AGENTS.md rule on `t.Parallel()` in internal/cli.
- Unchanged, and not touched: `ygg backlog get`, `add`, `update`, `delete`, `ygg run start --item`; how odin runs the adapter and discards its standard error; the tracker protocol and its schema in gungnir; any path guardrails.yaml guards.
- docs/architecture.md's `ygg backlog` paragraph does not describe list's standard error today, so the proposal does not change it and neither does this delta.

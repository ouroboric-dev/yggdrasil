---
title: "ygg backlog list says what an adapter left out tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## backlog-list-left-out-T001: ygg backlog list reports the adapter's left_out on standard error

- **Acceptance criteria:**
  - [ ] With a `list` answer `{"version":1,"op":"list","items":[],"left_out":3}`, `ygg backlog list` exits 0 and standard error holds the line `the adapter left out 3 items`.
  - [ ] With `left_out` 2 and one item whose state the stage map does not name, standard error holds both `the adapter left out 2 items` and `left out 1 items whose state the stage map does not name`.
  - [ ] With `--json` and `left_out` above 0, standard output is the same JSON array as for the answer without `left_out`, and the line is on standard error only.
  - [ ] With `left_out` absent or 0, standard error is empty for an answer whose states the stage map names; with `left_out` above 0, standard output and exit code equal those for the answer without it.
  - [ ] go.mod requires github.com/ouroboric-dev/gungnir at the pseudo-version of commit 18d844deef8967fe81a2ee0113f7c96b296201bd, go.sum holds its hashes, no other requirement changes, and `go test ./...` and `go vet ./...` pass.
- **Named test:** internal/cli/backlog_test.go: TestBacklogListLeftOut
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** nothing

### What the plan says

Make `ygg backlog list` pass on the number of items the adapter says it left out.

1. The pin. Run `go get github.com/ouroboric-dev/gungnir@18d844deef8967fe81a2ee0113f7c96b296201bd` in the leaf, then `go mod tidy` if needed. go.mod's gungnir requirement becomes the pseudo-version that command writes (it replaces v0.0.0-20261223041617-1cf5a554b3d8), and go.sum holds its hashes. No other requirement of go.mod changes, and add no `replace`. If `go get` moves another requirement, stop and report it. The new pin gives `gungnir.TrackerAnswer.LeftOut int` (JSON `left_out`), the count of items the adapter holds and could not give.

2. The test, first. In internal/cli/backlog_test.go add a new top-level test `TestBacklogListLeftOut` whose first statement is `t.Parallel()`. Use the existing helpers `backlogSetup`, `runBacklog`, `item` and `describeGithub`; build the answers by hand, for example `{"version":1,"op":"list","items":[],"left_out":3}` (the helper `listing` writes no `left_out`). Subtests, each calling `t.Parallel()`:

   - `left_out 3`: items `[]`, `left_out` 3. Exit 0, standard error contains `the adapter left out 3 items\n`, standard output is empty.
   - `both lines`: `left_out` 2, items A-1 state `open` and A-2 state `mystery`. Standard error contains `the adapter left out 2 items\n` and `left out 1 items whose state the stage map does not name\n`; standard output is `A-1\ttriage\topen\tfirst\n` as for the same answer without `left_out`.
   - `json`: `--json`, `left_out` 3, item A-1 state `todo`. Standard output equals the output of the same run on the answer without `left_out` (a JSON array of one item, stage ready); standard error contains `the adapter left out 3 items`; standard output does not contain `left out`.
   - `absent` and `zero`: item A-1 state `open`, with no `left_out` and with `"left_out":0`. Exit 0 and standard error is empty.

   The test fails on the parent commit because standard error lacks the new line. Do not change the existing subtest `state the map does not name` in TestBacklogList.

3. The code. In internal/cli/backlog.go, function `backlogList` (`func (c *command) backlogList`), after the existing `if left > 0 { ... "left out %d items whose state the stage map does not name\n" ... }`, add: when `ans.LeftOut > 0`, write `the adapter left out <n> items\n` to `c.err`, with `<n>` the value of `ans.LeftOut`. Do not add `ans.LeftOut` to `left`, and do not change the existing line's words. Do not name the adapter's command in the line. Write nothing for a `left_out` of 0 or below. Standard output (the tab-separated lines or `c.printJSON(items)`) and the return of `ExitDone` stay as they are. Do not change `ygg backlog get`, `add`, `update`, `delete`, internal/backlog, or how the adapter is run.

4. The README. In README.md, §Usage, the `ygg backlog` paragraph: after `an item whose state the stage map does not name is left out and counted on standard error.` add the sentence ``When the adapter says it left items out (`left_out` above 0 in its answer), `ygg backlog list` also says so on standard error, on a line of its own: `the adapter left out <n> items`.`` Leave the rest of the paragraph as it is.

Run `go test ./internal/cli/` and `go vet ./...`.

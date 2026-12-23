---
title: "Gungnir names the new ygg commands in its comments, schema text and docs delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in engine/gungnir tests (new file old_command_names_test.go, package gungnir)
  - Will read: A new test, TestNoOldYggCommandNames in old_command_names_test.go at the root of engine/gungnir, walks every file of the leaf. It skips the directories .git, .impeccable/records and any directory named plans. It fails when a file holds an old command name: ` ygg ` directly followed by `retry`, `score`, `deps bump`, `metrics`, `status` or `review`, matched by the regular expression `\bygg (retry|score|deps bump|metrics|status|review)\b`. Each failure names the file, the line and the old name, for example `event.go:50: old command name "ygg retry"; use "ygg run retry"`. The test does not match the new names (`ygg run retry`, `ygg run score`, `ygg run review`, `ygg view metrics`, `ygg view status`, `ygg project deps bump`), other commands such as `ygg models status`, or prose such as `when ygg run runs`. The test's own file holds no match: it builds the old names from parts or skips itself. The test is committed first and fails on that commit, naming the eleven lines of R2 to R12; after them it passes.
- **R2** (modified), in engine/gungnir event.go, trailing comment on EventTaskRetried
  - Will read: // the operator took a given-up task up again (ygg run retry); Note is the reason, Result the tasks now todo
  - Reads now: // the operator took a given-up task up again (ygg retry); Note is the reason, Result the tasks now todo
- **R3** (modified), in engine/gungnir event.go, trailing comment on EventDepsBump
  - Will read: // ygg project deps bump ran a stage on a product
  - Reads now: // ygg deps bump ran a stage on a product
- **R4** (modified), in engine/gungnir event.go, trailing comment on EventJudged
  - Will read: // the operator scored a run or a task (ygg run score); Task is set for a task
  - Reads now: // the operator scored a run or a task (ygg score); Task is set for a task
- **R5** (modified), in engine/gungnir schema/decisions.go, comment on the judgement Odin writes (line 46)
  - Will read: // writes it from `ygg run score`; a new one for the same run or task replaces the old.
  - Reads now: // writes it from `ygg score`; a new one for the same run or task replaces the old.
- **R6** (modified), in engine/gungnir schema/event_test.go, comment on a given-up task taken up again (line 147)
  - Will read: // A given-up task that the operator takes up again (ygg run retry, spec §7.3): the task, the reason as the note and
  - Reads now: // A given-up task that the operator takes up again (ygg retry, spec §7.3): the task, the reason as the note and
- **R7** (modified), in engine/gungnir schema/run-record.schema.json, top-level description
  - Will read: A run's experiment record: the JSON of ygg view metrics --json (odin/internal/metrics/types.go), unchanged, plus the optional setup, harness, retro and judgements. Written by Odin, not an agent, so it has no blocked. The metrics integers are as typed in Go; bounds on them are left to the parity test.
  - Reads now: A run's experiment record: the JSON of ygg metrics --json (odin/internal/metrics/types.go), unchanged, plus the optional setup, harness, retro and judgements. Written by Odin, not an agent, so it has no blocked. The metrics integers are as typed in Go; bounds on them are left to the parity test.
- **R8** (modified), in engine/gungnir schema/run-record.schema.json, the 'Null when there are none' description (line 226)
  - Will read: Null when there are none, as ygg view metrics --json writes it.
  - Reads now: Null when there are none, as ygg metrics --json writes it.
- **R9** (modified), in engine/gungnir schema/run_view.go, comment on RunViewLoop
  - Will read: // RunViewLoop is a loop's figures, as ygg view status gives them.
  - Reads now: // RunViewLoop is a loop's figures, as ygg status gives them.
- **R10** (modified), in engine/gungnir docs/architecture.md §Responsibilities, the ledger fields item
  - Will read: - Defines the ledger fields that `ygg view metrics` reads: the event `dispute_ignored`, `ygg.finding.origin` (`check` or
  - Reads now: - Defines the ledger fields that `ygg metrics` reads: the event `dispute_ignored`, `ygg.finding.origin` (`check` or
- **R11** (modified), in engine/gungnir docs_test.go, comment above TestTheArchitecturePageNamesWhatMetricsReads
  - Will read: // The architecture page names what `ygg view metrics` reads from the ledger: a new field of that kind with no line in
  - Reads now: // The architecture page names what `ygg metrics` reads from the ledger: a new field of that kind with no line in
- **R12** (modified), in engine/gungnir schema/testdata/parts/graph.yaml, comment above the screens approval point (line 120)
  - Will read:   # The founder approves the screens from their prototypes before planning starts (spec §7.1): ygg run review shows them.
  - Reads now:   # The founder approves the screens from their prototypes before planning starts (spec §7.1): ygg review shows them.
- **R13** (added), in engine/gungnir, the whole leaf (what stays)
  - Will read: The change alters only comment and description text. The event names and values (`task_retried`, `deps_bump`, `judged` and the rest) stay. In schema/run-record.schema.json only the two descriptions of R7 and R8 change; every field, type, required list and bound stays, and the file still parses as JSON. schema/testdata/parts/graph.yaml keeps every node, edge and key; only the comment of R12 changes. docs/architecture.md still contains `dispute_ignored`, `ygg.finding.origin`, `ygg.routing.bench`, `ygg.routing.baseline`, `ygg.routing.threshold` and `ygg.factory.version`. guardrails.yaml, files under .impeccable/records and plans, prose such as `when ygg run runs` in process/, go.mod and go.sum stay unchanged. The leaf's checks pass: `go build ./...`, `go vet ./...`, `go test -race ./...` and `golangci-lint run`, with every existing test passing.

## Leaves

The leaves the change touches:

- engine/gungnir

## Notes

- New names come from the table of docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md: retry, score and review under `ygg run`; metrics and status under `ygg view`; deps bump under `ygg project` (proposal decision of 2026-12-23).
- R12 (graph fixture, `ygg review` to `ygg run review`) follows owner decision q1.
- R1 searches all of gungnir's files outside .impeccable/records and plans, per owner decision q2. In the copy neither .impeccable nor a plans directory exists in engine/gungnir; the test skips them when they exist.
- Odin's graphserve views and impeccable fixtures and the voluspa graph keep 'ygg review shows them'; they are B-555 and B-553 (owner decision q3) and outside this delta.
- A search of engine/gungnir for the old names finds exactly the eleven lines of R2 to R12 (ten places in the proposal's list; event.go has three).
- R5, R6, R7, R8 and R12 edit files under schema/**, which guardrails.yaml guards: the run stops for a person to approve them, as the proposal expects.
- In R2 to R4 the `was` quotes the trailing comment of the Go line, from `//` to the end of the line.

---
title: "Gungnir names the new ygg commands in its comments, schema text and docs tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## gungnir-new-command-names-T001: A test that refuses old ygg command names, and the eleven lines changed to the new names

- **Acceptance criteria:**
  - [ ] TestNoOldYggCommandNames in old_command_names_test.go fails on the commit that adds it, naming the eleven lines listed in the task, each as `<file>:<line>: old command name "<old>"; use "<new>"`.
  - [ ] After the text changes, `go test -run '^TestNoOldYggCommandNames$' .` passes and a grep for `\bygg (retry|score|deps bump|metrics|status|review)\b` in the leaf, outside .git, .impeccable/records and plans directories, finds nothing.
  - [ ] The test does not flag `ygg run retry`, `ygg view status`, `ygg project deps bump`, `ygg models status` or `when ygg run runs` (checked by a table case in the same test file).
  - [ ] schema/run-record.schema.json still parses as JSON and differs from before only in the two description strings; graph.yaml differs only in the one comment; event names and values are unchanged.
  - [ ] `go build ./...`, `go vet ./...`, `go test -race ./...` and `golangci-lint run` pass, with every existing test passing.
- **Named test:** old_command_names_test.go: TestNoOldYggCommandNames
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

ygg's old command names were removed. Gungnir's own text still names them. Replace each with its new name, and add a test that keeps them out.

Old name -> new name:

- `ygg retry` -> `ygg run retry`
- `ygg score` -> `ygg run score`
- `ygg review` -> `ygg run review`
- `ygg metrics` -> `ygg view metrics`
- `ygg status` -> `ygg view status`
- `ygg deps bump` -> `ygg project deps bump`

Step 1, commit first: the test. New file `old_command_names_test.go` at the leaf root, package `gungnir`, test `TestNoOldYggCommandNames`.

- Walk every file under the leaf root (the package directory, `.`) with `filepath.WalkDir`. Skip the directories `.git`, `.impeccable/records` and any directory named `plans` (return `fs.SkipDir`). They may not exist; that is fine.
- Skip the test's own file `old_command_names_test.go`, and also keep it free of matches: build the regular expression and the old names from parts (for example `"yg" + "g "`), so a grep finds no old name in it.
- Match each line with the regular expression `\bygg (retry|score|deps bump|metrics|status|review)\b`.
- For each match call `t.Errorf` with `<path relative to the leaf, slash-separated>:<line number>: old command name "<old>"; use "<new>"`, for example `event.go:50: old command name "ygg retry"; use "ygg run retry"`.
- Put the matching in a small helper (for example `oldYggCommandNames(line string) []string`) and add a table test case in the same file: it finds `ygg retry` and `ygg deps bump`, and finds nothing in `ygg run retry`, `ygg run score`, `ygg run review`, `ygg view metrics`, `ygg view status`, `ygg project deps bump`, `ygg models status` and `when ygg run runs`. Build these old-name strings from parts too.
- On this commit the test fails and names exactly the eleven lines below.

Step 2, the second commit: change only these comment and description texts. Change nothing else on these lines.

1. `event.go` line 50, trailing comment on `EventTaskRetried`: `(ygg retry)` -> `(ygg run retry)`.
2. `event.go` line 60, trailing comment on `EventDepsBump`: `// ygg deps bump ran a stage on a product` -> `// ygg project deps bump ran a stage on a product`.
3. `event.go` line 67, trailing comment on `EventJudged`: `(ygg score)` -> `(ygg run score)`.
4. `schema/decisions.go` line 46: `` `ygg score` `` -> `` `ygg run score` ``.
5. `schema/event_test.go` line 147: `(ygg retry, spec §7.3)` -> `(ygg run retry, spec §7.3)`.
6. `schema/run-record.schema.json` line 5, the top-level `description`: `the JSON of ygg metrics --json` -> `the JSON of ygg view metrics --json`.
7. `schema/run-record.schema.json` line 226: `"Null when there are none, as ygg metrics --json writes it."` -> `"Null when there are none, as ygg view metrics --json writes it."`.
8. `schema/run_view.go` line 116, comment on `RunViewLoop`: `as ygg status gives them` -> `as ygg view status gives them`.
9. `docs/architecture.md` line 146: `` the ledger fields that `ygg metrics` reads `` -> `` the ledger fields that `ygg view metrics` reads ``.
10. `docs_test.go` line 47, comment above `TestTheArchitecturePageNamesWhatMetricsReads`: `` `ygg metrics` `` -> `` `ygg view metrics` ``.
11. `schema/testdata/parts/graph.yaml` line 120, comment: `ygg review shows them.` -> `ygg run review shows them.`

What stays: the event names and values (`task_retried`, `deps_bump`, `judged` and the rest); every field, type, required list and bound of run-record.schema.json; every node, edge and key of graph.yaml; the names docs/architecture.md must hold (`dispute_ignored`, `ygg.finding.origin`, `ygg.routing.bench`, `ygg.routing.baseline`, `ygg.routing.threshold`, `ygg.factory.version`); guardrails.yaml; prose such as `when ygg run runs` in process/; go.mod and go.sum. Add no dependency. Write no file outside engine/gungnir.

The edits under schema/** are guarded by guardrails.yaml: the run stops for a person to approve them. That is expected; do not change guardrails.yaml.

---
title: Graph editor tasks, slice 4 (watch)
status: draft
date: 2026-12-09
related: [plan.md, ../../specs/2026-12-09-graph-editor-watch.md, ../../../1-product/design/2026-12-09-graph-editor-watch-design.md]
style: spec
---

# Graph editor tasks, slice 4 (watch)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for
> tracking. Steps marked **founder** are done by the founder, never by an agent.

**Goal:** `ygg graph` lists a project's runs and shows a picked run on the map of the pack it pinned, live.
**Architecture:** spec §2: two documents in Gungnir; in Odin, a package that places a name of the ledger, a model
that builds the documents from a run folder, two read routes, and the page's run mode. **Tech stack:** Go (gungnir,
gleipnir, odin), plain HTML, CSS and script. **Spec:**
[2026-12-09-graph-editor-watch.md](../../specs/2026-12-09-graph-editor-watch.md). Global constraints, risks and
review focus: [plan.md](plan.md).

Every task starts from its leaf's `origin/main`, on a branch, test first, and ends with a pull request opened by
`scripts/pr-open.sh`. Each task's last step is that pull request and is not repeated below.

## Tasks

### Task GW-T01: the run view and run list documents

**Files (in `gungnir`):** Create `schema/run_view.go`, `schema/run-view.schema.json`, `schema/run-list.schema.json`,
`schema/run_view_test.go`. Modify `schema/contract.go` (two constants, the map of schema names, `Contracts()`),
`docs/architecture.md`.

**Interfaces, produces:**

```go
const (
	ContractRunView Contract = "ygg.run-view/v1"
	ContractRunList Contract = "ygg.run-list/v1"
)

type RunView struct {
	Run        RunViewHead       `json:"run"`
	Pack       RunViewPack       `json:"pack"`
	Nodes      []RunViewNode     `json:"nodes"`
	Tasks      []RunViewTask     `json:"tasks"`
	TaskCounts RunViewCounts     `json:"task_counts"`
	Sessions   []RunViewSession  `json:"sessions"`
	Waiting    *RunViewWaiting   `json:"waiting,omitempty"`
	Unplaced   []RunViewUnplaced `json:"unplaced"`
	Ledger     RunViewLedger     `json:"ledger"`
}
type RunViewTime struct {
	MS    int64      `json:"ms"`
	Since *time.Time `json:"since,omitempty"`
}
type RunList struct {
	Project string         `json:"project"`
	Runs    []RunListEntry `json:"runs"`
}
func (v RunView) Check() error // the rules of spec §3.5
```

The other types carry the fields of spec §3.5 and §3.6 by those JSON names: `RunViewHead`, `RunViewPause`,
`RunViewStep`, `RunViewPack`, `RunViewNode`, `RunViewRun`, `RunViewLoop`, `RunViewItem`, `RunViewShell`,
`RunViewTask`, `RunViewCounts`, `RunViewSession`, `RunViewSessionLoop`, `RunViewWaiting`, `RunViewUnplaced`,
`RunViewLine`, `RunViewLedger`, `RunListEntry`. `usage` is `gungnir.Usage`. A field the spec marks *optional* has
`omitempty`, or is a pointer. Every enum of the spec is an `enum` of the schema. Both schemas set
`additionalProperties: false` on every object, and each has a `description` that says it holds no pixel and no word
of the page. In the run list, an entry has either `error` or the run's fields (`oneOf`).

**Acceptance criteria:**

- [ ] `Validate(ContractRunView, …)` accepts a view with every node state, a loop, a fanout with items and shells,
      two tasks with nodes, a waiting gate, a session with a loop, and a name with no place.
- [ ] It refuses an unknown key, a node state `stalled`, a time with `ms: -1`, and a `since` that is no date-time.
- [ ] `RunView.Check()` refuses each case of spec §3.5, and `Decode[RunView]` calls it.
- [ ] `Validate(ContractRunList, …)` accepts a list with a run and an entry with `error`. It refuses an entry with
      `error` and `status` together, and an entry with no `id`.
- [ ] `Decode` round-trips both accepted documents.
- [ ] `AboutContract` gives each new schema's `description`, and the test that walks `Contracts()` for a sentence
      passes.

**Named test:** `schema/run_view_test.go`: `TestRunViewSchema`, `TestRunViewCheck`, `TestRunListSchema`.
**Layer:** `gungnir`. **Size:** M. **Depends on:** nothing.

- [ ] **Step 1:** write the three tests with the documents as JSON literals. Run
      `go test ./schema -run 'TestRun(View|List)'`. Expected: FAIL, the constants are not defined.
- [ ] **Step 2:** add the types, the two schema files, the constants and `Check`.
- [ ] **Step 3:** run `go test ./... && go vet ./...`. Expected: PASS. A test that counts `Contracts()` needs the
      two new ids.
- [ ] **Step 4:** add the two documents to `docs/architecture.md`.

---

### Task GW-T02: the session tool knows the two contracts

Odin's guard holds the `CONTRACTS` table of Gleipnir's `ygg-submit.mjs` to `schema.Contracts()`, so Odin cannot move
its pin of Gungnir to GW-T01 until a Gleipnir on `main` lists the two contracts (as GE-T03b in slice 1).

**Files (in `gleipnir`):** Modify `go.mod` and `go.sum` (the pin of `gungnir` moves to GW-T01's commit),
`sandbox/assets/ygg-submit.mjs` (the `CONTRACTS` table), and what Gleipnir's own tests then ask for.

**Acceptance criteria:**

- [ ] The `CONTRACTS` table gains `'ygg.run-view/v1': 'run-view.schema.json'` and
      `'ygg.run-list/v1': 'run-list.schema.json'`, in the order of `Contracts()`.
- [ ] The tool treats the two as it treats `ygg.graph-view/v1`, which no session returns either. No rule for them
      is written in the tool.
- [ ] `go test ./... && go vet ./...` pass. No guard, policy or sandbox setting changes.

**Named test:** `sandbox/submit_test.go`, the test that holds the table to Gungnir's contracts. **Layer:**
`gleipnir`. **Size:** S. **Depends on:** GW-T01.

- [ ] **Step 1:** move the pin. Run `go test ./sandbox/...`. Expected: FAIL for the two ids.
- [ ] **Step 2:** add the two entries. Run the tests. Expected: PASS.

---

### Task GW-T03: the fixture runs

**Files (in `odin`):** Create `internal/runview/runviewtest/runviewtest.go`,
`internal/runview/runviewtest/runviewtest_test.go`, `internal/runview/runviewtest/testdata/loop-script.yaml`,
`internal/runview/runviewtest/testdata/fanout/` (`pack.yaml`, `graph.yaml`, `prompts/u.md`, `script.yaml`, and the
answered documents `spec.json`, `outline.json`, `recipes.json`, `screens/*.json`).

**Interfaces, produces** (spec §6):

```go
// Fixture is a run made with the real engine and the scripted agent, in a project of the test's own.
type Fixture struct {
	Project string   // the project folder
	ID      string   // the run's id
	Dir     string   // the run's folder
	Walk    []string // the ids of run.Setup.NodesFor at the run's last state, in order
}

func Gate(t testing.TB) Fixture    // toy, step by step, stopped at design-gate
func Done(t testing.TB) Fixture    // toy, spec-gate rejected once, every gate approved, done
func Loop(t testing.TB) Fixture    // toy-loop, a blocker in attempt 1, passed in attempt 2, stopped at feature-gate
func Tasks(t testing.TB) Fixture   // realms/midgard-toy, gallery.yaml, step by step, at the second task's feature-gate
func Fanout(t testing.TB) Fixture  // three screens, parallel: 2, render: skip, stopped at the ui gate
func Resumed(t testing.TB) Fixture // toy with script-hang.yaml: killed in build's first session, then resumed

// Cut copies run.json, ledger.jsonl and gates/ of f into a new project, keeps the ledger's first n lines, and
// saves run.json with the status running through State.Save. No process holds the copy's lock.
func Cut(t testing.TB, f Fixture, n int) Fixture
```

The package is imported only by tests. It uses `run.Start`, `run.Open`, `engine.Advance`, `engine.Approve`,
`engine.Reject` and `engine.Reason`, the scripted agent, `tree/treetest` and the packs of `odin/testdata`.

**Acceptance criteria:**

- [ ] Each helper's run ends where its comment says: the status, `pending`, and for `Tasks` one task `done`, one
      `doing` and the others `todo`; for `Loop` the loop's record at attempt 2 and passed; for `Fanout` three items
      kept and the record of a parallel fanout; for `Resumed` a `run_resumed` line after a `node_started` of
      `build` with no end.
- [ ] Each run's ledger verifies with `ledger.Verify` against its `run.json`, but `Cut`'s.
- [ ] The documents of `testdata/fanout` validate against their contracts before the run starts, so a broken one is
      named by the helper's test, not by the engine.
- [ ] No fixture uses the network, a real agent, or a name of a real company. Each run takes under 10 s.

**Named test:** `internal/runview/runviewtest/runviewtest_test.go`, `TestEachFixtureEndsWhereItSays`. **Layer:**
`odin`. **Size:** M. **Depends on:** nothing.

- [ ] **Step 1:** write the test for each helper. Run `go test ./internal/runview/runviewtest/`. Expected: FAIL,
      the package has no helper.
- [ ] **Step 2:** write `Gate`, `Done`, `Loop` and `Resumed` from what `stoppedToy`, `walk` and `loopProject` of
      `internal/cli` do, and `Tasks` from `TestARunOfTheToyRealmsBuildsAProductFromTwoRealms`.
- [ ] **Step 3:** write `Fanout`. Copy the outline, recipes and screens of `joinParts` and `uiSpec` of the engine's
      tests into `testdata/fanout`, and the UI realm and design input that `earlierRun` sets up into the helper.
- [ ] **Step 4:** write `Cut`. Run the tests. Expected: PASS.

---

### Task GW-T04: the place of a name

**Files (in `odin`):** Create `internal/runmap/runmap.go`, `internal/runmap/runmap_test.go` (package `runmap`,
hand-made graphs and states), `internal/runmap/fixtures_test.go` (package `runmap_test`, on the fixture runs).

**Interfaces.** Produces `runmap.New`, `(*Map).Place`, `(*Map).Walk`, `Kind`, `Place`, `(Place).Box` and `Step`
exactly as spec §3.3 gives them. Consumes GW-T03's fixtures in tests only.

**Acceptance criteria:**

- [ ] One test for each rule of spec §3.3, in order, with a name that two rules would match placed by the first.
- [ ] A copy is placed for a task of `st.Features` also when `st.Expanded` no longer holds its foreach.
- [ ] On every fixture, every `ygg.node.id` of the ledger has a place other than `KindNone` (spec criterion 3, for
      packs that did not change).
- [ ] On every fixture, `Walk`'s ids equal `Fixture.Walk` (spec criterion 4).
- [ ] On `Tasks` and `Fanout`, each id `plan.Expand` makes, each reviewer key, each item's session key and each
      shell key `<over>--shell-<name>` is placed back on what it was made from (spec criterion 5).
- [ ] Review focus 4: tasks `t1` and `t1-a` with a body of `implement` and `a-implement`. `plan.Expand` refuses
      them; with a body that it accepts, every name it makes has one place, on its own task.
- [ ] `New` and `Place` read no file. A test of the package's imports finds no `os` and no `io/fs`.

**Named test:** `internal/runmap/fixtures_test.go`, `TestEveryNameOfAFixtureRunHasAPlace`; `runmap_test.go`,
`TestASlugThatExtendsAnotherIsPlacedOnItsOwnTask`. **Layer:** `odin`. **Size:** M. **Depends on:** GW-T03.

- [ ] **Step 1:** write the tests. Run `go test ./internal/runmap/`. Expected: FAIL, `New` is not defined.
- [ ] **Step 2:** write `New`: one map from each name the graph and the state make to its place, built in the order
      of the rules, so the first rule wins. Write `Walk` from the graph, `st.Expanded` and `st.Features`.
- [ ] **Step 3:** run `go test ./internal/runmap/ && go vet ./...`. Expected: PASS.

---

### Task GW-T05: the run view

**Files (in `odin`):** Modify `go.mod` and `go.sum` (`gungnir` to GW-T01's commit, `gleipnir` to GW-T02's),
`internal/metrics/clock.go` (`clock` becomes `Clock`), `internal/metrics/collect.go` (its call), `internal/lock/lock.go`
(`HeldOrUnknown`), `internal/lock/lock_test.go`. Create `internal/runview/view.go`, `internal/runview/runs.go` (the
runs of a name and their times), `internal/runview/rules_test.go` (package `runview`),
`internal/runview/view_test.go` (package `runview_test`), `internal/cli/runview_test.go`.

**Interfaces.** Consumes `runmap`, GW-T01's types, `metrics.Clock`, `metrics.Clean`, `lock.HeldOrUnknown`,
`graphmap.GraphText`. Produces:

```go
// Build reads the run in dir, a folder of .factory/runs, and gives its view (spec §3.4, §3.5).
func Build(dir string) (*schema.RunView, error)

// In internal/metrics: the code of (*Run).clock, exported; Collect calls it.
func Clock(events []gungnir.Event) Time

// In internal/lock: Held's code, with known false when /proc/locks cannot be opened. Held gives held.
func HeldOrUnknown(path string) (held, known bool)
```

`Build` reads `run.json` with `run.LoadState`, then the whole ledger, then the pack. The view is made by an
unexported function of the state, the events, the lock's answer and the parsed graph, which reads nothing, so
`rules_test.go` tests each rule on hand-made lines. GW-T06 replaces the reading and keeps this function.

**Acceptance criteria:**

- [ ] `TestTheRunsOfAName`: one case for each row of the table "The runs of a name" (spec §3.4), with each result
      it names, on hand-made lines.
- [ ] `TestTheStateOfANode`: one case for each of the six rules and for the frame rule, on a hand-made state.
- [ ] `TestTheTimes`: each time of spec §3.4, with and without `since`; a failed run's times have no `since`; a
      run with no line has every time `{ms: 0}`.
- [ ] `TestTheViewOfEachFixtureRun`: `Gate` has `design-gate` `waiting` and `waiting.text` the bytes of its gate
      file; `Done` has every node `done` or `skipped`, `spec-gate` with 1 rejection, and state `done`; `Loop` has
      the loop at attempt 2 of its limit, passed, and its first attempt `sent-back`; `Tasks` has the counts 1 done,
      1 doing and the rest to do, and the doing task's `step`; `Fanout` has its three items `done` and its shells.
      Every view validates against `ContractRunView`.
- [ ] Spec criterion 13: on `Cut(Fanout(t), n)` cut after two items' `node_started`, with the lock held by the
      test, `sessions` holds both items.
- [ ] Spec criterion 6, in `internal/cli/runview_test.go`: on each fixture, the view's state, task counts, usage
      and each loop's figures equal what `ygg status` prints; its run time, time waiting and time stopped (the
      `ms` parts) and each gate's rejections equal what `ygg metrics --json` gives; on `Cut` with the lock held,
      the one session equals `metrics.Current`.
- [ ] Review focus 1, `TestAChangedPackIsSaidAndItsLostNamesAreListed`: a copy of `Done`'s pack with `design`
      renamed gives `pack.state` `changed`, and the lines of `design` under `unplaced`. A removed pack gives
      `missing`; a pack whose graph the contract refuses gives `refused`. Neither has nodes.
- [ ] Review focus 2, `TestAResumedRunHasNoGhostSession`: on `Resumed`, the killed session's run ends `stopped`,
      `stopped_time` counts the gap, and `sessions` is empty when no process holds the lock.
- [ ] Review focus 3, `TestTextFromTheRunIsCleanedOrKept`: a summary, a reason and a task's `why` with `<script>`,
      a right-to-left mark and a terminal escape come out cleaned by `metrics.Clean`; a gate file with the same
      keeps its bytes in `waiting.text`.
- [ ] `go test ./internal/metrics/` passes with no change to a test: `ygg metrics` gives what it gave.

**Named test:** `internal/runview/view_test.go`, `TestTheViewOfEachFixtureRun`. **Layer:** `odin`. **Size:** L.
**Depends on:** GW-T01, GW-T02, GW-T04.

- [ ] **Step 1:** move the pins of `gungnir` and `gleipnir`. Run `go test ./internal/run/`. Expected: PASS, the
      guard holds the two pins together.
- [ ] **Step 2:** export `metrics.Clock` and add `lock.HeldOrUnknown`, with a test that `Held` and `HeldOrUnknown`
      agree. Run `go test ./internal/metrics/ ./internal/lock/`. Expected: PASS.
- [ ] **Step 3:** write `rules_test.go`. Run it. Expected: FAIL, nothing is defined.
- [ ] **Step 4:** write the runs of a name, the states and the times. Run `rules_test.go`. Expected: PASS.
- [ ] **Step 5:** write `view_test.go` and `internal/cli/runview_test.go`. Write `Build`. Run
      `go test ./internal/runview/... ./internal/cli/ && go vet ./...`. Expected: PASS.

---

### Task GW-T06: the live read and the run list

**Files (in `odin`):** Create `internal/runview/reader.go`, `internal/runview/read.go` (the guarded reads),
`internal/runview/list.go`, `internal/runview/reader_test.go`, `internal/runview/files_test.go` (package
`runview`), `internal/runview/list_test.go`. Modify `internal/runview/view.go` (`Build` reads through a `Reader`).

**Interfaces.** Produces:

```go
// Reader keeps what it read of each run's ledger (spec §3.7), for at most max runs.
type Reader struct{ /* unexported */ }
func NewReader(max int) *Reader
// View is Build, reading only the ledger's lines that are new since the last View of the same run.
func (r *Reader) View(dir string) (*schema.RunView, error)
// List gives the runs of project (spec §3.6). It reads a run.json again only when its size or time changed.
func (r *Reader) List(project string) (*schema.RunList, error)
// PackDir gives the folder of the pack the run in dir pinned, checked as spec §3.7 says.
func (r *Reader) PackDir(dir string) (string, error)
```

`Build(dir)` is `NewReader(1).View(dir)`. Every file the package opens goes through one unexported function of
`read.go`, which takes the folder, the local path and the limit, and which `files_test.go` replaces to record.
Errors: a run, a `run.json` or a pack that is not there wraps `fs.ErrNotExist`; every other refusal of spec §3.7's
table is an error that does not.

**Acceptance criteria:**

- [ ] Spec criterion 10, `TestAPollReadsOnlyTheNewLines`: after `n` lines are appended, `View` reads only their
      bytes; a line written in two parts is read once, when it is whole, and is never counted unreadable; a ledger
      that shrank or is another file is read again from the start.
- [ ] Spec criterion 11: a line that does not parse is counted, with its line number, and the lines after it are
      read.
- [ ] Spec criterion 9, `TestTheViewOpensOnlyItsFiles`: on every fixture, the paths opened are `run.json`,
      `ledger.jsonl` and, for `Gate`, the gate file; the only other look at the folder is a stat of `lock`.
- [ ] Spec criterion 8, `TestWatchingChangesNoByte`: the hash of every file's path, mode and bytes in each fixture's
      run folder is the same before and after `View` and `List`.
- [ ] Spec criterion 12: a link at the run folder, at `.factory` or `runs`, at `run.json`, at `ledger.jsonl` or at
      the gate file is refused, and nothing behind it is opened; a `graph_dir` that is a link or not absolute gives
      `pack.state` `refused`.
- [ ] The limits of spec §3.7: a `run.json` over 16 MiB and a ledger over 64 MiB are refused before a byte is
      parsed; a line over 1 MiB is unreadable; a gate file over 1 MiB gives `waiting.error` and no text.
- [ ] `TestTheListOrder`: the fixtures, with `Cut` holding its lock and not, are listed in the order of spec §3.6.
- [ ] `TestTheListNamesWhatItCannotRead`: a folder whose name is not a run id, a run with no `run.json`, one that
      does not parse and one of `ygg.run/v2` are entries with an `error`, last, by name. A project with no
      `.factory/runs` gives an empty list.
- [ ] A reader of 16 runs drops the one read longest ago, and reads it whole when it is asked again.

**Named test:** `internal/runview/reader_test.go`, `TestAPollReadsOnlyTheNewLines`. **Layer:** `odin`. **Size:** M.
**Depends on:** GW-T05.

- [ ] **Step 1:** write the tests. Run `go test ./internal/runview/`. Expected: FAIL.
- [ ] **Step 2:** write `read.go`: an `os.Root` of the project, `Lstat` of each part, the limits. Write the
      `Reader` and `List`. Make `Build` use them.
- [ ] **Step 3:** run `go test ./internal/runview/... ./internal/cli/ && go vet ./...`. Expected: PASS, GW-T05's
      tests as they are.

---

### Task GW-T07: the routes and the flags

**Files (in `odin`):** Create `internal/graphserve/runs.go`, `internal/graphserve/runs_test.go`. Modify
`internal/graphserve/server.go` (`Options.Project`, the routes, `api/view?run=`), `internal/graphserve/client_test.go`,
`internal/cli/graph.go`, `internal/cli/graph_test.go`, `README.md`, `docs/architecture.md`.

**Interfaces.** Consumes `runview.Reader`. Produces the routes of spec §3.8 and the flags of spec §3.1.
`Options` gains `Project string`; the `Server` holds one `runview.NewReader(16)`.

**Acceptance criteria:**

- [ ] Spec criterion 14, `TestSecondClientReadsTheRuns`: a client that uses only `api/runs`, `api/run` and
      `api/view?run=` lists the fixture runs, opens each and its map, and validates every answer against its
      contract. Another host, another key and a `POST` are refused, as for the routes of slice 1.
- [ ] `TestRunRefusals`: each row of spec §3.7's table gives its status with `{"error": text}`. An `id` that is not
      a run id is `404`, and no path is made from it. `pack` and `run` together, a missing `id` and a repeated one
      are `404`.
- [ ] `api/view?run=` gives `graphmap.Build` of the pinned pack with no `machine` part; a pack that is gone is `404`,
      one that gives no map `422`.
- [ ] Serving the routes on every fixture changes no byte of its run folder (spec criterion 8, through the server).
- [ ] `TestGraphRuns` (cli): `--run 42` and `--run` of a run that is not there are refused with the words of spec
      §3.1; with `--run`, the printed address ends with `#run=<id>`; with no argument and no `graphs` section, a
      project with runs is served and a project with none is refused with the new words.
- [ ] The README's section on `ygg graph` and the architecture page name the runs, the two routes and the flags.

**Named test:** `internal/graphserve/client_test.go`, `TestSecondClientReadsTheRuns`. **Layer:** `odin`. **Size:** M.
**Depends on:** GW-T06.

- [ ] **Step 1:** write the tests with `httptest` and the fixtures. Run
      `go test ./internal/graphserve/ ./internal/cli/ -run 'Run|Graph'`. Expected: FAIL.
- [ ] **Step 2:** write the routes in `runs.go`, and the flags. Change the slice-1 test that holds the old words.
- [ ] **Step 3:** run `go test ./... && go vet ./...`. Expected: PASS. Write the docs.

---

### Task GW-T08: the list of runs, the top line and the refresh

Starts from the Odin branch `ge-stages`, or from `main` once GE-T23 is merged (plan.md).

**Files (in `odin`):** Create `internal/graphserve/page/watch.js`, `internal/graphserve/testdata/watch/run.js`,
`internal/graphserve/watch_test.go`. Modify `internal/graphserve/page/page.html`, `page/page.js`, `page/page.css`,
`internal/graphserve/page_test.go`, `internal/graphserve/assets_test.go` if it lists the files.

**Interfaces.** Consumes the routes of GW-T07. Produces `YggWatch.total(time, now)`, `YggWatch.every(view)` and
`YggWatch.top(view, layout, now)` of spec §3.10, in a plain script that sets `globalThis.YggWatch`.
`watch_test.go` builds the fixture runs, their views (`runview.Build`) and their maps (`graphmap.Build`, then
`layout.js`) at test time, writes them to a temporary folder, and runs `node testdata/watch/run.js` on them. It skips,
with the reason, where `node` is not installed.

**Acceptance criteria:**

- [ ] `TestWatchTopAndEvery`: for each fixture, `top` gives the run, its graph, its state, its time with the wait, the
      spend, the time since the last event, the stage of `current` and the task counts; `every` gives 3000, 15000 or
      0 as spec §3.9 says for each state; `total` adds the time since `since`.
- [ ] The page lists the project's runs beside the packs, in the order of the list, with each entry's `error`. A
      pick opens the run, and a button leaves the run mode. An address with `#run=<id>` opens that run.
- [ ] The run's map comes from `api/view?run=`. The realm preview is hidden in the run mode. A notice says when the
      pack changed; for a pack that is `missing` or `refused` there is no map, and the notice gives the error.
- [ ] Review focus 5, `TestTheRefreshStopsAndSurvives`: in Node, `every` gives 0 when a view turns `done`; a guard of
      the page's source holds that one function asks again, that a failed answer keeps the last view and the pace,
      and that the asking stops at 0.
- [ ] A time with `since` is counted once a second between two answers, from the page's clock.
- [ ] `TestPageWritesTextOnly` and the style tests pass, the new rules included.

**Named test:** `internal/graphserve/watch_test.go`, `TestWatchTopAndEvery`. **Layer:** `odin`. **Size:** M.
**Depends on:** GW-T07, GE-T23.

- [ ] **Step 1:** write `TestWatchTopAndEvery` and `run.js`. Run `go test ./internal/graphserve/ -run TestWatch`.
      Expected: FAIL, `watch.js` is not there.
- [ ] **Step 2:** write `total`, `every` and `top`. Run the test. Expected: PASS.
- [ ] **Step 3:** write the page's part: the list, the run mode, the top line, the notice, the refresh. Run
      `go test ./internal/graphserve/`. Expected: PASS.
- [ ] **Step 4:** in a browser, in both modes, on `Gate`, `Done` and a run made live with the hang script: the list,
      the top line, the refresh while it runs and its stop when it ends, and the server stopped with Ctrl-C.

---

### Task GW-T09: the run on the map

**Files (in `odin`):** Modify `internal/graphserve/page/watch.js`, `page/page.js`, `page/page.css`, `page/pick.js`
(the legend's entries), `internal/graphserve/testdata/watch/run.js`, `internal/graphserve/watch_test.go`,
`internal/graphserve/layout_test.go`, `internal/graphserve/style_test.go`.

**Interfaces.** Consumes GW-T08's files and the layout's `stages` (GE-T23). Produces
`YggWatch.marks(view, layout, task, now)`: for each box id of the layout, `{state, time, words}`.

**Acceptance criteria:**

- [ ] Spec criterion 15, `TestMarksOfEachFixtureRun`: every box of each fixture's layout has a mark, with every
      stage and frame closed, and with every one open. A closed frame and a closed stage take the state of what they
      hold, in the order of spec §3.4.
- [ ] A stage's time runs from the earliest `first` of its nodes to the latest `last`, or to `now` while one of them
      runs, and its words give the part that was the wait at its gates.
- [ ] A loop's words give its attempt and limit and its open findings; a gate's give its rejections; a node's give
      its returns, apart; a `foreach` frame's give the task counts.
- [ ] With a task picked, the boxes of the `foreach` body show that task's states. With none, they show the task
      that is `doing`, or no state when none is.
- [ ] Each state is a glyph and a word, in the colours of spec §7. `TestContrast` holds the new pairs in both
      modes. `TestLegendHoldsEveryLook` gains an entry for each of the eight states.
- [ ] The layout is as before: a mark moves no box, and the tests of the layout and the stages pass as they are.

**Named test:** `internal/graphserve/watch_test.go`, `TestMarksOfEachFixtureRun`. **Layer:** `odin`. **Size:** M.
**Depends on:** GW-T08.

- [ ] **Step 1:** write `TestMarksOfEachFixtureRun` and the new legend and contrast cases. Run them. Expected: FAIL.
- [ ] **Step 2:** write `marks`. Run the test. Expected: PASS.
- [ ] **Step 3:** draw the marks, the task pick on the body, and the legend's entries. Run
      `go test ./internal/graphserve/`. Expected: PASS.
- [ ] **Step 4:** in a browser, in both modes, on each fixture: the overview, each stage open, `tasks` open with a
      task picked, Fit on and off.

---

### Task GW-T10: the tables, the waiting gate and what runs now

**Files (in `odin`):** Modify `internal/graphserve/page/watch.js`, `page/page.js`, `page/page.css`,
`page/page.html`, `internal/graphserve/testdata/watch/run.js`, `internal/graphserve/watch_test.go`.

**Interfaces.** Consumes GW-T09's files. Produces `YggWatch.rows(view, what, now)` for `what` in `tasks`, `items`,
`runs`, `sessions` and `unplaced`: the rows of each table, each a list of `{key, value}` written as text.

**Acceptance criteria:**

- [ ] `TestRowsOfEachFixtureRun`: on `Tasks`, a row for each task with its status, step, attempt and time; on
      `Fanout`, a row for each item with its state, attempt, time and note; for a picked node, a row for each of its
      runs; on `Cut` with the lock held, a row for each session with the task or item, node, role, attempt, the
      attempt's time and the task's time; on the changed pack of GW-T05, a row for each name with no place.
- [ ] A gate that waits shows `waiting.text` in the side panel under `waiting.file`, as text, with its line breaks.
      A `waiting.error` is shown in its place.
- [ ] A notice gives `ledger.unreadable` when it is more than 0, and says that `ygg metrics` verifies the ledger.
- [ ] Review focus 3, `TestRowsKeepTextAsText`: a row's value from a view with `<script>` and a right-to-left mark
      is the same string, and the page writes it with `textContent`.
- [ ] Every table is reached with Tab, and a row of the tasks table picks the task with Enter.
- [ ] `TestPageWritesTextOnly` and the style tests pass, the new rules included.

**Named test:** `internal/graphserve/watch_test.go`, `TestRowsOfEachFixtureRun`. **Layer:** `odin`. **Size:** M.
**Depends on:** GW-T09.

- [ ] **Step 1:** write `TestRowsOfEachFixtureRun` and `TestRowsKeepTextAsText`. Run them. Expected: FAIL.
- [ ] **Step 2:** write `rows`. Run the tests. Expected: PASS.
- [ ] **Step 3:** draw the tables, the gate's text and the notice. Run `go test ./internal/graphserve/`. Expected:
      PASS.
- [ ] **Step 4:** in a browser, in both modes, on each fixture: each table, a pick, the waiting gate's text.

---

### Task GW-T11: the check by hand, the how-to and the pointers

**Files (in `yggdrasil`):** Modify `docs/3-using/how-to/see-a-graph.md` (a section on runs), the submodule pointers
of `gungnir`, `gleipnir` and `odin`, `docs/2-engineering/specs/2026-12-09-graph-editor-watch.md` (status, and what
the check found), `docs/2-engineering/backlog.md`.

**Acceptance criteria:**

- [ ] **Founder:** spec criterion 16, which is the design's §8 criterion 1: on a live run of `voluspa/software`, with
      no terminal open, the founder says the run's status and stage; how many tasks are done, running and to do;
      which sessions run now and at which step; each loop's attempt and each gate's rejections; and the time of
      the run, of each stage, of a task and of the attempt under way. The founder then reads the same run when it
      is finished.
- [ ] What the founder finds wrong or hard to read is a task of this plan or a line of the backlog before the slice
      is called done.
- [ ] The how-to says how to start the page in a project with `--project` and `--run`, what each state's mark
      means, how often the page asks again and when it stops, and what it does not show (transcripts, logs, the
      budget's caps).
- [ ] The backlog gains a line each for the later work of the design: the kept pictures of a measured check, a
      quiet stretch judged against a role's `inactivity`, and `ygg metrics` and `ygg board` placing names with
      `runmap` (design §3.2, §6.3). B-242 says this slice took it over.

**Named test:** none (a check by a person). **Layer:** `yggdrasil`. **Size:** S. **Depends on:** GW-T10.

- [ ] **Step 1:** build `ygg` with `scripts/ygg-build.sh`. **Step 2 (founder):** the check, live and finished.
- [ ] **Step 3:** write the how-to's section, move the pointers, record the findings, add the backlog lines, set
      the spec's status.

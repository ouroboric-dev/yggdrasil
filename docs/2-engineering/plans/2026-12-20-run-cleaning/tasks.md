---
title: Run cleaning tasks, slices 2 and 3
status: draft
date: 2026-12-20
related: [plan.md, ../../specs/2026-12-20-run-cleaning.md]
style: spec
---

# Run cleaning tasks, slices 2 and 3

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** clean old runs from the command line and the dashboard. **Spec:**
[2026-12-20-run-cleaning.md](../../specs/2026-12-20-run-cleaning.md). Constraints, order and review focus:
[plan.md](plan.md). Every task starts from the branch of the one it is stacked on, test first, and ends with a pull
request opened by `scripts/pr-open.sh` (not repeated below).

## Tasks

### Task RC-T01: the disposable-clone marker (odin)

**Files:** Modify `internal/runindex/index.go` (+ test), `internal/cli/cli.go` and `internal/cli/runindex.go` (+ test),
`README.md`.

**Interfaces, produces:** `runindex.Line.Disposable bool` (`json:"disposable,omitempty"`), `runindex.Ref.Disposable bool`,
and the flag `ygg run --disposable-clone`.

- [ ] **Step 1: tests.** `TestDisposableFolds`: a start line with `disposable: true` and an end line copied from it fold
  to a `Ref` with `Disposable`; a start line without it folds to false; reindex lines are never disposable.
  CLI `TestRunDisposableClone`: with the flag the start line holds `disposable: true`; without it, absent.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the field, the flag (in `usage` and README) and the copy of the field onto the end line.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RC-T02: the cleaning engine (odin)

**Files:** Create `internal/runclean/{plan.go,apply.go,held.go}` and tests.

**Interfaces, consumes:** `runindex.Ref` (with `Disposable`), `run.Locked`, `runview` or `run.LoadStateToRead` for a run's
status, leaves and landed commits. **Produces:**

```go
package runclean
type Level int // Forget, Run, Clone
type Request struct {
	IDs             []string // run ids; every one must be in All
	Level           Level
	DiscardUnpushed bool
	SkipRefused     bool
}
type Decision struct {
	Run, Dir, Project string
	Level             Level
	Refused           bool
	Reason            string // set when Refused; names the way out
	Bytes             int64  // what would go
}
type Plan struct{ Decisions []Decision }
func Make(all []runindex.Ref, req Request, probe Probe) (*Plan, error)
func (p *Plan) Blocked() bool // some decision is refused and req.SkipRefused is false
func Apply(p *Plan, ix *runindex.Index, probe Probe) (removed []string, err error)
type Probe interface {
	Running(runDir string) (running bool, known bool)
	Landed(runDir string) ([]Landed, error) // leaf path and landed commit of the run
	Held(workFolder string, l Landed) (bool, error) // prs.txt of the work folder names it, or it is on the leaf's origin/main
}
```

- [ ] **Step 1: tests,** with a fake `Probe` and temp folders: `TestRunningIsRefused` (every level);
  `TestUnpushedIsRefusedAtRunAndClone` and `TestDiscardUnpushedLetsItGo`; `TestHeldByPrsTxtIsNotRefused`;
  `TestCloneNeedsTheMarker`; `TestCloneWithAnotherRunIsRefused` (another run not in the request, or running);
  `TestUnknownIDIsRefused`; `TestShapeIsChecked` (a ref whose Dir is not `<project>/.factory/runs/<id>`);
  `TestApplyRemovesWhatThePlanSaid` for each level (tree snapshot before and after; level `clone` removes the project
  and the work folder only when it holds nothing but `brief.md`, `run.txt`, `prs.txt`, `pr-*.md`); `TestApplyLocksAgain`
  (the probe says running at apply time: nothing removed); `TestSymlinkIsNeverFollowed` (a symlink in the run folder
  and a symlinked project: refused, the target untouched); `TestApplyKeepsTheIndexTrue` (a failing delete half-way
  leaves the index lines of what is still on disk); `TestBytes` counts regular files.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the package; the real `Probe` (`NewProbe()`) uses `run.Locked`, the run's state for landed
  leaves (find the field in `internal/run/state.go`), `prs.txt` lines `<path> <repo> <url> <branch> <landed>`, and
  `git merge-base --is-ancestor` through the repo's `internal/git` helper with a fixed argv. Removal uses `os.Root` or
  `os.RemoveAll` on a path that was `Lstat`ed and checked to be a real directory, never on a path from outside the index.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RC-T03: `ygg runs rm` (odin)

**Files:** Create `internal/cli/runs.go`, `internal/cli/runs_test.go`. Modify `internal/cli/cli.go` (`cmds`, `usage`),
`README.md`, `internal/runindex/index.go` (a `Remove(ids []string)` of lines of given runs, under the lock).

**Interfaces, consumes:** `runclean.Make/Apply/NewProbe`, `runindex.Open(...).Runs`, `workspace.ConfigDir`.

- [ ] **Step 1: tests,** through `Main` with `XDG_CONFIG_HOME` a temp folder and fixture runs: dry run prints the plan
  and changes nothing (tree snapshot); no `--yes` exits 3 and changes nothing; `--yes` removes and exits 0; a refused
  run exits 2 and removes nothing; `--skip-refused` removes the rest; `--older-than 24h`, `--state done` and
  `--workspace` select, and together intersect; selecting nothing exits 2; `--level clone` of an unmarked run exits 2;
  an id the index does not hold exits 2; `--discard-unpushed` is needed for an unpushed commit.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** `c.runs(args)` with the verb `rm`, and the usage and README lines
  (`ygg runs rm RUN... [--level forget|run|clone] ...`).
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RC-T04: the backlog script passes the marker (ouroboric)

**Files:** Modify `scripts/ygg-backlog-run.sh`, `scripts/tests/ygg-backlog-run.test.sh`, and the AGENTS.md table row of
the script (one phrase: it marks its clone disposable).

- [ ] **Step 1: test.** The existing test's stub `ygg` records its arguments: assert the `run` call has
  `--disposable-clone`.
- [ ] **Step 2: run it, see it fail.**
- [ ] **Step 3: implement:** add the flag to the `ygg run` call and a line in the script's header.
- [ ] **Step 4: run** `scripts/tests/ygg-backlog-run.test.sh` and `shellcheck scripts/ygg-backlog-run.sh`.

### Task RC-T05: the plan and clean routes (odin)

**Files:** Create `internal/graphserve/clean.go`, `clean_test.go`. Modify `internal/graphserve/dashboard.go` (two routes).

**Interfaces, consumes:** `runclean.Make`, the `Starter` and `answering` of the dashboard.

- [ ] **Step 1: tests,** in the style of `dashboard_test.go`: `GET <ws>/runs/api/clean-plan?id=&level=` answers
  `{decision, reason, bytes}` and changes nothing; `POST <ws>/runs/api/clean` with a body of exactly `{id, level,
  discard_unpushed}` starts `ygg runs rm ID --level L --yes` (with `--discard-unpushed` only when true) through a fake
  `Starter` and answers 202; another origin 403; a body with another field 422; an id the index does not hold for that
  workspace 404; a level that is not forget, run or clone 422; a second clean for the same run while the first runs 409;
  `GET` on the POST route 405; a run that is running: the plan route says refused and the POST route answers 409 and
  starts nothing; no path from the request reaches the command line.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the two routes with the checks of the answer routes; the process's output goes to the
  `OutputSink` of the dashboard.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RC-T06: the delete on the run page (odin)

**Files:** Modify `internal/graphserve/runpage/{page.html,page.js,runs.js,page.css}` and the run page's tests
(`runpage_test.go`, `runpage_safety_test.go`, and a node test next to the existing ones in `testdata`), `DESIGN.md`.

- [ ] **Step 1: tests,** against a stubbed `fetch` as the existing page tests do: a row's delete asks for the level, reads
  `api/clean-plan`, shows the refusal in words (running, unpushed, no marker, shared clone) with no confirm, or shows the
  size and a confirm; the confirm POSTs the three fields and nothing else; after a 202 the row goes when the next list no
  longer holds the run; the page writes text with `textContent` only; no inline style or script; contrast and token
  rules still pass in both modes; the graph editor's page, which has no `api/clean-plan`, shows no delete.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the control with the brand tokens; hide it when `api/clean-plan` answers 404.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`; start the dashboard against temp folders and look at the
  page at 390 and 1280 px in both modes.

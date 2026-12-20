---
title: Run dashboard tasks, slice 1
status: draft
date: 2026-12-20
related: [plan.md, ../../specs/2026-12-20-run-dashboard-workspaces.md, ../../../1-product/design/2026-12-20-run-dashboard-design.md]
style: spec
---

# Run dashboard tasks, slice 1

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for
> tracking.

**Goal:** one dashboard lists the runs of every workspace, from an index `ygg run` writes. **Architecture:** spec §2.
**Tech stack:** Go (gungnir, odin), plain HTML, CSS and script. **Spec:**
[2026-12-20-run-dashboard-workspaces.md](../../specs/2026-12-20-run-dashboard-workspaces.md). Constraints, order and
review focus: [plan.md](plan.md).

Every task starts from its leaf's `origin/main` (or the branch of the task it is stacked on), in a worktree, on a
branch, test first, and ends with a pull request opened by `scripts/pr-open.sh`. That last step is not repeated below.

## Tasks

### Task RD-T01: the `workspace:` key (gungnir)

**Files:** Modify `schema/factory.go`, `schema/factory.schema.json`, `docs/architecture.md`. Create
`schema/factory_workspace_test.go`.

**Interfaces, produces:**

```go
// Factory gains: Workspace string `yaml:"workspace,omitempty"`
func ValidWorkspace(name string) bool // ^[a-z][a-z0-9-]{0,31}$ and not "a", not "api"
```

- [ ] **Step 1: test.** `TestWorkspaceKey` in `factory_workspace_test.go`: a config with `workspace: example-studio`
  parses with `Workspace == "example-studio"`; no key gives `""`; `Example`, `a`, `api`, `-x`, `x/y`, a 33-character name
  and `""` as a given value are each refused by `ParseFactory`; `TestValidWorkspace` is a table of the same names.
- [ ] **Step 2: run, see it fail** (`go test ./schema -run Workspace`): unknown key.
- [ ] **Step 3: implement** the field, `ValidWorkspace`, the schema property (`type: string`, the same pattern, and
  `not: {enum: [a, api]}`) and the check after `decodeStrict`. Add one line to `docs/architecture.md`.
- [ ] **Step 4: run** `go test ./...` and `go vet ./...`; all pass.

### Task RD-T02: run list fields and the workspace list (gungnir)

Stacked on RD-T01.

**Files:** Modify `schema/run_view.go`, `schema/run-list.schema.json`, `schema/contract.go`,
`schema/run_view_test.go`, `docs/architecture.md`. Create `schema/workspace_list.go`,
`schema/workspace-list.schema.json`, `schema/workspace_list_test.go`.

**Interfaces, produces:**

```go
// RunListEntry gains, all optional: Product, Leaf, Brief *string `json:"product,omitempty"` ...; CostUSD *float64 `json:"cost_usd,omitempty"`
const ContractWorkspaceList Contract = "ygg.workspace-list/v1"
type WorkspaceList struct{ Workspaces []WorkspaceListEntry `json:"workspaces"` }
type WorkspaceListEntry struct {
	Name    string `json:"name"`
	Running int    `json:"running"`
	Total   int    `json:"total"`
}
```

- [ ] **Step 1: tests.** In `run_view_test.go`: a full entry with `product`, `leaf`, `brief` and `cost_usd` validates; an
  `{id, error}` entry still validates; an `{id, error, product}` entry is refused (the error branch stays closed);
  `cost_usd` of -1 is refused. In `workspace_list_test.go`: a list validates; a name `Bad` is refused; a negative
  count is refused; an extra property is refused. `Contracts()` lists `ygg.workspace-list/v1`.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the fields, the second schema, the constant (and its place in the map of schema names and
  `Contracts()`), and the architecture line.
- [ ] **Step 4: run** `go test ./...` and `go vet ./...`.

### Task RD-T03: the workspace list, the key file and `ygg workspace` (odin)

Needs RD-T01 (point `go.mod` at the gungnir commit). First of the odin stack.

**Files:** Create `internal/workspace/{dir.go,list.go,key.go,config.go,example.factory.yaml}` and their `_test.go`
files; `internal/cli/workspace.go` and `workspace_test.go`. Modify `internal/cli/cli.go` (the `cmds` map and `usage`),
`README.md`, `go.mod`, `go.sum`.

**Interfaces, produces:**

```go
package workspace
func ConfigDir(getenv func(string) string, home func() (string, error)) (string, error) // spec 3.2
type Entry struct{ Name, Dir string }
type List struct{ /* path */ }
func OpenList(configDir string) *List
func (l *List) All() ([]Entry, error)              // sorted by name; missing file: empty
func (l *List) Add(name, dir string) error         // invalid or taken name, relative dir: error, nothing written
func (l *List) Remove(name string) error           // unknown name: error
func (l *List) Lookup(name string) (Entry, error)  // unknown: ErrUnknown
var ErrUnknown error
func WriteConfig(dir, name string) error           // dir/factory.yaml from the example with workspace: name; refuses an existing file
func LoadKey(configDir string) (string, error)     // dashboard.key, made (32 hex, 0600) when missing
func RotateKey(configDir string) (string, error)
```

- [ ] **Step 1: tests.** `TestConfigDir`: absolute `XDG_CONFIG_HOME` wins; a relative one is ignored; no `HOME` or a
  relative `HOME` is an error naming `HOME`. `TestListAddRemove`: add, list sorted, duplicate refused, relative dir
  refused, remove, remove unknown refused, the file is `workspaces.yaml` and survives a reopen, an unknown key in
  the file is refused. `TestWriteConfig`: the file parses with `schema.ParseFactory`, `Workspace` is the name, a
  second call errors and leaves the file as it was, the text holds no `key` or `token`; `workspace.List.Add` never
  touches `factory.yaml`. `TestLoadKey`: 32 hex, mode
  0600, the same on the second call, `RotateKey` differs. CLI: `TestWorkspaceCommands` runs `add`, `list` (prints
  `NAME<TAB>DIR`) and `remove` through `Main` with `XDG_CONFIG_HOME` set to a temp folder; a refusal exits 2 and
  writes nothing; `add` of a `DIR` that holds a `factory.yaml` adds the entry, leaves the file byte-identical, prints
  the line `workspace: NAME` to add, and exits 0.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the package (atomic write as `run.State.Save`: temp file in the folder, sync, rename;
  strict YAML; the key from `crypto/rand`) and `c.workspace(args)` for `add`, `list` and `remove`; `reindex` is
  RD-T04. Add `ygg workspace` to `usage` and `README.md`.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RD-T04: the run index, the hooks and reindex (odin)

Stacked on RD-T03.

**Files:** Create `internal/runindex/{index.go,chain.go}` and tests. Modify `internal/cli/cli.go` (`run`, `advance`,
the `flags` struct), `internal/cli/workspace.go` (`reindex`), `README.md`.

**Interfaces, consumes:** `workspace.OpenList`, `workspace.ConfigDir`. **Produces:**

```go
package runindex
type Line struct {
	Event, Run, Workspace, Dir string
	Time                       time.Time
	Graph, Brief               string
	Org, Umbrella, Product, Leaf string
}
type Ref struct { // the folded view of one run
	Run, Workspace, Dir, Graph, Brief, Org, Umbrella, Product, Leaf string
	Ended bool
}
func Open(configDir string) *Index
func (i *Index) Append(l Line) error             // one write, O_APPEND|O_CREATE, 0600
func (i *Index) Runs(workspace string) ([]Ref, error) // folded, last line wins; unreadable lines skipped; "" is unassigned
func (i *Index) Forget(workspace string) error   // rewrites the file without that workspace's lines (workspace remove)
func (i *Index) Reindex(workspace, root string) (added int, err error) // spec 3.3
func Chain(project string) (org, umbrella, product string)
```

- [ ] **Step 1: tests.** `TestAppendAndFold`: start then end for a run folds to one `Ref` with `Ended`; the last line of a run wins, and `Ended` is true when that line is an `end`. A torn
  last line and a non-JSON line are skipped. `TestConcurrentAppend`: 50 goroutines append, every line parses.
  `TestChain`: a temp project with `umbrella.yaml` (`owner: example-org`) and a git origin
  `git@example.com:example-org/example-studio.git` gives `example-org`, `example-studio`; no origin gives `""`.
  `TestReindex`: two runs under `root/a/project/.factory/runs/<id>/run.json` and one invalid id folder; added is 2, a
  second call adds 0, nothing on disk changes (a tree snapshot). CLI `TestRunWritesIndex` (the existing fake-engine
  helpers of `cli_test.go`): a done run leaves start and end lines; a run stopped at a gate leaves only start; a run that
  `Start` refuses leaves none; `--workspace nope` exits 2 before `.factory/runs` exists; the config's `workspace:` is used
  and `--workspace` overrides it; an unwritable index folder warns on standard error and the exit code is the run's.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the package, the `--workspace` flag in `c.run`, the check against the list before
  `run.Start`, the start line after it (and in the `*run.Failed` branch), the end line in `advance`'s done, failed
  and paused outcomes, and `ygg workspace reindex NAME [--root DIR]` and the line removal in `workspace remove`.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RD-T05: a run list from index entries (odin)

Stacked on RD-T04; needs RD-T02 (bump `go.mod` to it).

**Files:** Modify `internal/runview/list.go`, `internal/runview/list_test.go`. Create nothing else.

**Interfaces, consumes:** `schema.RunListEntry` fields of RD-T02. **Produces:**

```go
type RunRef struct{ Dir, Product, Leaf, Brief string } // Dir is <project>/.factory/runs/<id>
func (r *Reader) ListRuns(workspaceDir string, refs []RunRef) *schema.RunList
```

- [ ] **Step 1: tests.** `TestListRunsRanksLikeList`: refs of a running, a stopped and a done run (fixtures of
  `list_test.go`) come back ranked as `List` ranks them; `Project` is `workspaceDir`; `Product`, `Leaf` and `Brief` are
  copied from the ref; `cost_usd` is the run's `usage` cost when `run.json` has one and absent when not. A ref
  whose folder is gone gives `{id, error: "the run's folder is gone"}`; a ref with a bad folder shape gives an error
  entry, never a panic; the answer validates against `ygg.run-list/v1`.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** `ListRuns` with `locate`, `readListed` and `listEntry`; read `usage.cost_usd` in the loose
  `runRecord` (`list.go`); keep one cache entry per run folder.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`.

### Task RD-T06: the dashboard server (odin)

Stacked on RD-T05.

**Files:** Create `internal/graphserve/dashboard.go`, `dashboard_test.go`. Modify `internal/graphserve/server.go` only
to make the run pieces reusable (`servePage` takes the base path).

**Interfaces, consumes:** `workspace.List`, `runindex.Index`, `runview.Reader.ListRuns`. **Produces:**

```go
type Source interface {
	Workspaces() ([]workspace.Entry, error)
	Runs(workspace string) ([]runindex.Ref, error) // "unassigned" is the runs of no workspace
}
type DashboardOptions struct {
	Source Source
	Key    string  // 32 hex; empty: a new random key
	Start  Starter // as Options
	Output OutputSink
}
func NewDashboard(o DashboardOptions) (*Dashboard, error)
func (d *Dashboard) Handler(port int) http.Handler
func (d *Dashboard) Serve(ctx context.Context, port int, ready func(address string)) error
func (d *Dashboard) Key() string
```

- [ ] **Step 1: tests,** in the style of `server_test.go` (fake `Source` over temp folders, `ask` helper): the table of
  spec §3.5 route by route (status, content type, the answer validates against its contract); `TestDashboardRefusals`:
  a Host that is not `127.0.0.1:<port>` or `localhost:<port>` is 403, a key of the right length that differs in its
  last character is 404, `POST` on a GET route and `GET` on `approve` are 405, an unknown workspace is 404, a
  workspace segment of `..` or `a%2Fb` is 404, an id that is not `run.ValidID` is 404, an id the index does not hold
  for that workspace is 404; `TestDashboardTwoProjects`: runs of two projects show in one workspace's `api/runs`, and
  `api/run?id=` opens each by its own folder; `TestDashboardApproveUsesTheRunsProject`: with a fake `Starter`, the
  command's `--project` is the project of the run's folder, not any other; `TestDashboardPolicy`: the page of
  `<ws>/runs/` has a policy that names its own path under the key, and `cspWant`-style exactness; `TestDashboardWrites
  NothingButAnswers`: a snapshot of the folders is unchanged after every GET.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement.** `servePage` and the asset route take a base path (default `/g/<key>/`); a request for
  `<ws>/runs/...` builds a `*Server` for that run's project (the shared `runview.Reader`, key, `Starter`, `OutputSink`
  and `answering` map) and calls its existing `serveRun`, `serveRunPack` and `serveAnswer`; `api/runs` answers
  `ListRuns`; `api/workspaces` counts running (state `running`) and total from the same lists. `Serve` is `Server.Serve`
  with the dashboard's handler.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`.

### Task RD-T07: the landing page and `ygg dashboard` (odin)

Stacked on RD-T06.

**Files:** Create `internal/graphserve/dashboardpage/{page.html,page.js,page.css,tokens.css}` and fonts copied as
`runpage` holds them, `internal/graphserve/dashboardpage_test.go`, `internal/cli/dashboard.go`,
`internal/cli/dashboard_test.go`, the Impeccable records if the AGENTS.md of odin asks for them. Modify
`internal/graphserve/assets.go` (a second embedded folder, its page file hidden as `runpage`'s is),
`internal/cli/cli.go`, `README.md`, `DESIGN.md` (a line on the landing page).

**Interfaces, consumes:** `NewDashboard`, `workspace.LoadKey`, `RotateKey`. **Produces:** `ygg dashboard [--port N]`,
`ygg dashboard url`, `ygg dashboard rotate-key`; the landing page.

- [ ] **Step 1: tests.** Page tests in the style of `runpage_test.go`: the page names its own files only, has no inline
  script or style and no `http://`, the stylesheet names no colour but through a token, text and background pairs pass
  the contrast test in both modes, the script reads only `api/workspaces` and writes text only (`textContent`), each
  workspace row links to `<name>/runs/` (a relative URL), and with no workspace the page says how to make one
  (`ygg workspace add`). CLI: `TestDashboardUrl` prints `http://127.0.0.1:8787/g/<key>/` with the key of the file, the
  same on a second call; `rotate-key` changes it; `--port 0` serves on a free port and prints the address (`ready`);
  a port in use exits 1 with the reason.
- [ ] **Step 2: run, see them fail.**
- [ ] **Step 3: implement** the page (a list of workspaces with their counts, polled every 15 seconds like the run
  list, the brand's tokens), the command and the `usage` and README lines. Run the Impeccable critique and audit on
  the page and record them, if the repo asks.
- [ ] **Step 4: run** `go test ./...`, `go vet ./...`, `gofmt -l .`. Then start `ygg dashboard` against a temp
  `XDG_CONFIG_HOME` with two workspaces and two fake runs and look at both pages in a browser.

### Task RD-T08: the how-to and the backlog line (yggdrasil)

After the odin PRs are open; its text names the commands as built.

**Files:** Create `docs/3-using/how-to/watch-your-runs.md`. Modify `docs/3-using/how-to/see-a-graph.md` (a pointer),
`docs/2-engineering/backlog.md` (an item for slices 2 and 3 with the cleaning rules of design §5.5),
`docs/2-engineering/specs/README.md` and the plans index if they list documents.

- [ ] **Step 1: write** the how-to: make a workspace, start a run in it, open the dashboard, reindex the old runs.
- [ ] **Step 2: run** `markdownlint-cli2` on the changed files and `scripts/journal-check.sh` is not needed.
- [ ] **Step 3: commit** the three files by path.

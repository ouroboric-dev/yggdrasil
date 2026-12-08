---
title: Graph editor tasks, slice 1 (see)
status: draft
date: 2026-12-08
related: [plan.md, ../../specs/2026-12-08-graph-editor.md, ../../../1-product/design/2026-12-08-graph-editor-design.md]
style: spec
---

# Graph editor tasks, slice 1 (see)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for
> tracking. Steps marked **founder** are done by the founder, never by an agent.

**Goal:** `ygg graph` serves a page that draws a graph pack as a map, shows its `graph.yaml`, and says whether a
run accepts it. **Architecture:** spec §2: documents in Gungnir, a model that depends on Gungnir only, a server
and a page in Odin. **Tech stack:** Go (gungnir, odin), plain HTML, CSS and script with SVG, Bash (one script in
ouroboric). **Spec:** [2026-12-08-graph-editor.md](../../specs/2026-12-08-graph-editor.md). Global constraints
and review focus: [plan.md](plan.md).

Every task starts from its leaf's `origin/main`, on a branch, test first, and ends with a pull request opened by
`scripts/pr-open.sh`. Each task's last step is that pull request and is not repeated below.

## Tasks

### Task GE-T01: the name screening

**Files (in `yggdrasil`):** Create `docs/5-research/2026-12-08-hlidskjalf-name-screening.md` (style `research`).

**Acceptance criteria:**

- [ ] The note screens `hlidskjalf` and `hlidskjalf-cli` by the method and the tables of
      `docs/5-research/2026-10-19-voluspa-name-screening.md`: registries, GitHub, the web, trademarks as a web
      screening.
- [ ] It ends with one verdict: clear to use, or not, with the reason.

**Named test:** none (research). **Layer:** `yggdrasil`. **Size:** S. **Depends on:** nothing.

- [ ] **Step 1:** run each lookup of the Voluspa note for the two forms, first with a name known to be taken.
- [ ] **Step 2:** write the note. **Step 3 (founder):** accept the verdict, or choose another name.
- [ ] **Step 4:** when it is clear, add Hlidskjalf's paragraph to
      `ouroboric/docs/7-branding/story/naming-and-mythology.md` in a pull request there.

---

### Task GE-T02: the write-back spike

Decides spec §8. No product code.

**Files (in `yggdrasil`):** Create `docs/5-research/2026-12-08-graph-write-back-spike.md` (style `research`).
Modify `docs/2-engineering/specs/2026-12-08-graph-editor.md` (§8, §9).

**Acceptance criteria:**

- [ ] For each of the two ways of spec §8 and each of its five edits, the note shows the `diff` of
      `voluspa/software/graph.yaml` before and after.
- [ ] For way 1 it also shows the diff of a round trip with no edit.
- [ ] It names the way slice 2 uses, and the spec's §8 says so.

**Named test:** none (a spike; its programs stay in a scratch folder). **Layer:** `yggdrasil`. **Size:** S.
**Depends on:** nothing.

- [ ] **Step 1:** way 1. Decode the file into a `yaml.Node`, encode it with an indent of 2, and diff. Then make
      each edit on the node tree and diff.
- [ ] **Step 2:** way 2. For each edit, find the lines and columns from the node tree, change the text there,
      and diff. Parse the result with `schema.ParseGraph` to show it is still a graph.
- [ ] **Step 3:** write the note and amend the spec.

---

### Task GE-T03: the view and store documents

**Files (in `gungnir`):** Create `schema/graph_view.go`, `schema/graph-view.schema.json`,
`schema/graph-store.schema.json`, `schema/graph_view_test.go`. Modify `schema/contract.go` (two constants, the
map of schema names, `Contracts()`), `docs/architecture.md`.

**Interfaces, produces:**

```go
const (
	ContractGraphView  Contract = "ygg.graph-view/v1"
	ContractGraphStore Contract = "ygg.graph-store/v1"
)

type GraphView struct {
	Pack    GraphViewPack   `json:"pack"`
	Text    string          `json:"text"`
	Nodes   []GraphViewNode `json:"nodes"`
	Refs    []GraphViewRef  `json:"refs"`
	Verdict GraphVerdict    `json:"verdict"`
}
type GraphViewPack struct {
	Name, Version, Dir string // json: name, version, dir
	DesignInput        bool   `json:"design_input"`
}
type GraphViewNode struct {
	ID        string           `json:"id"`
	Kind      string           `json:"kind"` // a NodeKind, or KindReviewer
	Line      int              `json:"line"`
	EndLine   int              `json:"end_line"`
	Fields    []GraphViewField `json:"fields"`
	Implied   []GraphViewField `json:"implied,omitempty"`
	Reviewers []GraphViewNode  `json:"reviewers,omitempty"`
	Body      []GraphViewNode  `json:"body,omitempty"`
}
const KindReviewer = "reviewer"
type GraphViewField struct {
	Key   string          `json:"key"`
	Value json.RawMessage `json:"value"`
}
type GraphViewRef struct {
	From, To, Kind string // json: from, to, kind
	Implied        bool   `json:"implied,omitempty"`
}
type GraphVerdict struct {
	Contract GraphVerdictPart  `json:"contract"`
	Machine  *GraphVerdictPart `json:"machine,omitempty"`
	Realm    string            `json:"realm,omitempty"`
}
type GraphVerdictPart struct {
	OK      bool   `json:"ok"`
	Refusal string `json:"refusal,omitempty"`
}
type GraphStore struct {
	GraphsDir string            `json:"graphs_dir"`
	Packs     []GraphStorePack  `json:"packs"`
	Roles     []GraphStoreRole  `json:"roles"`
	Realms    []GraphStoreRealm `json:"realms"`
}
type GraphStorePack struct{ Name, Version, Dir, Error string } // json: lower case; version, dir, error omitempty
type GraphStoreRole struct{ Name, Agent, Model string }         // json: lower case
type GraphStoreRealm struct {
	Name, Version string   // json: lower case
	Checks        []string `json:"checks"`
}
```

Ref kinds are the seven of spec §3.2, as an enum in the schema. Both schemas set `additionalProperties: false`.

**Acceptance criteria:**

- [ ] `Validate(ContractGraphView, …)` accepts a view with a loop, two reviewers, a body and a ref of each kind,
      and refuses a ref of kind `next`, a node with no `line`, and an unknown key.
- [ ] `Validate(ContractGraphStore, …)` accepts a pack with an `error` and no `version`.
- [ ] A verdict with `contract.ok` false and a `machine` part is refused by `GraphVerdict.Check()`.
- [ ] `Decode[GraphView]` round-trips the accepted view.

**Named test:** `schema/graph_view_test.go`: `TestGraphViewSchema`, `TestGraphStoreSchema`,
`TestGraphVerdictNeedsContract`. **Layer:** `gungnir`. **Size:** M. **Depends on:** nothing.

- [ ] **Step 1:** write the three tests with the documents above as JSON literals. Run
      `go test ./schema -run 'TestGraph(View|Store|Verdict)'`. Expected: FAIL, the constants are not defined.
- [ ] **Step 2:** add the types, the two schema files, the constants, and `func (v GraphVerdict) Check() error`,
      which `Decode` calls (the `checker` interface of `contract.go`).
- [ ] **Step 3:** run the tests, then `go test ./... && go vet ./...`. Expected: PASS. A test that counts
      `Contracts()` needs the two new ids.
- [ ] **Step 4:** add the two documents to `docs/architecture.md`.

---

### Task GE-T03b: the session tool knows the two new contracts

Added during execution. Odin's guard `TestTheSessionToolOfThePinnedGleipnirKnowsTheContractsOfThePinnedGungnir`
holds the `CONTRACTS` table of Gleipnir's `sandbox/assets/ygg-submit.mjs` to `schema.Contracts()`, so Odin cannot
move its pin of Gungnir to GE-T03 until a Gleipnir on `main` lists the two contracts.

**Files (in `gleipnir`):** Modify `go.mod` and `go.sum` (the pin of `gungnir` moves to GE-T03's commit),
`sandbox/assets/ygg-submit.mjs` (the `CONTRACTS` table), and what Gleipnir's own tests then ask for.

**Acceptance criteria:**

- [ ] The `CONTRACTS` table equals `schema.Contracts()` with each contract's schema file: it gains
      `'ygg.graph-view/v1': 'graph-view.schema.json'` and `'ygg.graph-store/v1': 'graph-store.schema.json'`.
- [ ] The tool treats the two as it treats `ygg.decisions/v1` and `ygg.run-record/v1`, which no session returns
      either. No rule for them is written in the tool.
- [ ] `go test ./... && go vet ./...` pass. No guard, policy or sandbox setting changes.

**Named test:** `sandbox/submit_test.go`, the test that holds the table to Gungnir's contracts. **Layer:**
`gleipnir`. **Size:** S. **Depends on:** GE-T03.

- [ ] **Step 1:** move the pin. Run `go test ./sandbox/...`. Expected: FAIL for the two ids.
- [ ] **Step 2:** add the two entries, in the order of `Contracts()`. Run the tests. Expected: PASS.

---

### Task GE-T04: the model

**Files (in `odin`):** Create `internal/graphmap/graphmap.go`, `internal/graphmap/graphmap_test.go`,
`internal/graphmap/imports_test.go`, `internal/graphmap/testdata/all-kinds/` (`pack.yaml`, `graph.yaml`,
`prompts/*.md`), `internal/graphmap/testdata/broken-yaml/`, `internal/graphmap/testdata/unknown-key/`. Modify
`go.mod` (bump `gungnir`, and `gleipnir` to GE-T03b's commit).

**Interfaces.** Consumes GE-T03's types. Produces:

```go
// Build reads the graph pack in dir and gives its view with the contract part of the verdict (spec §3.4).
// The error is for a pack that cannot be read at all, or whose lines Build does not map (spec §3.2, §5); a
// refusal is in the view's verdict, never an error.
func Build(dir string) (*schema.GraphView, error)

// MaxGraph is the most bytes of a graph.yaml Build reads.
const MaxGraph = 1 << 20
```

`testdata/all-kinds/graph.yaml` holds each of the twelve node kinds once or more, a loop with two reviewers in a
`foreach` body, a `fanout` with a review node, a gate with `reruns` and one without, `back_to`, `reviews`,
`deviation_from`, `over` and an `input` that names a node. It carries comments and blank lines.

**Acceptance criteria:**

- [ ] `TestBuildEveryNode`: on `all-kinds`, the ids of the view's nodes, bodies and reviewers, walked in order,
      equal those of `schema.ParseGraph`'s graph walked the same way; a reviewer's kind is `reviewer`.
- [ ] `TestBuildRefs`: the refs equal the list the test writes out by hand, one of each kind of spec §3.2, with
      `implied` true only for the gate that names no `reruns`; no ref for a built-in source, `over: tasks` or an
      `init` node's `from`.
- [ ] `TestBuildLines`: for every node, line `line` of `text` holds `- id: <id>`; `end_line` is the line before
      the next sibling's `line`, without the blank lines and comments between them; the lines of two top-level
      nodes do not overlap.
- [ ] `TestBuildLayouts`: a table of layouts the contract accepts (a dash alone on its line, a list flush with
      its key, comments and blank lines, block and quoted values, CRLF), each with the lines of every node
      written by hand.
- [ ] `TestBuildUnmapped`: each layout of spec §5 the model does not map is an error that names the file, the
      line and the construct. `TestBuildUnreadable`: a `pack.yaml` or a graph file that is a link, a folder or a
      pipe is an error, and nothing is read. `TestBuildRefusalOfAMissingGraph`: a pack with no graph file gives
      a view with the read error as its refusal.
- [ ] `TestBuildFields`: a node's `fields` are its keys in the file's order, without `id`, `kind`, `nodes` and
      `reviewers`; a flow list is a JSON array; a loop with no `attempts` has `implied` `attempts: 3`.
- [ ] `TestBuildRefusal`: `broken-yaml` and `unknown-key` give `contract.ok` false, the refusal
      `schema.ParseGraph` gives, the file in `text`, no nodes, and a nil `machine` (review focus 1).
- [ ] `TestBuildTooLarge`: a `graph.yaml` over `MaxGraph` is an error that names the limit.
- [ ] `TestImportsGungnirOnly`: no file of the package imports a path that starts with
      `github.com/ouroboric-dev/odin/`.
- [ ] Every view `Build` gives validates against `ContractGraphView`.

**Named test:** `internal/graphmap/graphmap_test.go`, `TestBuildEveryNode`. **Layer:** `odin`. **Size:** M.
**Depends on:** GE-T03, GE-T03b.

- [ ] **Step 1:** bump `gungnir` and `gleipnir`, write the fixtures and the tests. Run `go test ./internal/graphmap`.
      Expected: FAIL, `Build` is not defined.
- [ ] **Step 2:** implement `Build`. The contract part is `schema.LoadPack`, then `schema.ParseGraph`, then
      `Graph.CheckPrompts`, stopping at the first refusal. Lines, key order and values come from a second decode
      of the same bytes into a `yaml.Node`; ids, kinds, defaults and the implied `reruns` come from the parsed
      graph.
- [ ] **Step 3:** run `go test ./internal/graphmap && go vet ./...`. Expected: PASS.

---

### Task GE-T05: the pre-run checks a run and the server share

**Files (in `odin`):** Create `internal/run/graphchecks.go`, `internal/run/graphchecks_test.go`. Modify
`internal/run/run.go` and `internal/run/prepare.go` (`Prepare` calls the new functions; no text changes).

**Interfaces, produces:**

```go
// GraphChecks are the checks of Prepare that need the graph pack, factory.yaml and the skills library, and
// nothing of a project (graph editor spec §3.4). pack is realm.Load's; cfgPath is for the messages.
func GraphChecks(cfg *schema.Factory, cfgPath string, pack *realm.Realm, g *schema.Graph) error

// RealmChecks holds a graph to one realm, as a run holds it to the realms of its leaves: CheckRealmPrompts, and
// that the realm offers a leaf recipe when a node takes its realm from the leaf.
func RealmChecks(g *schema.Graph, rl *realm.Realm) error
```

**Acceptance criteria** (amended during execution, spec §7: the node that names no repo joined, and the leaf
recipe took the place of a node's check names):

- [ ] `TestGraphChecksSameWords`: for each of seven packs broken in one way (a role `factory.yaml` lacks, a
      missing prompt file, a skill the library lacks, a publish whose source takes no `rejection`, a `grade`
      node with a grader and no `sandbox` section, a reviewer of a loop in a `foreach` body with no prompt file,
      a node that names no repo), `GraphChecks` returns an error whose text equals the one `Prepare` returns for
      a project on that pack.
- [ ] `TestGraphChecksLeafRealmPrompt`: a loop with `realm: leaf` and no prompt of its own passes `GraphChecks`.
- [ ] `TestRealmChecksNoLeafRecipe`: a realm with no leaf recipe is refused for a graph with a `realm: leaf`
      node, and passes for a graph with none. The rule is `plan.Recipe.CanProvide`, which `plan.Expand` calls
      too; `TestExpandSaysWhichTaskTheRealmCannotProvideFor` holds `Expand`'s words.
- [ ] `go test ./...` passes with no change to an existing test.

**Named test:** `internal/run/graphchecks_test.go`, `TestGraphChecksSameWords`. **Layer:** `odin`. **Size:** M.
**Depends on:** nothing.

- [ ] **Step 1:** read `Prepare`, `checkNode`, `checkBody`, `checkSession` and `prepareSkills`. Write the three
      tests with the helpers the package's tests already use to make a project. Run
      `go test ./internal/run -run 'Test(GraphChecks|RealmChecks)'`. Expected: FAIL, not defined.
- [ ] **Step 2:** move the part of `checkSession` that needs no agent (the prompt file, the role in
      `factory.yaml`) into a function both call; the same for the list of skill names of `prepareSkills`, the
      decision of which node works in a repo, and the rule of a leaf recipe. `checkEarlierUI` and `checkPublish`
      are called as they are. Write `GraphChecks` and `RealmChecks` from those. Change no message.
- [ ] **Step 3:** run `go test ./... && go vet ./...`. Expected: PASS.

---

### Task GE-T06: `tokens-copy.sh`

**Files (in `ouroboric`):** Create `scripts/tokens-copy.sh`, `scripts/tests/tokens-copy.sh`. Modify `AGENTS.md`
(the scripts table).

**Interfaces, produces:** `scripts/tokens-copy.sh [--check] FILE`. It writes FILE (spec §3.7): a first line
`/* Copy of ouroboric docs/7-branding/identity/tokens.css at <commit>, sha256 <hex>. Written by
scripts/tokens-copy.sh: do not edit. */`, the source's text, then `:root[data-theme="light"]{…}` and
`:root[data-theme="dark"]{…}` with the colour tokens of each mode and its `color-scheme`, read from the source's
own two blocks. `--check` writes nothing: exit 0 when FILE is what it would write, 1 with a line that says how to
update it when not, 2 for a missing FILE.

**Acceptance criteria:**

- [ ] The written file's light rule holds `--accent-text: #B83A00` and its dark rule `--accent-text: #FF4F00`.
- [ ] `--check` exits 0 on a fresh copy, and 1 after one byte of the copy or of the source changes.
- [ ] A source with a token in one mode only is refused, exit 2.

**Named test:** `scripts/tests/tokens-copy.sh`. **Layer:** `ouroboric`. **Size:** S. **Depends on:** nothing.

- [ ] **Step 1:** write the test in the style of the tests beside it, on a copy of the identity folder in a
      temporary directory. Run it. Expected: FAIL, no script.
- [ ] **Step 2:** write the script. **Step 3:** run the test. Expected: PASS. Add the row to `AGENTS.md`.

---

### Task GE-T07: tokens, fonts and the mark

**Files (in `odin`):** Create `internal/graphserve/page/tokens.css` (by GE-T06's script),
`internal/graphserve/page/fonts/` (`Inter-Regular.woff2`, `Inter-SemiBold.woff2`, `JetBrainsMono-Regular.woff2`,
`JetBrainsMono-SemiBold.woff2`, `SOURCES.md`), `internal/graphserve/page/logo/` (`ouroboric-icon.svg`,
`ouroboric-icon-dark.svg`, `favicon.svg`, `favicon.ico`), `internal/graphserve/assets.go`,
`internal/graphserve/assets_test.go`. Modify `REUSE.toml`; add `LICENSES/OFL-1.1.txt` if the repo lacks it.

**Interfaces, produces:**

```go
// Assets are the page's files, by the name the a/ route serves them under (page.html is not one of them).
func Assets() fs.FS
```

**Acceptance criteria:**

- [ ] `TestTokensCopyWhole`: the SHA-256 the first line of `tokens.css` names is the hash of the text between
      that line and the first generated rule.
- [ ] `TestFontsMatchSources`: each font file's SHA-256 is the one `SOURCES.md` gives beside its version and the
      address it came from.
- [ ] `TestLogoUnchanged`: each logo file's SHA-256 is the one written in the test, taken from the `ouroboric`
      repo at the commit the test names.
- [ ] `reuse lint` passes: the fonts under OFL-1.1, the logo files under the annotation `ouroboric`'s
      `REUSE.toml` gives its logo folder.

**Named test:** `internal/graphserve/assets_test.go`, `TestTokensCopyWhole`. **Layer:** `odin`. **Size:** S.
**Depends on:** GE-T06.

- [ ] **Step 1:** write the three tests. Run `go test ./internal/graphserve`. Expected: FAIL.
- [ ] **Step 2:** run `tokens-copy.sh`; copy the logo files; take the four font files from the projects' own
      releases (rsms/inter, JetBrains/JetBrainsMono), record version, address and hash. Embed the folder.
- [ ] **Step 3:** run the tests and `reuse lint`. Expected: PASS.

---

### Task GE-T08: the store and the view

**Files (in `odin`):** Create `internal/graphserve/store.go`, `internal/graphserve/store_test.go`. Fixtures under
`internal/graphserve/testdata/`.

**Interfaces.** Consumes `graphmap.Build`, `run.GraphChecks`, `run.RealmChecks`. Produces:

```go
// Store lists what the operator can pick from (spec §3.3).
func Store(cfg *schema.Factory) (*schema.GraphStore, error)
// View is graphmap.Build's view with the machine part of the verdict (spec §3.4); preview may be nil.
func View(cfg *schema.Factory, cfgPath, dir string, preview *realm.Realm) (*schema.GraphView, error)
```

**Acceptance criteria:**

- [ ] `TestViewUncommitted`: a pack in a git work tree with a changed tracked file gives `contract.ok` true and
      `machine.ok` false with `realm.Load`'s refusal (spec criterion 4).
- [ ] `TestViewPreviewRealm`: with a realm that has no leaf recipe and a graph with a `realm: leaf` node,
      `machine.ok` is false and `verdict.realm` is the realm's name; with no realm, the same pack is accepted.
- [ ] `TestViewContractRefused`: a pack the contract refuses has no `machine` part, and no machine check ran.
- [ ] `TestStoreBrokenPack`: a `graphs.dir` with two good packs, one broken `pack.yaml` and one realm (no graph)
      lists the two, names the broken one with its error and leaves the realm out (review focus 3).
- [ ] `TestStoreRolesAndRealms`: the roles are those of `factory.yaml`, sorted by name, each with its agent and
      model; a realm's `checks` are its recipe's check ladder, in order.

**Named test:** `internal/graphserve/store_test.go`, `TestViewUncommitted`. **Layer:** `odin`. **Size:** M.
**Depends on:** GE-T04, GE-T05.

- [ ] **Step 1:** write the tests. Run `go test ./internal/graphserve -run 'Test(View|Store)'`. Expected: FAIL.
- [ ] **Step 2:** implement `Store` and `View`. `View` runs the machine part only when the contract part
      passed: `realm.Load`, `run.GraphChecks`, and `run.RealmChecks` for a preview realm, stopping at the first
      refusal.
- [ ] **Step 3:** run `go test ./... && go vet ./...`. Expected: PASS.

---

### Task GE-T09: the server

**Files (in `odin`):** Create `internal/graphserve/server.go`, `internal/graphserve/server_test.go`,
`internal/graphserve/client_test.go`, `internal/graphserve/page/page.html` (a first, empty page).

**Interfaces.** Consumes `Store`, `View` and `Assets`. Produces:

```go
type Options struct {
	Config     *schema.Factory // parsed factory.yaml
	ConfigPath string
	Open       string // the folder of a pack named by path, or empty
}
func NewServer(o Options) (*Server, error)
func (s *Server) Handler(port int) http.Handler
// Serve listens on 127.0.0.1 and tells ready the page's address, which holds the key, as uireview's.
func (s *Server) Serve(ctx context.Context, port int, ready func(address string)) error
```

Routes, headers and the policy are spec §3.5. The server keeps `uireview`'s shape: the host check, `same`,
`allow`, `answer`, and the timeouts of its `http.Server`.

**Acceptance criteria:**

- [ ] `TestSecondClient`: a client that uses only `api/store` and `api/view` lists the packs, opens each, and
      every answer validates against its contract (spec criterion 5).
- [ ] `TestRefusals`: another `Host`, another key and a `POST` are refused; a pack that does not exist is `404`
      with an `error`; a pack removed after the store was read is `404`, and one changed on disk shows its new
      text on the next request (review focus 4). A pack that is there and gives no view (a graph file that is a
      link, a layout the model does not map) is `422` with the model's error; a pack with no graph file is `200`
      with the refusal (spec §3.5).
- [ ] `TestOpenByFolder`: with `Options.Open`, `api/view?pack=@open` gives that pack, with no `graphs` section.
- [ ] `TestPolicy`: the page's answer carries the policy of spec §3.5 with this server's own address in it, and
      an asset is served with its content type.

**Named test:** `internal/graphserve/client_test.go`, `TestSecondClient`. **Layer:** `odin`. **Size:** M.
**Depends on:** GE-T07, GE-T08.

- [ ] **Step 1:** write the tests with `httptest`. Run `go test ./internal/graphserve`. Expected: FAIL.
- [ ] **Step 2:** implement the server.
- [ ] **Step 3:** run `go test ./... && go vet ./...`. Expected: PASS.

---

### Task GE-T10: the layout

**Files (in `odin`):** Create `internal/graphserve/page/layout.js`, `internal/graphserve/layout_test.go`,
`internal/graphserve/testdata/layout/run.js`, `internal/graphserve/testdata/views/` (`all-kinds.json`,
`large.json`, `refused.json`).

**Interfaces, produces:** `globalThis.YggLayout.layout(view)` → `{width, height, boxes, arrows}` (spec §3.6).
`boxes` holds one box for every node and reviewer, by the ids of the view (a reviewer's is its session key), and
for a loop three more, `<loop>#implementer`, `<loop>#checks` and `<loop>#reviewers`, whose `parent` is the loop.
A reviewer's `parent` is `<loop>#reviewers`, and a top-level box's is `""`.
`arrows` holds one arrow for each ref of kind `back_to`, `reruns`, `reviews`, `over` and `deviation_from`, and
for each loop one of kind `findings` from `<loop>#reviewers` to `<loop>#implementer`. A ref from a node to itself
gives no arrow. A view with no nodes gives no boxes and a width and height of 0.

Layout rules: top-level nodes left to right in the view's order, on one baseline; a node that `reviews` another
sits below it, in its column; a gate is a square 28 wide, drawn as a diamond; a frame is its children's bounds
plus a padding of 16 and a caption of 24 above; a gap of 32 between siblings.

**Acceptance criteria:**

- [ ] On `all-kinds.json`: a box for every id; the `x` of top-level boxes rises with their order, but for a
      node that `reviews`, which shares its target's `x` and lies below it.
- [ ] No two boxes with the same `parent` overlap, and every box lies inside its parent's box.
- [ ] Each arrow's first point lies on its `from` box's edge and its last on its `to` box's edge.
- [ ] No two arrows of one result have the same points. `gate-after-reviewer.json` holds the case: a gate after
      a reviewer, with `deviation_from` and an implied `reruns` to that reviewer.
- [ ] `large.json` (200 nodes, a fanout and a loop inside a `foreach` body) meets the same rules (review focus 5).
- [ ] `refused.json` gives `{width: 0, height: 0, boxes: [], arrows: []}`.

**Named test:** `internal/graphserve/layout_test.go`, `TestLayout` (runs `node testdata/layout/run.js` on each
view; skips, with the reason, where `node` is not installed). **Layer:** `odin`. **Size:** M. **Depends on:**
GE-T04 (the `gungnir` bump).

- [ ] **Step 1:** write the three views, which validate against `ContractGraphView` in a Go test of their own,
      `TestLayoutViewsValid`, and `run.js`, which loads `layout.js`, checks the rules above and prints one line
      for each broken rule. Run `go test ./internal/graphserve -run TestLayout`. Expected: FAIL.
- [ ] **Step 2:** write `layout.js`: one pass that sizes each node from its kind and its children, one that
      places them, one that routes the arrows.
- [ ] **Step 3:** run the test where Node is installed. Expected: PASS. Say in the pull request where it ran.

---

### Task GE-T11: the page's frame

**Files (in `odin`):** Modify `internal/graphserve/page/page.html`. Create `internal/graphserve/page/page.css`,
`internal/graphserve/page/page.js`, `internal/graphserve/style_test.go`.

**Interfaces.** Consumes the routes of GE-T09 and the assets of GE-T07. Produces, in `page.js`, the functions
GE-T12 fills: `drawMap(view)` and `pick(id)`; and the elements `#map`, `#fields`, `#file`, `#verdict`.

**Acceptance criteria:**

- [ ] `TestStyleNamesNoColour`: `page.css` holds no hex colour, `rgb(`, `hsl(`, named colour or `font-family`
      but through a `var(--…)` (spec §3.7).
- [ ] `TestContrast`: for both modes, every pair of text and background properties `page.css` uses together is
      4.5:1 or more, and every `stroke` and `outline` on its background 3:1 or more, computed from `tokens.css`.
- [ ] `TestPageLoadsOwnFilesOnly`: every `src` and `href` of `page.html` is a relative path under `a/`.
- [ ] `TestPageWritesTextOnly`: `page.js` holds no `innerHTML`, `outerHTML`, `insertAdjacentHTML` or
      `document.write` (review focus 2).
- [ ] By hand: the top bar is 72 px with the 48 px mark of the mode; the mode control sets light, dark or
      system and is kept after a reload; the file toggle opens and closes the panel; the list of packs opens
      one; the realm picker reloads the view; the verdict line shows both parts; a refused graph shows its file
      and refusal and no map; a `<script>` in a pack's text is shown as text (review focus 2).

**Named test:** `internal/graphserve/style_test.go`, `TestStyleNamesNoColour`. **Layer:** `odin`. **Size:** M.
**Depends on:** GE-T07, GE-T09, GE-T10.

- [ ] **Step 1:** write the four tests. Run `go test ./internal/graphserve -run 'TestStyle|TestContrast|TestPage'`.
      Expected: FAIL.
- [ ] **Step 2:** write the page: the top bar (mark, pack name and version, realm picker, file toggle, mode
      control), the map area, the fields area, the verdict line, the file panel with line numbers. `page.js`
      fetches `api/store` and `api/view`, and writes every value with `textContent`.
- [ ] **Step 3:** run the tests, then the checks by hand on `testdata` with a small `go run` of the server.
      Expected: PASS, and each point of the hand check seen in both modes.

---

### Task GE-T12: the map and the pick

**Files (in `odin`):** Modify `internal/graphserve/page/page.js`, `internal/graphserve/page/page.css`.

**Interfaces.** Consumes `YggLayout.layout` and GE-T11's frame.

**Acceptance criteria:**

- [ ] `drawMap` draws the layout as SVG by spec §3.6: boxes by kind, a gate as a diamond in `accent`, frames,
      arrows, an implied arrow dashed and labelled, a loop's attempts on its findings arrow, its checks from the
      preview realm or the words that they come from the leaf's realm.
- [ ] `pick` shows the fields and implied fields of a node or reviewer, a role with its agent and model, outlines
      the box, and scrolls the file panel to `line` with its lines marked.
- [ ] The map scrolls, zooms with a control, and a button fits it to its area.
- [ ] Every box is reached with Tab in the view's order, picked with Enter, and has a name a screen reader says.
- [ ] The style tests of GE-T11 still pass.

**Named test:** `internal/graphserve/style_test.go`, `TestContrast` (the map's new rules are in it); the drawing
is checked by hand in GE-T14. **Layer:** `odin`. **Size:** M. **Depends on:** GE-T11.

- [ ] **Step 1:** add the map's style rules, and run `TestContrast` and `TestStyleNamesNoColour`. Expected: FAIL
      until every new rule uses a token pair that passes.
- [ ] **Step 2:** write `drawMap` and `pick`. **Step 3:** run the tests, then open `all-kinds` and `large` by
      hand in both modes.

---

### Task GE-T13: `ygg graph` and its docs

**Files (in `odin`):** Create `internal/cli/graph.go`, `internal/cli/graph_test.go`. Modify `internal/cli/cli.go`
(the command table and the usage text), `README.md`, `docs/architecture.md`.

**Interfaces.** Consumes `graphserve.NewServer` and `Serve`. Produces the command of spec §3.1.

**Acceptance criteria:**

- [ ] `TestGraphRefusals`: `--port 70000`; a name with no `graphs` section; a folder whose pack holds no graph
      (the words of `ygg run`); no argument and no `graphs` section (the words of spec §3.1). Each exits
      `ExitRefused` and serves nothing.
- [ ] `TestGraphServes`: with a pack folder, the command prints an address under `http://127.0.0.1:` that
      answers 200, then exits 0 when its context ends.
- [ ] The README has a section on `ygg graph`, and the architecture page a bullet on the three parts.

**Named test:** `internal/cli/graph_test.go`, `TestGraphRefusals`. **Layer:** `odin`. **Size:** S.
**Depends on:** GE-T09.

- [ ] **Step 1:** write the tests in the style of `review_test.go`. Run `go test ./internal/cli -run TestGraph`.
      Expected: FAIL.
- [ ] **Step 2:** write `func (c *command) graph(args []string) int` after `review`, and add it to the table.
- [ ] **Step 3:** run `go test ./... && go vet ./...`. Expected: PASS. Write the docs.

---

### Task GE-T14: the check by hand, and pointers

**Files (in `yggdrasil`):** Create `docs/3-using/how-to/see-a-graph.md`. Modify the submodule pointers of
`gungnir` and `odin`, and `docs/2-engineering/specs/2026-12-08-graph-editor.md` (status, and what the check
found).

**Acceptance criteria:**

- [ ] **Founder:** opens `voluspa/software` with `ygg graph software`, in light and in dark mode, and finds on
      the map every stage, gate, loop, reviewer and way back the file holds (spec criterion 9).
- [ ] What the founder finds wrong or hard to read is a task of this plan or a line of the backlog before the
      slice is called done.
- [ ] The how-to says how to start the tool, what the map's shapes mean, and what the two parts of the verdict
      are.

**Named test:** none (a check by a person). **Layer:** `yggdrasil`. **Size:** S. **Depends on:** GE-T12, GE-T13.

- [ ] **Step 1:** build `ygg` with `scripts/ygg-build.sh`. **Step 2 (founder):** the check.
- [ ] **Step 3:** write the how-to, move the pointers, record the findings.

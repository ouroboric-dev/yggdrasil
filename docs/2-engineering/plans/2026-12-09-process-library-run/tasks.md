---
title: Process library tasks, slice 1 (resolve and run)
status: draft
date: 2026-12-09
related: [plan.md, ../../specs/2026-12-09-process-library.md, ../../../1-product/design/2026-12-09-process-library-design.md]
style: spec
---

# Process library tasks, slice 1 (resolve and run)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for
> tracking. Steps marked **founder** are done by the founder, never by an agent.

**Goal:** `ygg run --graph voluspa/software` runs `software` built from parts, at pinned commits, with parameters,
and every session gets today's prompt. **Architecture:** spec §1: Gungnir's resolver turns parts into a flat
schema-2 graph; Odin writes it as a process pack in the run folder and runs it with today's machinery. **Tech
stack:** Go (gungnir, odin, jormungandr, voluspa), YAML, JSON Schema, git. **Spec:**
[2026-12-09-process-library.md](../../specs/2026-12-09-process-library.md). Global constraints and review focus:
[plan.md](plan.md).

Every task starts from its repository's `origin/main`, on a branch, test first (run it, see it fail, then make it
pass), and ends with a pull request opened by `scripts/pr-open.sh`. That last step is not repeated below. A task in
a repository after Gungnir first bumps `gungnir` to the merged commit it needs. Sizes: S is under 100 changed lines,
M is 100 to 400, L over 400.

## Tasks

### Task PL-T01: library, step and loop contracts, and HashTree

**Files (in `gungnir`):** Create `schema/library.go`, `schema/library.schema.json`, `schema/step.go`,
`schema/step.schema.json`, `schema/loop.go`, `schema/loop.schema.json`, `schema/params.go`, `schema/hashtree.go`,
and their `_test.go`. Modify `docs/architecture.md`.

**Interfaces, produces:**

```go
type Level string
const (LevelStep Level = "steps"; LevelLoop Level = "loops"; LevelGraph Level = "graphs")
const LibraryFile = "library.yaml"
type Library struct { Name string `yaml:"name"`; Levels []Level `yaml:"levels"` }
func ParseLibrary(file string, data []byte) (*Library, error)
func (l *Library) Holds(lv Level) bool
func ManifestFile(lv Level) string // "step.yaml", "loop.yaml", "graph.yaml"

type Ref struct{ Library, Part string }
func ParseRef(s string) (Ref, error) // "<library>/<part>"; the part name holds no "--"
func (r Ref) String() string

type ParamKind string // count, duration, tokens, role, switch, step, steps, loop, graph
type Param struct {
	Kind    ParamKind `yaml:"kind"`
	Default any       `yaml:"default"`
	Min     *int      `yaml:"min"`
	Max     *int      `yaml:"max"`
	Sets    string    `yaml:"sets"`
}
func (p Param) Value(v any) (any, error) // a value of p's kind, normalised: int, Duration, string, bool, []string

type Step struct { /* spec §3.2's keys */ Params map[string]Param `yaml:"params"` }
func ParseStep(file string, data []byte) (*Step, error)
type LoopReviewer struct{ ID string `yaml:"id"`; Step string `yaml:"step"` }
type Loop struct { /* spec §3.3's keys */ Switches map[string]bool `yaml:"switches"`; Params map[string]Param `yaml:"params"` }
func ParseLoop(file string, data []byte) (*Loop, error)

func HashTree(fsys fs.FS, dir string) (string, error) // odin/internal/realm's format
```

**Acceptance criteria:**

- [ ] Each manifest is parsed strictly against its schema; unknown keys, a bad name, a non-semver version, a
      level listed twice are refused.
- [ ] A step or loop parameter whose `sets` is outside spec §3.5's list for its part, or whose kind does not fit the
      field, is refused: "parameter NAME of PART sets FIELD, which no parameter may set". A field that is
      both written and `sets` by a parameter is refused.
- [ ] A loop's `implementer` is `leaf` or a valid ref; its reviewers' ids are unique.
- [ ] `HashTree` of a folder equals `odin/internal/realm`'s hash of the same folder (a fixture hash copied from an
      Odin test, with its source named in a comment).

**Named tests:** `TestALibraryListsTheLevelsItHolds`, `TestAStepIsAnAgentNodeWithoutItsPlace`,
`TestALoopKeepsItsCheckLadderOutOfReach`, `TestNoParameterSetsAGuardrail` (table: `gate`, `checks`, `realm`, `input`,
`output`, `prompt`, `scratch`, `when`), `TestHashTreeMatchesTheRealmHash`. **Layer:** `gungnir`. **Size:** M.
**Depends on:** nothing.

- [ ] **Step 1:** write the five tests with fixtures under `schema/testdata/parts/`; run `go test ./schema/`; see
      them fail to compile.
- [ ] **Step 2:** write the schemas and the parse functions; run the tests to green; run `go vet ./...`.

---

### Task PL-T02: graph parts and parameter declarations

**Files (in `gungnir`):** Create `schema/graph_part.go`, `schema/graph-part.schema.json`, `schema/graph_part_test.go`.

**Interfaces, consumes:** PL-T01's `Ref`, `Param`. **Produces:**

```go
const GraphPartSchema = 3
type GraphPart struct {
	Name, Version string; Schema int
	Serves      []string        `yaml:"serves"`       // required, non-empty, each gungnir.ValidRealm
	DesignInput bool            `yaml:"design_input"`
	Inputs      []string        `yaml:"inputs"`
	Outputs     []string        `yaml:"outputs"`
	Params      map[string]Param `yaml:"params"`
	Nodes       []PartNode      `yaml:"nodes"`
}
// PartNode is an inline node (every schema-2 key, unchanged) or a use (spec §3.4). Its body is []PartNode.
type PartNode struct { /* Node's keys; Step, Loop, Graph string; With map[string]any; Bind map[string]string */ }
func (n PartNode) Use() (Level, Ref, bool)
func ParseGraphPart(file string, data []byte) (*GraphPart, error)
```

**Acceptance criteria:**

- [ ] An inline node accepts exactly the keys schema 2 accepts for its kind and place (bodies included).
- [ ] A use accepts only spec §3.4's keys; a use with `prompt`, `gate`, `checks` or `kind` is refused, naming the key.
- [ ] A use of a step or a loop has an `id`; a graph use may omit it. No id or part name holds `--`.
- [ ] A graph parameter's `sets` path is checked for its form here (ids and dots, then a field of spec §3.5's graph
      list or a parameter name); whether it reaches a node is the resolver's (PL-T08).

**Named tests:** `TestAGraphPartAcceptsEveryInlineNodeOfSchemaTwo` (it parses the nodes of a copy of
`voluspa/software/graph.yaml` with `schema: 3` and `serves` added), `TestAUseCannotChangeWhatItsPartFixes`,
`TestDoubleDashIsReservedForIncludes`, `TestAGraphParameterNamesAPathAndAField`. **Layer:** `gungnir`. **Size:** M.
**Depends on:** PL-T01.

- [ ] **Step 1:** the tests, red. **Step 2:** the schema and parser, green; `go vet ./...`.

---

### Task PL-T03: input names

**Files (in `gungnir`):** Modify `schema/graph.go`, `schema/graph.schema.json`, `schema/graph_types.go`,
`schema/about.go` (the sentence of `input_names`), tests beside them.

**Produces:**

```go
// on Node and on Reviewer:
InputNames map[string]string `yaml:"input_names,omitempty"`
func (n Node) InputName(id string) string
func (r Reviewer) InputName(id string) string
```

**Acceptance criteria:**

- [ ] `input_names` is allowed on agent, loop and reviewer, in bodies too; each key is an entry of `input` (or the
      node's `reviews`), each key and value matches the id pattern; otherwise refused.
- [ ] `CheckPrompts` checks a prompt's backticked inputs against `InputName` of each input.
- [ ] Every legacy graph parses and checks as before (the existing tests pass unchanged).

**Named tests:** `TestAnInputNameIsWhatThePromptCallsTheInput`, `TestCheckPromptsReadsInputNames`. **Layer:**
`gungnir`. **Size:** S. **Depends on:** nothing.

- [ ] **Step 1:** the tests, red. **Step 2:** the fields, schema and checks, green; the whole module's tests green.

---

### Task PL-T04: the process record and its fingerprint

**Files (in `gungnir`):** Create `schema/process.go`, `schema/process.schema.json`, `schema/process_test.go`. Modify
`schema/contract.go` (`ContractProcess = "ygg.process/v1"`, the schema-name map, `Contracts()`), `schema/about.go`.

**Produces:**

```go
type ProcessPart struct{ Ref string; Level Level; Version, Commit, SHA256 string }
type ProcessParam struct{ Path string; Value any; Layer string } // run, factory, graph, part
type Process struct {
	Schema, Graph, Version string; Local bool
	Parts []ProcessPart; Params []ProcessParam; Sources map[string][]string
	FlatSHA256, SkillsSHA256, Fingerprint string
}
func ProcessFingerprint(p Process) string // spec §3.8
func (p *Process) Check() error
```

**Acceptance criteria:**

- [ ] JSON field names are spec §3.8's; `Decode[Process]` validates and checks; parts and params must be sorted.
- [ ] The fingerprint ignores commits, versions and layers, and changes with any part hash, value, flat hash or
      skills hash.

**Named tests:** `TestTheFingerprintIsTheProcessNotWhereItCameFrom`, `TestAProcessRecordValidates`. **Layer:**
`gungnir`. **Size:** S. **Depends on:** PL-T01.

- [ ] **Step 1:** the tests, red. **Step 2:** the type, schema and function, green.

---

### Task PL-T05: `factory.yaml` and `umbrella.yaml` fields

**Files (in `gungnir`):** Modify `schema/factory.go`, `schema/factory.schema.json`, `schema/umbrella.go`,
`schema/umbrella.schema.json`, tests beside them.

**Produces:**

```go
// Factory:
Libraries    map[string]LibraryDir     `yaml:"libraries"`
Params       map[string]map[string]any `yaml:"params"`        // by graph ref
DefaultGraph string                    `yaml:"default_graph"` // slice 2 reads it
type LibraryDir struct{ Dir string `yaml:"dir"`; Writable bool `yaml:"writable"` }
// Umbrella:
Libraries map[string]string `yaml:"libraries,omitempty"` // name -> 40 hex
```

**Acceptance criteria:**

- [ ] A library name is `gungnir.ValidRealm`; `dir` is clean, absolute, not `/`; a `params` key is a ref; a pin is 40
      lower-case hex. Each is refused otherwise, with the key named.
- [ ] An umbrella with both `graph:` and `libraries:` is refused: "a project is built with a graph pack or with
      libraries, not both".

**Named tests:** `TestFactoryNamesLibrariesAndParams`, `TestAnUmbrellaPinsLibrariesAtCommits`. **Layer:** `gungnir`.
**Size:** S. **Depends on:** nothing.

- [ ] **Step 1:** the tests, red. **Step 2:** the fields and checks, green.

---

### Task PL-T06: `gungnir/process`, steps and loops in a graph

**Files (in `gungnir`):** Create `process/process.go`, `process/read.go`, `process/expand.go`, `process/*_test.go`,
`process/imports_test.go`, `process/testdata/`.

**Interfaces, consumes:** PL-T01 to PL-T03. **Produces:** spec §3.7's `Library`, `Request`, `Resolved`, `Resolve`.
This task fills `Flat`, `FlatYAML`, `Files`, `Name`, `Version`, `DesignInput`, `Serves`, and `Record.Parts`.

**Acceptance criteria:**

- [ ] A graph of inline nodes resolves to itself (field for field) with no `Files` beyond its prompts.
- [ ] A step use becomes an agent node with the step's fields and the use's `id`, `reviews`, `repo`; a loop use
      becomes a loop node: `implementer: leaf` gives `realm: leaf`, reviewers from their steps; prompts are written
      under `parts/<library>/<level>/<part>/<file>`.
- [ ] Input names bind by `bind` or by scope; an unbound name is refused, naming the part and the name.
- [ ] The level order, a missing library or part or file, a link or a non-regular file, and the limits (1 MiB
      manifest, 5000 files, 64 MiB) are refused, each naming the part.
- [ ] `Flat` is `FlatYAML` parsed back with `schema.ParseGraph`, and `CheckPrompts` passes on `Files`.
- [ ] The same request gives the same bytes twice.

**Named tests:** `TestAGraphOfInlineNodesResolvesToItself`, `TestAStepUseBecomesAnAgentNode`,
`TestALoopUseBecomesALoopWithItsReviewers`, `TestAnInputNameBindsByBindOrByScope`,
`TestALoopCannotReferenceAGraph`, `TestALibraryPartMustBeRegularFilesWithinLimits`,
`TestResolveIsDeterministic`, `TestProcessImportsNothingButGungnirAndYAML`. **Layer:** `gungnir`. **Size:** L.
**Depends on:** PL-T02, PL-T03.

- [ ] **Step 1:** the tests on `fstest.MapFS` libraries, red. **Step 2:** `Resolve` for inline nodes and uses,
      green. **Step 3:** `go vet ./...`; the module's tests green.

---

### Task PL-T07: included graphs and ids

**Files (in `gungnir`):** Create `process/include.go`, its tests. Modify `process/expand.go`.

**Interfaces, produces:** `Resolved.Record.Sources`; `InputNames` written where a name differs from its id.

**Acceptance criteria:**

- [ ] A graph use with no `id` adds its nodes with their ids; with an `id` X, with `X--<id>`, nested uses
      composing. Two nodes with one resolved id are refused, naming both sources.
- [ ] Inside an include, a node reads its scope, the include's `inputs` (bound at the use) and built-ins; the
      including scope reads only its `outputs`, under their ids. `back_to`, `reruns`, `reviews`,
      `deviation_from`, `from`, `over` that leave their part are refused.
- [ ] An include cycle is refused with the chain. A top graph with `inputs` or `outputs` is refused.
- [ ] `Sources` names, for each resolved id and each reviewer's session key, the chain of parts.

**Named tests:** `TestAnIncludeWithoutAnIDKeepsItsIDs`, `TestAnIncludeWithAnIDPrefixesItsNodesAndKeepsTheirPrompts`
(spec criterion 3, on a fixture `ui-design`), `TestAnIncludedGraphIsReadOnlyThroughItsBoundary`,
`TestAnIncludeCycleIsRefused`, `TestEveryNodeNamesItsSource`. **Layer:** `gungnir`. **Size:** M. **Depends on:**
PL-T06.

- [ ] **Step 1:** the tests, red. **Step 2:** includes, ids, boundary and sources, green.

---

### Task PL-T08: parameters and the record

**Files (in `gungnir`):** Create `process/params.go`, its tests. Modify `process/process.go`.

**Interfaces, consumes:** PL-T04's `Process`. **Produces:** `Resolved.Record` with `Params`, `Graph`, `Version`,
`Local`, `FlatSHA256` (skills and fingerprint are Odin's, PL-T12).

**Acceptance criteria:**

- [ ] Spec §3.5's order: for the top graph's parameters `Run`, then `Factory`, then the default; inside, a use's
      `with`, then the graph parameter whose `sets` reaches it, then the part's default. Each recorded with its
      layer and full path.
- [ ] `Run` or `Factory` naming an undeclared parameter is refused, listing the graph's parameters; a value outside
      its kind or bounds is refused, naming part, parameter and layer; a `with` on a parameter its graph exposes is
      refused ("a value is either fixed or exposed").
- [ ] A `graph` parameter whose value holds fewer gates (counted by approval point, on the resolved graphs) than its
      default is refused, naming the missing gate.
- [ ] `steps` values set a loop's reviewers with ids from the part names; a `switch` naming an engine switch not in
      the request's list is refused (`Request` gains `Switches []string`, from `jormungandr.Switches()`; empty in
      this slice).

**Named tests:** `TestTheNearestLayerWinsForAGraphsParameters`, `TestAGraphFixesWhatItDoesNotExpose`,
`TestAValueIsParsedByItsKindAndBounds`, `TestAGraphParameterCannotDropAGate`,
`TestReviewersSetByAParameterTakeTheirStepsNames`. **Layer:** `gungnir`. **Size:** M. **Depends on:** PL-T04,
PL-T07.

- [ ] **Step 1:** the tests, red. **Step 2:** parameters and the record, green.

---

### Task PL-T09: the session tool knows `ygg.process/v1` (conditional)

**Files (in `gleipnir`):** the session tool's table of contracts, as GE-T03b changed it.

Only if Odin's guard that holds the session tool's table to Gungnir's `Contracts()` fails after the bump to PL-T08's
Gungnir. Otherwise this task is closed with a note in PL-T12's pull request.

**Named test:** the existing guard. **Layer:** `gleipnir`. **Size:** S. **Depends on:** PL-T08.

---

### Task PL-T10: input names in prompts and task copies

**Files (in `odin`):** Modify `internal/engine/prompt.go` (`promptFor`, the 96 KiB file name),
`internal/plan/expand.go`, tests beside them. Bump `gungnir` to PL-T03's commit.

**Acceptance criteria:**

- [ ] `## Input: <InputName(id)>` heads each input section; a large input goes to `.ygg-inputs/<name>.md` or
      `inputs/<name>.md` by its name.
- [ ] `plan.Expand` renames `InputNames`' keys as it renames `input`, and keeps the values.
- [ ] With no `input_names`, every prompt is byte for byte what it was (the existing prompt tests pass unchanged).

**Named tests:** `TestAnInputIsHeadedByTheNameItsPromptUses`, `TestATaskCopyKeepsItsInputsNames`. **Layer:** `odin`.
**Size:** S. **Depends on:** PL-T03.

- [ ] **Step 1:** bump `gungnir`. **Step 2:** the tests, red. **Step 3:** the change, green; `go test ./...`.

---

### Task PL-T11: reading a library at a commit

**Files (in `odin`):** Create `internal/library/library.go`, `internal/library/library_test.go`.

**Produces:**

```go
func Head(dir string) (string, error)                 // the folder's HEAD commit, 40 hex
func Open(dir, commit string) (fs.FS, error)          // the tree at commit, read through git
func Has(dir, commit string) (bool, error)
```

**Acceptance criteria:**

- [ ] Git runs as `git --no-optional-locks -c core.hooksPath=/dev/null`, with `ls-tree -r -l -z` and
      `cat-file --batch`; nothing is checked out; a hook planted in the repo does not run.
- [ ] Only modes 100644 and 100755; a link, a submodule or another mode is refused with its path; 5000 files and
      64 MiB at most.
- [ ] A folder that is not a git work tree, or a commit it does not hold, is refused with the folder named.
- [ ] Reading at a commit ignores the working tree's changes.

**Named tests:** `TestALibraryIsReadAtItsCommitNotItsWorkingTree`, `TestALibraryRefusesLinksAndSubmodules`,
`TestReadingALibraryRunsNoHook`. **Layer:** `odin`. **Size:** M. **Depends on:** nothing.

- [ ] **Step 1:** the tests on repos made with `git init` in `t.TempDir()`, red. **Step 2:** the package, green.

---

### Task PL-T12: the process pack and the run

**Files (in `odin`):** Create `internal/run/process.go`, `internal/run/process_test.go`. Modify `internal/run/run.go`
(`Options`: `Set []string`, `Libraries map[string]string`; `Start`; `open` for resume), `internal/run/state.go`
(`ProcessSHA256` as JSON `process_sha256` and `Fingerprint` as JSON `fingerprint`, both omitted when empty),
`internal/realm/realm.go` (`func LoadPlain(dir string) (*Realm, error)`), `internal/cli/run.go` (`--graph`,
`--set`, `--library`). Bump `gungnir` to PL-T08's commit.

**Interfaces, consumes:** PL-T05, PL-T08, PL-T10, PL-T11. **Produces:** spec §3.9: the process pack at
`<run>/process/`, the pins, `run.json`'s two fields.

**Acceptance criteria:**

- [ ] `--graph` reads as spec §3.9: a configured library's ref is a library graph; anything else as today; `./`
      forces a path. Legacy runs refuse and pass word for word as before.
- [ ] A library graph is resolved from each library at the project's pin, else at `HEAD`; `--library name=dir` reads
      the folder as it is and pins nothing; the record says `local: true` then.
- [ ] Odin writes `pack.yaml`, `graph.yaml`, the `Files` and `process.json` (with `skills_sha256` from the run's
      skills record and `fingerprint`), loads the pack with `LoadPlain`, and runs `Prepare` on it.
- [ ] The first library run pins every library it read in one commit of `umbrella.yaml`, or refuses before any
      session when `umbrella.yaml` has changes, removing the run folder. A project with a graph pin refuses a
      library run, naming the pin.
- [ ] A resume reads the process pack, never the libraries, and refuses a pack whose hash differs from
      `process_sha256`.
- [ ] `--set` values are trimmed and parsed by kind; a name given twice is refused.

**Named tests:** `TestGraphNamesAPackALibraryGraphOrAFolder`, `TestALibraryRunWritesAndRunsItsProcessPack`,
`TestTheFirstLibraryRunPinsInOneCommitOrNotAtAll`, `TestALibraryRunReadsThePinnedCommit`,
`TestALocalLibraryPinsNothingAndSaysSo`, `TestAResumeReadsItsProcessPackNotTheLibrary`,
`TestAResumeRefusesAChangedProcessPack`, `TestSetValuesAreParsedByKind`. **Layer:** `odin`. **Size:** L.
**Depends on:** PL-T05, PL-T08, PL-T09, PL-T10, PL-T11.

- [ ] **Step 1:** bump `gungnir`. **Step 2:** the tests with scripted roles and a fixture library pair, red.
      **Step 3:** the process pack and the run, green; `go test ./...`.

---

### Task PL-T13: `record.json` and `ygg pin`

**Files (in `odin`):** Modify `internal/metrics/setup.go`, `internal/metrics/types.go`, `internal/metrics/record.go`;
create `internal/cli/pin.go`, `internal/cli/pin_test.go`. Bump `gungnir` if `run-record.schema.json` gains
`process` there (it does: the record's schema lives in Gungnir; make that change in a small Gungnir pull request
first, named in this task's pull request).

**Acceptance criteria:**

- [ ] `record.json` holds `process`: `graph`, `version`, `fingerprint`, `local`, `parts`, `params`; a legacy run's
      has none, and validates as before.
- [ ] `ygg pin [--project DIR] [--config FILE] <library> [<commit>]` moves the pin to the commit (default `HEAD`),
      refuses a commit the folder lacks and an `umbrella.yaml` with changes, commits `umbrella.yaml` alone ("Pin the
      library NAME at COMMIT12"), and prints the old and the new commit.
- [ ] A paused library run resumes on its process pack after `ygg pin` moved its library (spec criterion 7).

**Named tests:** `TestTheRecordCarriesTheProcess`, `TestPinMovesALibrarysPinInOneCommit`,
`TestARunInFlightIgnoresAPinMove`. **Layer:** `odin` (and `gungnir` for the record's schema). **Size:** M.
**Depends on:** PL-T12.

- [ ] **Step 1:** the Gungnir schema change and its test, merged. **Step 2:** the Odin tests, red. **Step 3:** the
      record and the command, green.

---

### Task PL-T14: the steps and the implement loop

**Files (in `jormungandr`):** Create `library.yaml` (`name: jormungandr`, `levels: [steps, loops]`),
`steps/<name>/step.yaml` and `steps/<name>/prompt.md` for the twelve steps of spec §3.12, `loops/implement/loop.yaml`,
`switches.go` (`func Switches() []string`, empty), `parts_test.go`. Bump `gungnir` to PL-T02's commit.

**Acceptance criteria:**

- [ ] Each `prompt.md` is a byte copy of its Voluspa prompt at the Voluspa commit named in the pull request, which
      holds the merged contract-input change. Each step's fields are those of its node or reviewer in that
      commit's `software/graph.yaml` (role, scratch, read_only, when, input, output, skills, limits).
- [ ] `implement` is spec §3.3's loop with the inputs of that commit's task loop (with `api_contract`), and
      parameters `attempts` and `reviewers`.
- [ ] Every manifest parses with Gungnir.

**Named tests:** `TestEveryPartParses`, `TestTheImplementLoopExposesAttemptsAndReviewersOnly`,
`TestThereAreNoSwitchesYet`. **Layer:** `jormungandr`. **Size:** M (prompt copies aside). **Depends on:** PL-T02;
the contract-input change merged in Voluspa.

- [ ] **Step 1:** bump `gungnir`; the tests, red. **Step 2:** copy the prompts with `cp`, never by retyping; write
      the manifests; green.

---

### Task PL-T15: the graphs `software` and `ui-design`

**Files (in `voluspa`):** Create `library.yaml` (`name: voluspa`, `levels: [graphs]`), `graphs/software/graph.yaml`,
`graphs/ui-design/graph.yaml`, `graphs_test.go`. Bump `gungnir` to PL-T02's commit. `software/` is not touched.

**Acceptance criteria:**

- [ ] `ui-design` holds `ui-outline` and `ui-recipes` (step uses), the fanout `ui-design` with `ui-screen` (a step
      use in its body), `ui-gate` and `ui-docs` (inline), `inputs: [spec]`, `outputs: [ui-design]`, `serves:
      [midgard-react]`, `design_input: true`.
- [ ] `software` uses the steps, includes `voluspa/ui-design` with no id, uses `jormungandr/implement` in its
      foreach body with no `with`, keeps every gate, publish, tasks, init, merge, pointer and grade node inline as in
      `software/graph.yaml`, and has `serves: [midgard-react, helheim-go]`, `design_input: true`, and no params in
      this slice.
- [ ] Both parse with `ParseGraphPart`; every use names a part by a ref of `jormungandr` or `voluspa`.

**Named tests:** `TestTheLibraryGraphsParse`, `TestSoftwareKeepsEveryGateInline`. **Layer:** `voluspa`. **Size:** S.
**Depends on:** PL-T02, PL-T14.

- [ ] **Step 1:** bump `gungnir`; the tests, red. **Step 2:** the graphs, green.

---

### Task PL-T16: the proofs

**Files (in `odin`):** Create `internal/cli/process_proof_test.go`. Bump `jormungandr` if Odin's module needs
`Switches()`.

**Acceptance criteria (spec criteria 1, 2 and 9):**

- [ ] `process.Resolve` of `voluspa/software`, with `voluspa` and `jormungandr` read as folders beside Odin, equals the
      legacy `voluspa/software/graph.yaml` field by field, except each `prompt`, whose file has the same bytes.
- [ ] The real-realms scripted run on the legacy pack and on `voluspa/software` from libraries: same ledger names in
      the same order, same gate stops and outcomes, and each session's assembled prompt byte for byte the same.
- [ ] `ygg graph --run <id>` serves the library run's view, and the run view places every ledger name.

**Named tests:** `TestTheSoftwareGraphFromPartsResolvesToTheLegacyGraph`,
`TestTheRealRealmsBuildTheSameProductFromPartsAsFromThePack`, `TestTheWatchPageShowsALibraryRun`. **Layer:** `odin`.
**Size:** M. **Depends on:** PL-T13, PL-T15.

- [ ] **Step 1:** the tests, red until the parts exist. **Step 2:** run them in the umbrella (they skip without
      `voluspa` and `jormungandr` beside Odin); the pull request says where they ran and with which commits.

---

### Task PL-T17: docs, pointers and the founder's check

**Files (in `yggdrasil`):** Create `docs/3-using/how-to/build-a-process-from-parts.md`. Modify
`docs/3-using/operations/README.md` ("Name a graph": libraries, pins, `--set`, `--library`, `ygg pin`),
`docs/2-engineering/backlog.md` (Q4 and Q5 of yggdrasil#210, if not yet filed), the spec's status, and the
pointers of `gungnir`, `odin`, `jormungandr` and `voluspa`.

**Acceptance criteria:**

- [ ] The how-to takes an operator from `factory.yaml`'s `libraries` to a run of `voluspa/software`, a `--set`, a
      `--library` and a pin move, with the output they see.
- [ ] Pre-commit passes; the pointers are the merged commits of PL-T01 to PL-T16.
- [ ] **Founder:** runs a smoke with `voluspa/software` from libraries (`ouroboric/scripts/ygg-smoke-realms.sh`, or by
      hand) and watches it with `ygg graph --run`; the slice is done when it reads as a run of `software` does today.

**Named test:** none (docs). **Layer:** `yggdrasil`. **Size:** S. **Depends on:** PL-T16.

---
title: Change graph tasks (self-hosting stage 1, part 1)
status: draft
date: 2026-12-12
related: [plan.md, ../../specs/2026-12-12-change-graph.md, ../../../1-product/design/2026-12-11-change-graph-design.md]
style: spec
---

# Change graph tasks (self-hosting stage 1, part 1)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for
> tracking. Steps marked **founder** are done by the founder, never by an agent.

**Goal:** the released factory runs `voluspa/change` on a fresh clone of itself and the hidden suite grades what it
built. **Architecture:** spec §1: a new library graph reuses the software graph's plumbing; three new planner steps
read a copy of the project (a new built-in source), write two new contracts and a plan, and publish them into the
project's change folder; a new realm checks Go tools. **Tech stack:** Go, Bash, YAML, JSON Schema, git, a rootless
container engine. **Spec:** [2026-12-12-change-graph.md](../../specs/2026-12-12-change-graph.md). Global constraints,
risks and review focus: [plan.md](plan.md).

Every task starts from its repo's `origin/main`, on a branch, test first (run it, see it fail, then make it pass). It
runs the repo's whole suite and `uvx pre-commit run --all-files`, and ends with a pull request opened by
`ouroboric/scripts/pr-open.sh`. Those steps are not repeated below. Sizes: S is under 100 changed lines, M is 100 to
400, L over 400.

## Gungnir

### Task CG-T01: the contracts `ygg.proposal/v1` and `ygg.delta/v1`

Layer `gungnir`. Size M. Depends on: nothing. Guarded path: `schema/**`.

**Files:** Create `schema/proposal.go`, `schema/proposal.schema.json`, `schema/delta.go`, `schema/delta.schema.json`,
`schema/change_contracts_test.go`, and the corpus `schema/testdata/changes/{ok,bad}/<case>.json`. Modify
`schema/contract.go` (the two constants, `schemaNames`, `Contracts()`), `schema/testdata/reasons.json` (one reason per
bad case, keys `proposal-bad.<case>` and `delta-bad.<case>`), `docs/architecture.md`.

**Interfaces, produces:**

```go
const ContractProposal Contract = "ygg.proposal/v1"
const ContractDelta    Contract = "ygg.delta/v1"

type Proposal struct {
	Title, Slug, Why                        string
	Changes, Unchanged, Leaves, Success, Risks []string
	Decisions     []Decided   // as ygg.design/v1
	OpenQuestions []Question  // as ygg.design/v1
	Blocked *gungnir.Blocked
	Notes   []string
}
func (p Proposal) Check() error // what the schema cannot say: leaves unique

type Requirement struct{ ID, Kind, Where, Text, Was, Why string } // Kind: "added", "modified", "removed"
type Delta struct {
	Title        string
	Requirements []Requirement
	Leaves       []string
	Blocked      *gungnir.Blocked
	Notes        []string
}
func (d Delta) Check() error // ids unique, leaves unique, a leaf is relative with no "..", not "."
```

JSON names are snake case (`open_questions`). `Contracts()` appends the two after `ContractScenarios`, so the existing
order holds.

- [ ] **Test first, `TestTheChangeContractsCorpus`:** every `ok` case decodes with `Decode[Proposal]` or
  `Decode[Delta]`; every `bad` case is refused with exactly its reason in `reasons.json`. The bad cases, one each:
  a slug with a capital or 61 characters; empty `changes`, `unchanged`, `leaves`, `success`; a requirement id `R1000`
  or `r1`; two requirements `R1`; a kind `changed`; `added` without `text`; `added` with `was`; `modified` without
  `was`; `removed` with `text`; `removed` without `why`; a leaf `.`, `../x`, `/abs`, and a leaf given twice; an
  unknown field.
- [ ] **Test, `TestEveryContractHasASchema`** (exists) passes with the two new contracts.
- [ ] Build: the schemas carry the field rules (`if`/`then` for the kinds), and `Check` carries uniqueness and the path
  rule. Run `go test ./...`.
- [ ] Commit: `schema: ygg.proposal/v1 and ygg.delta/v1 (change graph CG-T01)`.

### Task CG-T02: the source `project` and the publish layout

Layer `gungnir`. Size M. Depends on: nothing; message the peer first (it changes `schema/graph.go` in CS-T11c).
Guarded path: `schema/**`.

**Files:** Modify `schema/graph_types.go` (`SourceProject`, `BuiltinSources()`, `CheckTypes`), `schema/graph.go`
(`Node.Layout`, the publish rules in `checkNodeAlone`). Create `schema/change_graph_test.go`.

**Interfaces, produces:**

```go
const SourceProject = "project" // a copy of the project's committed files, for a scratch agent
type PublishLayout string // built as PublishLayout: schema/ui.go already has a Layout
const (LayoutDocs PublishLayout = "docs"; LayoutChange PublishLayout = "change")
// Node: Layout PublishLayout `yaml:"layout,omitempty"` — publish only; empty is LayoutDocs
```

`BuiltinSources()` appends `project` at the end.

- [ ] **Test first, `TestTheSourceProjectIsAScratchAgentsOnly`:** a scratch agent with input `project` type-checks; a
  loop, a reviewer and a non-scratch agent with it are each refused, naming the node and `project`; a node with id
  `project` is refused as a built-in source's name.
- [ ] **Test first, `TestThePublishLayout`:** `layout: change` on a publish of a `ygg.proposal/v1`, `ygg.delta/v1` or
  `ygg.plan/v1` node passes when the graph holds exactly one node, anywhere (bodies included), whose output is
  `ygg.proposal/v1`, and it comes before the publish (as built: Odin finds "the one" node); refused: `layout: change`
  with no such node, with two (a second one after the publish or in a body included), with the proposal node after
  the publish, on a publish of `ygg.design/v1`, `layout: elsewhere`,
  and `layout` on a node that is not a publish. `layout: docs` and no layout publish as today.
- [ ] **Test:** `software`'s resolved graph and process fingerprint are unchanged (the existing fingerprint test).
- [ ] Commit: `schema: the source project and the publish layout change (CG-T02)`.

### Task CG-T03: the unbound input

Layer `gungnir` (`process/`, `schema/graph.go`). Size S. Depends on: nothing; message the peer first. Guarded path:
`schema/**`.

**Files:** Modify `process/expand.go` (`bind`), `schema/graph.go` (`Node.Unbound`, `Reviewer.Unbound`), `CheckTypes`
in `schema/graph_types.go`. Test in `process/resolve_test.go`.

**Interfaces, produces:** ``Unbound []string `yaml:"unbound,omitempty"` `` on `Node` and `Reviewer`. `bind` returns
the input without a name whose bind value is empty (YAML `null`, `~`), and the list of those names.

- [ ] **Test first, `TestAUseMayLeaveAnInputUnbound`:** a graph using `jormungandr/implement` with
  `bind: {ui-design: null}` and no `ui-design` node resolves; the loop's `input` lacks `ui-design` and its `unbound`
  is `[ui-design]`; the reviewers `spec-compliance` and `quality` have `unbound: [ui-design]`, and `simplicity` has
  none; the flat YAML writes `unbound:` and parses back equal.
- [ ] **Test, the refusals:** `bind: {date: null}` (a built-in source) and `bind: {nothing: null}` (a name the part
  does not read) are refused with the existing words; `CheckTypes` refuses a name that is both in `input` and
  `unbound`.
- [ ] **Test:** every existing resolve test, and `software`'s fingerprint, unchanged.
- [ ] Commit: `process: a use may leave an input unbound (CG-T03)`.

## Gleipnir

### Task CG-T04: the session tool knows the two contracts

Layer `gleipnir`. Size M. Depends on: CG-T01, and the CS-T09 review follow-up merged (it changes the same file).
Guarded path: `sandbox/**`.

**Files:** Modify `sandbox/assets/ygg-submit.mjs` (the `CONTRACTS` table, one marked section of rules for the two
contracts), `go.mod`/`go.sum` (the Gungnir pin past CG-T01). Create `sandbox/change_contracts_test.go`.

- [ ] **Test first, `TestTheSessionToolAgreesOnTheChangeContracts`:** Gungnir's `schema/testdata/changes/` corpus
  (read from the pinned module) runs through `Decode` and through `ygg-submit check`; each `ok` case passes both, each
  `bad` case is refused by both, rule reasons word for word, schema reasons at the same JSON pointer (as CS-T09's
  test does).
- [ ] **Test:** Odin's guard shape holds: the `CONTRACTS` table lists every contract of the pinned Gungnir.
- [ ] Commit: `ygg-submit knows ygg.proposal/v1 and ygg.delta/v1 (CG-T04)`.

## The realm `nidavellir-go`

### Task CG-T05 (founder): create the repo

- [ ] **founder:** `new-repo.sh --org ouroboric-dev nidavellir-go "The Nidavellir realm for Go command-line and desktop
  tools"`, then add it to the pr-bot as the after-create message says.

### Task CG-T06: the pack, the image and the ladder

Layer `nidavellir-go`. Size L (most of it copied from `helheim-go`, at a commit its header names). Depends on: CG-T05.

**Files:** Create `pack.yaml`, `devcontainer/Containerfile`, `devcontainer/checks/{go-static,go-unit,go-tdd,go-deps,
go-security,docs}.sh`, `devcontainer/checks/lib/{result.sh,godeps.go}`, `devcontainer/checks/config/{golangci.yml,
deps-policy.json}`, `prompts/implementer.md`, `templates/tool/{AGENTS.md,go.mod,main.go,main_test.go,.gitignore}`,
`pack_test.go`, `checks_test.go`, `containerfile_test.go`, `template_test.go`, `testdata/checks/...`,
`docs/architecture.md`, `guardrails.yaml` (guards `devcontainer/checks/**` and `pack.yaml`).

**Interfaces, produces:** `pack.yaml` as spec §3.8: `name: nidavellir-go`, `version: 0.1.0`; checks `static`, `unit`,
`tdd`, `deps`, `security`, `docs` (the `accept` entry comes in CG-T07); `leaf.template: templates/tool`;
`leaf.implementer: prompts/implementer.md`; `leaf.checks: [static, unit, tdd, deps, security, docs]`; no `contract`,
no `needs`; `sandbox.build: devcontainer`, the egress of spec §3.8.

- [ ] **Test first:** `TestThePackLoads` (Gungnir's `ParsePack` accepts it and it lists exactly those checks);
  `TestEachCheckOnItsFixtures` (for each check, a passing and a failing fixture module under `testdata/checks/<check>/`,
  with the failure's typed result: a `go vet` finding, a failing test, code with no test change, a new module
  dependency, a known vulnerability from a pinned fixture database, a markdown fault); `TestStaticReadsTheLeafsOwnLintConfig`
  (a leaf with `.golangci.yml` that disables a linter passes where the realm's default fails);
  `TestTheChecksRunInModuleMode` (a fixture with a `go.work` beside it builds as `GOWORK=off`);
  `TestTheImagePinsWhatHelheimPins` (the Go base image digest equals `helheim-go`'s; no sqlc, oasdiff, vacuum or
  ygg-authz); `TestTheTemplatePassesItsOwnLadder`.
- [ ] Build: copy the checks from `helheim-go`, drop the API parts (`YGG_CONTRACT_SHA256`, `YGG_OPERATIONS`, OpenAPI,
  sqlc), and set `GOWORK=off` in each script.
- [ ] `prompts/implementer.md`: `helheim-go`'s, without the API and contract paragraphs, with a line that the leaf is a
  Go module pinned by version by its siblings, so a change that needs a sibling's new code answers `blocked`.
- [ ] Commit: `nidavellir-go 0.1.0: the pack, the image and the ladder (CG-T06)`.

### Task CG-T07: `accept`, and the baseline on the engine leaves

Layer `nidavellir-go`. Size M. Depends on: CG-T06.

**Files:** Create `devcontainer/checks/accept-go.sh`, `scripts/baseline.sh`, `accept_test.go`, `baseline_test.go`.
Modify `pack.yaml` (`accept`, `sandbox.acceptance` on the same build), `devcontainer/Containerfile` if needed.

**Interfaces, produces:** `accept: [/opt/ygg/checks/accept-go.sh]`. It runs at the snapshot's root, reads the leaf
paths from `.gitmodules` (`git config -f .gitmodules --get-regexp '\.path$'`), keeps those whose folder in the snapshot
holds a `go.mod` (an unlisted submodule is an empty folder there), and runs `GOWORK=off go build ./...` and
`GOWORK=off go vet ./...` in each. Its typed result names the leaf and the first error.
`scripts/baseline.sh <yggdrasil umbrella>` runs every rung of the ladder, in the built image, on
`engine/{gungnir,odin,gleipnir,jormungandr}` at the commits the umbrella records, and prints one PASS or FAIL line per
leaf and rung.

- [ ] **Test first, `TestAcceptBuildsEachListedGoLeaf`:** a fixture snapshot with two Go leaves passes; one whose
  second leaf fails `go vet` fails naming that leaf; an empty submodule folder is skipped; a `go.work` at the root is
  ignored.
- [ ] **Test, `TestTheBaselinePassesOnTheEngineLeaves`:** runs `scripts/baseline.sh` when `YGG_UMBRELLA` names a
  yggdrasil checkout and a container engine answers; skipped otherwise, with the reason. Run it locally and paste its
  output into the pull request.
- [ ] Every rung must PASS on the four leaves. A rung that fails on code the factory did not write is fixed in the
  realm (a rule that does not fit tools) or in the leaf, by that leaf's own pull request first, never by loosening a
  check without saying so in the pull request.
- [ ] Commit: `nidavellir-go: accept and the engine baseline (CG-T07)`.
- **As ruled (2026-12-12/13):** the first baseline gave 13 PASS and 11 FAIL. The leaves' own pull requests add a
  `.golangci.yml` (B-407), bump `golang.org/x/text` to 0.42.0 (gungnir, jormungandr), rename odin's
  `docs/serpent/README.md`, and make two timing tests robust under a full `-race` run (odin's status watch, gleipnir's
  egress start). The realm accepts `ouroboric-dev` pseudo-versions (B-408) and carries node, npm and
  `registry.npmjs.org` (spec §8). The baseline runs again once yggdrasil records the leaves' new commits.

### Task CG-T08: the realm's submodule in yggdrasil

Layer `yggdrasil`. Size S. Depends on: CG-T07.

**Files:** `.gitmodules`, `realms/nidavellir-go` (gitlink at its `main`). `umbrella.yaml` does not change: it already
pins `nidavellir-go` `0.1.0` for the engine leaves. If `ouroboric/scripts/lib/ygg-leaf.sh` holds a fixed list of
leaves, add the realm there in an `ouroboric` pull request with its test.

- [ ] **Test:** `check-standards` passes on the branch (the `lint` job); `ygg doctor --project <umbrella>` (from a fresh
  build) finds the realm of every listed leaf.
- [ ] Commit: `realms/nidavellir-go: the realm of the engine leaves (CG-T08)`.
- **Split (2026-12-12):** the first half, listing the realm at its first commit, merged as yggdrasil#277, so the realm's
  `AGENTS.md` names its full chain from its first pull request. This task moves the pointer to the released realm and
  runs the `ygg doctor` check.

## Odin

### Task CG-T09: the input `project`

Layer `odin`. Size M. Depends on: CG-T02 and CG-T04 merged, and the peer's CS-T15 merged (Odin's first Gungnir pin past
CS-T11 carries the `scenarios` gate row). Message the peer first: CS-T16 also changes how scratch inputs are written.

**Files:** Create `internal/run/project.go`, `internal/run/project_test.go`, `internal/engine/project_test.go`. Modify
`internal/snapshot/` (a size count), `internal/engine/scratch.go` (`seedScratch` takes a context and writes the copy),
`internal/engine/inputs.go` (the section), `go.mod`/`go.sum` (Gungnir and Gleipnir pins).

**Interfaces, produces:**

```go
// internal/snapshot
func Size(ctx context.Context, sources []Source) (bytes int64, files int, err error) // from git ls-tree -r -l at each Rev
// internal/run
const MaxProjectBytes = 64 << 20
const MaxProjectFiles = 10000
type ProjectTooLargeError struct{ Bytes int64; Files int }
func (r *Run) ExportProject(ctx context.Context, dst string) (umbrellaCommit string, leaves map[string]string, err error)
// internal/engine
const projectFolder = "project" // project/ in a scratch workspace, beside out/ and design/; never under inputs/, which promptFor empties
func seedScratch(ctx context.Context, r *run.Run, n schema.Node) error
```

`ExportProject` measures with `snapshot.Size` first and returns `*ProjectTooLargeError` above either cap, then calls
`snapshot.Export` over `snapshotSources(ctx, nil)`, with no release. The section's words are spec §3.3's.

- [ ] **Test first, `TestTheProjectCopyHoldsOnlyCommittedFilesOfListedLeaves`:** a project with an untracked file and
  an ignored `.env` in the umbrella and in a leaf, a leaf commit not yet recorded by the umbrella, and an unlisted
  submodule: the copy holds the committed files at the recorded commits, none of the others, and no `.git`.
- [ ] **Test first, `TestTheProjectCopyRefusesLinks`:** a committed link to `/etc/passwd` or `../..`, in the umbrella
  or in a leaf, fails the node before the session, naming the link; nothing outside the project is read and no
  `project/` is left behind. `snapshot.Export` and its refusal are unchanged.
- [ ] **Test first, `TestTheProjectCopyRefusesOverTheCap`:** with the caps lowered through a test hook, a project one
  byte over and one file over each fail the node before the session starts, and the failure names both numbers and the
  cap.
- [ ] **Test first, `TestAScratchNodeThatDeclaresProjectReadsAFreshCopy`:** a scripted planner declaring `project`
  reads `project/README.md`, writes `project/WRITTEN` and edits the README; on its retry (a reseed, which runs
  `seedScratch` then `promptFor`) the copy is there and fresh, and the project has neither change; a prompt with an
  input over the bound (which empties `inputs/`) leaves `project/` whole; its prompt holds the section with the
  umbrella commit and each leaf's commit. A node that does not declare it gets no `project/`.
- [ ] Commit: `the input project: a copy of the project's committed files for a planner (CG-T09)`.

### Task CG-T10: views, the change layout and the delta's leaves

Layer `odin`. Size M. Depends on: CG-T01, CG-T09.

**Files:** Create `internal/views/proposal.md.tmpl`, `internal/views/delta.md.tmpl`, their golden files under
`internal/views/testdata/`, `internal/engine/changefolder_test.go`. Modify `internal/views/views.go`,
`internal/engine/publish.go`, `internal/engine/scratch.go` (`verify` for the delta).

**Interfaces, produces:**

```go
func changeFolder(r *run.Run, n schema.Node) (string, error) // <n.To>/2-engineering/changes/<date>-<slug>, slug of the one ygg.proposal/v1 output, date from r.State.Created (UTC)
func changePublication(r *run.Run, n schema.Node) ([]document, string, error)
func ownedByRun(ctx context.Context, r *run.Run, project, file string) (bool, error) // the file's last commit message carries runMark(r.State.ID)
func verifyDelta(r *run.Run) func([]byte, bool) error
```

`publication` calls `changePublication` when `n.Layout == schema.LayoutChange`, and is otherwise unchanged. The
documents are spec §3.7's.

- [ ] **Test first, `TestTheChangeLayoutPublishesThreeDocumentsInOneFolder`:** a scripted run of proposal, delta and
  plan publishes `proposal.{json,md}`, `delta.{json,md}`, `plan.json` and `tasks.md` in
  `docs/2-engineering/changes/<date>-<proposal slug>/`, each in its own commit, and no `plan.md`.
- [ ] **Test first, `TestTheChangeFolderUsesTheRunsStartDate`:** the clock moves past midnight between the first and
  the last publish; one folder holds all three.
- [ ] **Test first, `TestAChangeFolderThatIsNotThisRunsIsRefused`:** a folder of that date and slug holding a committed
  `notes.md` from a person: the publish fails and names `notes.md`; a gate rejection that re-runs `spec` republishes
  over this run's own `delta.md`.
- [ ] **Test first, `TestADeltaLeafTheProjectLacksIsAskedAgain`:** a delta naming `odin` where the project lists
  `engine/odin` is sent back once with the project's leaves named; a second wrong answer fails the node; `.` is refused
  by the contract itself.
- [ ] **Test:** the views' golden files (`go test ./internal/views -run Golden`), and the software graph's publish
  tests unchanged.
- [ ] Commit: `the change layout: proposal, delta and tasks in the change folder (CG-T10)`.

### Task CG-T11: unbound inputs in prompts

Layer `odin`. Size S. Depends on: CG-T03, CG-T09 (the pin).

**Files:** Modify `internal/engine/prompt.go` (after the bound sections). Test in `internal/engine/prompt_test.go`.

- [ ] **Test first, `TestAnUnboundInputSaysNone`:** a resolved graph whose loop unbinds `ui-design`: the implementer's
  and the `quality` reviewer's prompts end their inputs with `## Input: ui-design` and `None: this graph gives no
  ui-design.`; the `simplicity` reviewer's prompt has no such section.
- [ ] **Test:** the prompt golden tests of `software` are unchanged.
- [ ] Commit: `prompts: an unbound input says None (CG-T11)`.

## Jormungandr

### Task CG-T12: the steps `proposal` and `change-spec`

Layer `jormungandr`. Size M. Depends on: CG-T01, CG-T02 (the Gungnir pin).

**Files:** Create `steps/proposal/{step.yaml,prompt.md}`, `steps/change-spec/{step.yaml,prompt.md}`,
`change_steps_test.go`. Modify `go.mod`/`go.sum`, `docs/architecture.md`.

**Interfaces, produces:** the manifests of spec §3.6, `version: 1.0.0`, with the `turns` and `timeout` parameters in
the form `steps/plan/step.yaml` uses. Model the prompts on `steps/design/prompt.md` and `steps/spec/prompt.md`: draft
in `out/`, `check`, then `submit`.

- [ ] **Test first, `TestTheChangeStepsParse`:** both manifests parse with Gungnir's step parser; their inputs and
  outputs are spec §3.6's, in that order.
- [ ] **Test first, `TestTheChangeStepPromptsSayWhatTheyRead`:** each prompt names `project/` and says it is a
  copy; `proposal`'s says it widens nothing and puts what the request leaves open in `open_questions`;
  `change-spec`'s says to name only leaves the project lists, and that each `modified` or `removed` requirement quotes
  `was`; neither says `ui-design`.
- [ ] **Test:** the hashes of every existing prompt are unchanged.
- [ ] Commit: `the steps proposal and change-spec (CG-T12)`.

### Task CG-T13: the step `change-plan`

Layer `jormungandr`. Size M. Depends on: CG-T02 (the Gungnir pin).

**Files:** Create `steps/change-plan/{step.yaml,prompt.md}`, `change_plan_test.go` (beside `bound_test.go`).

**Interfaces, produces:** a copy of `steps/plan` with the four changes of spec §3.6, each in a section marked the way
`plan-bound` marks its sections.

- [ ] **Test first, `TestChangePlanDiffersFromPlanOnlyInItsSections`:** as `bound_test.go` does for `plan-bound`: the
  prompt and manifest equal `plan`'s outside the marked sections; a one-word edit to `plan` outside them fails the
  test.
- [ ] **Test first:** the prompt asks each task's `text` to name the files and functions it changes; it never says
  `ui-design`; the output is `ygg.plan/v1`.
- [ ] Commit: `the step change-plan, a copy of plan for a change (CG-T13)`.

## Voluspa

### Task CG-T14: the graph `change`

Layer `voluspa`. Size S. Depends on: CG-T03, CG-T12, CG-T13. Guarded path: `**/graph.yaml` (a new file; no
existing graph changes).

**Files:** Create `graphs/change/graph.yaml`. Modify `graphs_test.go`, `docs/architecture.md`, `README.md`.

**Interfaces, produces:** spec §3.1's graph, with a header that says what it is, which design and spec it follows,
and that it changes no other graph.

- [ ] **Test first, `TestTheChangeGraphResolves`:** with the pinned `jormungandr`, as `graphs_test.go` resolves
  `software-checks-once`: the node ids are spec §3.1's, in order; `conformance` reads `proposal` under the name
  `design`; the loop's `unbound` is `[ui-design]`; the three publish nodes have `layout: change`; `ready` has no
  `leaves`; `land` and `move` have `recheck: changed`; `move` has `acceptance: [accept]` and no `generated`; every
  parameter of spec §3.1 is there with its step's default.
- [ ] **Test:** the other graphs' hashes are unchanged.
- [ ] Commit: `the graph change (CG-T14)`.

## The proof, and the docs

### Task CG-T15: the free smoke

Layer `odin` (the kit) and `ouroboric` (the script). Size M. Depends on: CG-T08, CG-T10, CG-T11, CG-T14.

**Files:** Create `odin/testdata/smoke-change/{brief.md,script.yaml,factory.example.yaml}` and
`odin/testdata/smoke-change/project/{umbrella.yaml,leaf/...}` (Example Studio's umbrella, one leaf `tools/hello` in
`nidavellir-go`: a Go module with one command and its test); `odin/internal/engine/smokechange_test.go`. In
`ouroboric`: `scripts/ygg-smoke-change.sh` and its test, in the form `ygg-smoke-content.sh` and its test use.

**Interfaces, produces:** `ygg-smoke-change.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--no-build]
[--any-ygg]`. It builds the fixture project in a new folder `DIR/smoke-change-<time>.*` (the leaf as a git repo, added
as a submodule of the umbrella), writes the config from the kit's example, builds the images, runs
`ygg run --project <project> --graph voluspa/change --brief <kit>/brief.md`, and prints `smoke-change: PASS` or
`smoke-change: FAIL (<first reason>)`.

- [ ] **Test first, `TestTheChangeSmokeFilesLoad`:** the kit's script answers every session of the resolved
  `voluspa/change`; its proposal and delta answers pass their contracts; its planner answer for `proposal` writes
  `project/WRITTEN` and edits a copied file.
- [ ] **Test first:** the script's own tests for its options and its refusals.
- [ ] **Run it:** PASS needs: the run ends `done`; the change folder holds the six files; `WRITTEN` and the edit are
  in no commit of the project; the leaf's change landed and the umbrella's pointer moved; the grade is skipped (no
  grader). Paste the output into the `ouroboric` pull request.
- [ ] **Run the content smoke too** (`ygg-smoke-content.sh`) on the same build: PASS, unchanged (spec criterion 3).
- [ ] Commit (each repo): `the change graph's free smoke (CG-T15)`.

### Task CG-T16: fold, pointers, and the spec implemented

Layer `yggdrasil`. Size S. Depends on: CG-T15.

**Files:** `docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md` (§4.2: a paragraph on the graph `change`; §18:
the rows of spec §7), `docs/2-engineering/specs/2026-12-09-process-library.md` (§3.12: the steps and the graph, the
unbound input in §3.4), `docs/2-engineering/changes/README.md` (the `.json` line), this spec (`status: implemented`,
with any rulings of the build), the gitlinks of every leaf, library and realm this plan changed, at their `main`.

- [ ] **Test:** pre-commit passes; `check-standards` passes; `git submodule status` shows each moved pointer at its
  repo's `origin/main`.
- [ ] Commit: `the change graph: folded, pointers moved (CG-T16)`.

## The benchmark and the run

### Task CG-T17: the change request

Layer `mimir`. Size S. Depends on: nothing.

**Files:** Create `b314-graph-from-run/instruction.md`, on a branch, in a draft pull request.

- [ ] Write the request from B-314's fix (1), as spec §3.10 says: what is wrong today, what is true after, what must not
  change; the command and its flags; the `run.json` fields it reads; what happens when the pack folder changed since
  the run; what the page serves; no new module dependency; the change stays inside `odin`.
- [ ] **founder:** approve the request. From then on it is frozen: a change is a new task version.

### Task CG-T18 (founder): the release

Depends on: CG-T16 and B-401 merged (ruling P17).

- [ ] The bot opens the `ouroboric` pull request that moves `products/yggdrasil` to yggdrasil's `main`.
- [ ] **founder:** approve and merge it: that commit is the release.
- [ ] Build `ygg` from it with `ouroboric/scripts/ygg-build.sh`; record the yggdrasil and odin commits.

### Task CG-T19: the task's files at the release's base

Layer `mimir`. Size M. Depends on: CG-T17, CG-T18.

**Files:** Create `b314-graph-from-run/task.toml`, `b314-graph-from-run/environment/{Dockerfile,odin.go.mod,odin.go.sum}`.
Modify `README.md` (the table), `scripts/check-task.sh` and its test (the form of `[metadata.base]` when present).

**Interfaces, produces:** `task.toml` in `smoke-notes`'s form, with `name = "ouroboric-dev/b314-graph-from-run"`,
`version = "1.0.0"`, `brief_sha256`, `suite = "v1"`, the budget the founder sets, and
`[metadata.base] yggdrasil = "<40 hex>"`, `odin = "<40 hex>"` (CG-T18's commits). The image: `helheim-go`'s pinned Go
1.26.12 base, `go mod download` from `odin.go.mod` and `odin.go.sum` (copies at the base) at build time, then
`GOPROXY=off`, `GOFLAGS=-mod=mod`.

- [ ] **Test first:** `check-task.test.sh` gains a case with a malformed base commit, refused, and a task with no base,
  accepted; `scripts/check-task.sh b314-graph-from-run` passes.
- [ ] **Test:** the image builds, and in it, with no network, `odin` at the base commit builds (`go build ./...`).
- [ ] Commit: `b314-graph-from-run: the task's files (CG-T19)`.

### Task CG-T20 (founder): the hidden suite

- [ ] **founder:** write `huldra/b314-graph-from-run/v1/tests/` (`manifest.json` in `ygg.suite/v1`, `test.sh` that prints
  the `ygg-results/v1` line), black-box, finding `odin` by its module path. No agent reads it.

### Task CG-T21: the paid run and its report

Depends on: CG-T20, and the founder's own yes and budget cap.

- [ ] **founder:** set up spec §3.9's clone and `factory.yaml`, run the command, answer the approval points with
  `ygg review`.
- [ ] Write `docs/2-engineering/plans/2026-12-12-change-graph/report.md`: the reward, the cost (tokens, dollars,
  minutes), the reviewers' findings, the retrospective, and the landed diff beside what we would have written for
  B-314 part 1; link the run's change folder. Its numbers also go to B-314.
- [ ] **founder:** decide whether the run's work leaves the clone as pull requests.

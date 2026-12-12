---
title: The change graph design doc (self-hosting stage 1, part 1)
status: accepted
date: 2026-12-11
related: [../roadmap.md, 2026-12-09-process-library-design.md, 2026-10-11-yggdrasil-v0-design.md, ../../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md, ../../2-engineering/backlog.md]
style: direction
---

# The change graph design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Opus 5.5), from a brainstorming session held 2026-12-11 |
| **Within** | self-hosting stage 1 (roadmap step 4; v0 spec §15.4). This is its first part; §12 names the second |
| **Builds on** | the [process library](2026-12-09-process-library-design.md) (its §13 holds the stage 1 decisions) and the [tree and standards design](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/1-company/design/2026-12-11-tree-and-standards-design.md) (ouroboric#111) |
| **Engineering specs** | one spec, then one plan (§11) |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

Each choice below is marked. **Decided** is the founder's, said in a session. **Proposed** is the author's call,
with its reason, and stands for review with this document.

## 1. Summary

Today Yggdrasil has one way to work, the graph `voluspa/software`, and it builds a new product from a brief. Stage 1
asks the factory to change an existing project, starting with its own code. This design adds a second graph,
`voluspa/change`. It takes a change request, writes a proposal, a spec of what changes and a plan, builds the tasks
through the same implement loop, then grades the result against a hidden suite and ends with a retrospective.

The first change it builds is part 1 of backlog B-314: `ygg graph` takes the graph pack from the run it shows, so
watching a run needs no `factory.yaml`. That change becomes a benchmark task in `mimir`, with a hidden suite the
founder writes. The run is graded the way every product run is graded, and the score is kept so later releases can
be run on the same task.

## 2. Why

- **Stage 1 is the factory building itself.** The v0 spec's self-hosting rule (§15.4) starts with one feature of
  Yggdrasil built by the released factory, in a fresh clone, never in place.
- **The software graph can't do it.** Its three planning steps assume a new product. `design` starts from "a
  brief" and describes a whole product for users. `spec` has the leaves written into its instructions ("every
  product has two leaves", `repos/web` and `repos/api`, in `helheim-go` and `midgard-react`). All three are scratch
  sessions: each sees its inputs and an empty workspace, never the project's code. For a new product that is right.
  For a change, a plan written without reading the code it changes is guesswork.
- **Its plumbing can.** The approval points, the publishing, the readiness check, the task loop with its three
  reviewers, land, the pointer move, the grade and the retrospective know nothing about where a product came from.
- **A hidden suite makes the result mean something.** **Decided:** the grade runs a hidden suite. A grade from the
  project's own checks and the run's own tests would be the factory grading itself.

## 3. Goals, non-goals and anti-goals

### 3.1 Goals

1. A graph `voluspa/change` that runs on an existing project: change request, proposal, spec, plan, implement loop,
   grade, retro.
2. Its planners read the project's committed code and docs, in their sandbox, and write nothing to it.
3. Its documents land where the project keeps its changes: `docs/2-engineering/changes/<date>-<slug>/`, with
   `proposal.md`, `delta.md` and `tasks.md` (the folder the changes README describes).
4. B-314 part 1 as a `mimir` task with a hidden suite, and one real run of `voluspa/change` on it, from the
   released factory, graded.
5. What the first run teaches written down: its score, its cost, what its reviewers and the founder found, and how
   its diff compares with what we would have written.

### 3.2 Non-goals

- **Changing `voluspa/software`.** **Decided:** a new graph, not one graph for both cases (§5). The software graph
  keeps working as it does, and its prompt pins stay.
- **Changes across Go modules in one run.** `odin` takes `gungnir` from the module proxy at a pinned version, so a
  change that needs a sibling's new code cannot flow inside a run. B-314 part 1 stays inside `odin`. A change that
  needs two modules is two runs today.
- **New leaves.** A change touches leaves the project has. Adding a leaf is the software graph's work, or a later
  graph's.
- **Folding the delta into `system/`.** The run writes the change folder; archiving it after merge stays a person's
  step, as it is today.
- **The guardrail stop, the pull requests and the release rule.** They are stage 1's second part (§12).
- **UI stages.** The change graph has none. A change to a UI leaf is a later graph.

### 3.3 Anti-goals

- **A run that sees the hidden suite.** The suite's folder is never given to an agent's sandbox; that holds here as
  for every graded run.
- **A run that builds in place.** The run works in a fresh clone of `yggdrasil`, never in the working copy the
  running `ygg` was built from.
- **Planners that can change the project.** Reading the code must not become a way to write it outside the task
  loop, its checks and its approval points.

## 4. What exists today

- **The software graph** (`voluspa/graphs/software/graph.yaml`): `design` → design gate → `spec` + `conformance` →
  spec gate → the UI part → `plan` + `reuse-review` → `ready` (`kind: tasks`, `leaves: docs/leaves.yaml`) →
  `leaves` (`kind: init`) → plan gate → for each task: `implement` loop, feature and merge gates, `land`, pointer
  and contract gates, `move` → `grade` → `retro`.
- **Scratch sessions** (`odin/internal/engine/scratch.go`) run in a scratch sandbox that mounts their workspace: an
  empty `out/` and an `inputs/` folder for inputs too large for the prompt.
- **A non-scratch agent works in a leaf**, named by `repo:`, and may be `read_only: true`. Odin refuses one that
  works in an umbrella (`odin/internal/run/run.go:334`). An agent with no sandbox, or outside a leaf, runs on the
  host.
- **A project needs an `umbrella.yaml` with `root: true`** (`odin/internal/tree/tree.go`), and every leaf it lists
  needs a realm that resolves at run start. `yggdrasil` has no `umbrella.yaml` today.
- **The grade** (`odin/internal/engine/grade.go`) loads a `mimir` task and its hidden suite, refuses when the run's
  brief is not that task's `instruction.md` or its hash differs, exports the project's committed files to `/app`
  (each leaf at its path), and runs the suite in a container built from the task's `environment/`, **with no
  network**.
- **The pointer move's acceptance** (`acceptance: [accept]`) runs the `accept` check of each leaf realm. Only
  `midgard-react` defines one.
- **No realm fits `odin`.** `nidavellir-go` is decided (process library §13) and does not exist yet.

## 5. Approaches

The session weighed three ways to build the graph:

| | Approach | Trade-off |
| --- | --- | --- |
| **A** | **A new graph `voluspa/change`**: new `proposal` and change `spec` steps, a plan that reads the code, the plumbing reused | Two or three new prompts to write and test. The software graph is untouched |
| B | One graph for both: the software graph's steps branch between "new product" and "change" | No second graph, but it edits a guarded graph and muddies three working prompts; a kickstart regression could come from change work |
| C | A short graph: request → plan → loop → grade → retro | Cheapest, but no place to catch a misread request before code is written, and no spec |

**Decided:** A. It follows the founder's rule from the tree design: graphs are modular, and a change proposal
creates a new graph rather than changing one.

How the planners read the code had three options of its own:

| | Option | Trade-off |
| --- | --- | --- |
| **1** | **A new input `project`: a copy of the project's committed files in the scratch workspace** | Reuses the grade's export and the scratch sandbox; the planners stay sandboxed and their writes are thrown away |
| 2 | A read-only agent at the project's root | Today such a session runs on the host, where it could read beyond the project, the hidden suites included |
| 3 | `repo: <leaf>, read_only: true` | Works today, but fixes one leaf in the graph, so the graph is no longer generic |

**Proposed:** option 1, because it keeps the anti-goals of §3.3 with machinery that exists.

## 6. The graph

### 6.1 Its shape

**Proposed:**

```yaml
name: change
version: 0.1.0
schema: 3
serves: [nidavellir-go]        # the realms whose leaves it may change; more as they are tested
nodes:
  - id: proposal
    step: jormungandr/proposal          # new
  - id: proposal-gate
    kind: gate
    gate: design
  - id: proposal-docs
    kind: publish
    from: proposal
    to: change                          # changes/<date>-<slug>/proposal.md (§6.5)
  - id: spec
    step: jormungandr/change-spec       # new: the delta
  - id: conformance
    step: jormungandr/conformance       # reused, the proposal bound as its design (§6.4)
    reviews: spec
  - id: spec-gate
    kind: gate
    gate: spec
    reruns: spec
    deviation_from: conformance
  - id: spec-docs
    kind: publish
    from: spec
    to: change                          # changes/<date>-<slug>/delta.md
  - id: plan
    step: jormungandr/change-plan       # new: the plan prompt, reading the code
  - id: reuse-review
    step: jormungandr/reuse-review      # reused
    reviews: plan
  - id: plan-docs
    kind: publish
    from: plan
    to: change                          # changes/<date>-<slug>/tasks.md
  - id: ready
    kind: tasks
    from: plan
    back_to: plan                       # no leaves: file, no init node (§6.6)
  - id: plan-gate
    kind: gate
    gate: plan
    reruns: plan
  - id: tasks
    kind: foreach
    over: tasks
    nodes:
      - id: implement
        loop: jormungandr/implement     # reused
      - {id: feature-gate, kind: gate, gate: feature}
      - {id: merge-gate, kind: gate, gate: merge}
      - {id: land, kind: merge, realm: leaf, back_to: implement}
      - {id: pointer-gate, kind: gate, gate: pointer}
      - {id: move, kind: pointer, realm: leaf, acceptance: [accept], back_to: implement}
  - id: grade
    kind: grade
  - id: retro
    step: jormungandr/retro             # reused
```

The parameters follow the software graph's: a `<step>-turns` and a `<step>-timeout` for each step and the loop's
sessions. The graph declares no `design_input`: it has no UI.

### 6.2 The change request

**Proposed:** the change request goes in through the existing `--brief` flag, as a markdown file. No new flag and no
new run state: Odin already reads it, hashes it into the run, and refuses a resume when it changed. For a graded
run, the file is the `mimir` task's `instruction.md`, which is the grade's own rule.

A change request says what is wrong today, what should be true after, and what must not change. For a graded task
it also pins every surface the hidden suite checks (§8). The proposal step turns it into a proposal; it does not
widen it.

### 6.3 The input `project`

**Proposed:** a new input, `project`, that a scratch step may declare. Odin fills the step's `inputs/project/` with
the project's committed files at the run's current commit, as the grade's export does: the umbrella's files and
each leaf at the commit the umbrella records, no `.git`, no ignored files. The prompt section says where it is and
that it is a copy.

- It is refreshed for every attempt, as the scratch workspace is. A planner that rejects and reruns sees the same
  commit, because nothing lands before the plan gate.
- What a planner writes there is discarded with the workspace. Its answer is its typed output, as today.
- The hidden suites are outside the project, so they are never in the copy.
- It holds what Odin's other exports hold: the umbrella and the leaves it lists. An unlisted submodule, such as
  `voluspa` in stage 1, is not in it.
- The copy may be large. **Proposed:** a size cap; the builder measures `yggdrasil` and sets it.

### 6.4 The steps

All three new steps live in `jormungandr`, beside the software graph's, and follow its prompt rules.

- **`proposal`** (new) reads `brief` (the change request), `project`, `decisions`, `rejection` and `date`. It
  returns `ygg.proposal/v1`: why, what changes as a person sees it, what does not change, the leaves it expects to
  touch, success criteria a person can check, risks, decisions and open questions. It stays inside the request,
  as `design` stays inside the brief. Its view is `proposal.md` in the change folder. Its approval point reuses
  the gate `design`.
- **`change-spec`** (new) reads `proposal`, `project`, `realm_rules`, `decisions`, `rejection`, `refusal` and
  `date`. It returns the delta: added, modified and removed requirements, each with its id, and the leaves it
  touches, which must be leaves the project has. Its view is `delta.md`.
- **`conformance`** is reused, with the proposal given as its `design`. **Proposed:** if a step use cannot bind an
  input to another node's output, the builder adds a `change-conformance` step with the same prompt and the input
  renamed, rather than changing `conformance`.
- **`change-plan`** (new) is the plan prompt with three changes: it reads the delta, not a full spec; it reads
  `project`, and each task's `text` names the files and functions it changes; it has no `ui-design`. Its output is
  `ygg.plan/v1` unchanged, so the readiness check, the tasks node and the loop take it as they are. Its view is
  `tasks.md`.
- **`reuse-review`**, the `implement` loop and `retro` are reused.

**Proposed:** new contracts `ygg.proposal/v1` and `ygg.delta/v1` in `gungnir`, with their views in `odin`. The delta
does not reuse `ygg.spec/v1`: publishing a spec writes `docs/leaves.yaml`, and a change must not rewrite the
project's leaves.

### 6.5 Where the documents go

**Proposed:** the three publish nodes write to `docs/2-engineering/changes/<date>-<slug>/` in the project's root
umbrella, where `yggdrasil` keeps its changes today. The date is the run's start date. The slug is the proposal's,
for all three: the plan's own slug names its tasks, not the folder. A project without that folder gets it.

Today a contract decides where its publication goes (`publication` in `odin/internal/engine/publish.go`): a plan goes
to `2-engineering/plans/`. **Proposed:** a publish node gains a layout, `to: change`, that puts the publication in
the change folder; `to: docs` keeps today's paths, so the software graph is untouched and the content smoke proves
it. The JSON records sit beside their views (`proposal.json`, `delta.json`, `plan.json`), as `plan.json` sits
beside `plan.md` today. `tasks.md` is the plan's view; the change folder gets no separate `plan.md`. The changes
README gains one line saying the records may sit beside the three files.

### 6.6 Leaves and readiness

**Proposed:** the change graph has no `init` node and its `ready` node no `leaves:` file. A task's layer must then be
a leaf the project already lists, which `CheckReady` checks today. The delta's leaves are checked against the
project's leaves by the spec's own check, so a spec that names a new leaf goes back to its writer.

### 6.7 The pointer move

The move needs an `accept` check from each leaf realm (§7). The software graph's `generated:` files (`REPOS.md`,
`.ygg/impact.json`) are left out until the builder confirms their generator fits `yggdrasil`'s own tree.
**Proposed:** the move also leaves out the `pointer-contract` gate, which guards an API contract a Go CLI does not
have.

## 7. What the project and the realm need

### 7.1 `yggdrasil` as an Odin project

Odin needs an `umbrella.yaml`, and a realm for every leaf it lists. As merged, `yggdrasil` has no `root: true`:
`ouroboric` is the root, and `products/yggdrasil` is a child umbrella that lists the engine leaves only.

**Proposed:** the tree design's steps 3 and 4 are a precondition with their own plan, not part of this one, as the
session agreed on 2026-12-11 (tree steps first, then stage 1). This design's plan is written against the grouped
layout (`engine/odin`, `realms/nidavellir-go`). Step 4's `guardrails.yaml` is not needed until stage 1's second
part.

**Proposed:** for stage 1 it lists the engine's four leaves, `gungnir`, `odin`, `gleipnir` and `jormungandr`, all in
`nidavellir-go`. The libraries and the realm repos stay unlisted until their realms exist (tree design §14):
"Submodules an umbrella doesn't list as children are not nodes, and are never touched." **Proposed:** the tree
design's step 3, the grouped folders, goes first, so the first run sees the layout that will last and the change
folder records the final paths.

### 7.2 The realm `nidavellir-go`

**Decided:** a new realm for command-line and desktop tools, with `static`, `unit` (race), `tdd`, `deps`, `security`
and `docs`, and no services. **Proposed:** it starts from `helheim-go`'s Go checks, which already fit a Go module
(`go-tdd.sh` included), and drops what needs an API (`contract`, `authz`, `integration`, OpenAPI, sqlc). Its new
pieces:

- an `accept` check, in module mode (`GOWORK=off`), as `odin`'s CI and the grader build: every listed Go leaf in
  the project's snapshot builds and passes `go vet`. **Proposed:** module mode everywhere, because each leaf pins
  its siblings by version and the snapshot holds only the listed leaves, so a workspace build would fail on the
  missing modules. It does not catch a `gungnir` change that would break `odin`; that cannot happen inside one
  run anyway (§3.2), and `odin` meets it when it moves its pin;
- a leaf template with an `AGENTS.md`, which becomes the planners' `realm_rules`;
- a sandbox: the Go 1.26.12 devcontainer, egress to the module proxy and the checksum database only.

It lives in `yggdrasil/realms/nidavellir-go` as a new repo, made with `new-repo.sh`.

## 8. B-314 as a benchmark task

**Decided:** the grade runs a hidden suite.

- **The public half in `mimir`.** A task whose `instruction.md` is the change request, a `task.toml`, and an
  `environment/` for the grader's image. **Proposed:** the author drafts the request from B-314's fix (1), and the
  founder approves it before writing the suite. It pins what the suite checks: the command and its flags, what it
  reads from `run.json` (`graph`, `graph_version`, `graph_dir`, `graph_pack_sha256`), what it does when the pack
  folder changed since the run, and what the page serves. It forbids new module dependencies.
- **The hidden half in `huldra`.** The founder writes it. The author never reads it. **Proposed:** black-box tests
  that build `ygg` from `/app`, write a run folder with a `run.json`, start `ygg graph` on it, and check what it
  serves; fail-to-pass scenarios for the new behaviour and pass-to-pass scenarios for what must keep working. They
  find `odin` by its module path, not by a folder, so the tree's layout can move under them.
- **No network in the grader.** **Proposed:** the task's `environment/` image holds Go 1.26.12 and a module cache
  filled from `odin`'s `go.sum` at the task's base commit, with `GOPROXY=off`. That is why the request forbids new
  dependencies.
- **A benchmark from now on.** Later releases can run the same task, and spec §15.4's "a release that regresses on
  benchmarks must not ship" gets its first data point.

## 9. The first run

**Proposed**, in this order:

1. **A smoke first.** The change graph runs on a small fixture project with scripted agents, as the content smoke
   does for the software graph, so its nodes, gates and publications are checked for free before a paid run.
2. **The release.** Everything above merged, L0's pin of `yggdrasil` moves to that commit (the founder approves
   it, as every release), and `ygg` is built from it with `ygg-build.sh`.
3. **The run.** A fresh clone of `ouroboric`, with `products/yggdrasil` at main and its submodules; an operator `factory.yaml` with a `grader`
   pointing at `mimir` and `huldra`, a `sandbox` section, a budget cap the founder sets, and `libraries:` pointing
   at the release's checkout of `voluspa` and `jormungandr`, never at the clone's, so the process that runs is the
   released one; then
   `ygg run --project <clone> --graph voluspa/change --brief <mimir>/tasks/<id>/instruction.md`. The founder answers
   the approval points with `ygg review`.
   Odin pins the graph and the libraries it read in the clone's `umbrella.yaml`, as it does for any project. That
   commit records which process built the change; the comparison leaves it out.
4. **The comparison.** The landed diff in the clone, read beside what we would have written for B-314 part 1, with
   the reward, the cost, the reviewers' findings and the retrospective. It goes into a short report in the change
   folder.

**Proposed:** until stage 1's second part lands, the run's work leaves the clone by hand: the founder decides
whether to push it as pull requests.

## 10. Coordination

- **The peer session.** Gungnir schema changes (the input `project`, the new contracts) and engine changes are
  announced to the other working session before they start, as agreed.
- **The tree design.** This design needs its steps 3 and 4 merged. If ouroboric#111 changes them, this design
  follows.

## 11. Order of work

1. Before this plan: the tree design's steps 3 and 4, with `umbrella.yaml` listing the engine leaves (§7.1).
2. The realm `nidavellir-go` (§7.2).
3. Odin: the input `project` (§6.3), with its test.
4. Gungnir: the contracts; Odin: their views and publish paths (§6.4, §6.5).
5. Jormungandr: the steps `proposal`, `change-spec`, `change-plan`, with their prompt tests.
6. Voluspa: the graph `change` (§6.1), with its graph test.
7. Mimir: the B-314 task's public half; the founder writes the hidden half.
8. The smoke, the release and the run (§9).

One spec covers 2 to 6; one plan, built with subagents. The plan notes that the steps `land` and `move` need
`recheck: changed` (B-380, Voluspa's software-checks-once). Steps 7 and 8 are the founder's and the operator's, with the
author's help where the hidden suite allows it.

## 12. Stage 1's second part

Stage 1 is done when the factory can deliver its change safely, not only build it. The second part, designed after
the first run, so the run's lessons shape it:

- **The guardrail stop:** Odin stops at `guardrail-change` when a task changes a path its leaf's `guardrails.yaml`
  guards (tree design §10). B-314 part 1 touches none, so the first run does not need it.
- **The pull requests:** a tested script in `ouroboric/scripts` pushes the landed work as the pr-bot, a pull request
  on the leaf and one on the umbrella. **Decided** in the process library's §13.
- **The release rule:** L0 guards `products/yggdrasil`, so a release always stops for the founder.
- **Odin's own commits to guarded paths:** the graph and library pins Odin writes to `umbrella.yaml` (§9) touch a
  path `yggdrasil` guards. The second part decides whether those stop the run, or whether a pin is told apart
  from a task's change.

## 13. Left open

- **Which leaves the change graph serves beyond `nidavellir-go`.** A change to a `helheim-go` leaf would also work
  through this graph, but nothing has tested it.
- **The success bar for later runs.** This design asks only that the first run finishes graded and is compared. When
  a release must beat a score is for after there is more than one score.

## 14. Left to the builder

- The fields of `ygg.proposal/v1` and `ygg.delta/v1`.
- How the step use binds the proposal as `conformance`'s design (§6.4).
- The size cap of `project`.
- `nidavellir-go`'s exact check commands and its `docs` check.
- Whether `generated:` files fit `yggdrasil`'s tree (§6.7).
- The fixture project and scripted answers of the smoke.

## 15. Success criteria

1. `voluspa/change` runs end to end on the smoke's fixture project with scripted agents, and its three documents
   appear in the fixture's change folder.
2. A planner session of `voluspa/change` can read a file of the project, and nothing it writes reaches the project.
3. `voluspa/software` passes its existing tests and the content smoke unchanged.
4. The real run on B-314 part 1 reaches its grade from the released `ygg`, in a fresh clone, and records a reward.
5. No agent session of that run could read the hidden suite.
6. A short report compares the run's diff with what we would have written, with the reward and the cost.

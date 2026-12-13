---
title: The change graph spec (self-hosting stage 1, part 1)
status: implemented
date: 2026-12-12
related: [../../1-product/design/2026-12-11-change-graph-design.md, 2026-12-09-process-library.md, 2026-10-11-yggdrasil-v0-spec.md, ../plans/2026-12-12-change-graph/plan.md, ../changes/2026-12-12-binding-contract-and-scenarios/proposal.md]
style: spec
---

# The change graph spec

The engineering spec of the [change graph design](../../1-product/design/2026-12-11-change-graph-design.md) (the
design, below). It specifies the design's order of work, steps 2 to 8 (design §11). Its plan is
[2026-12-12-change-graph](../plans/2026-12-12-change-graph/plan.md). Where this spec and the design differ, this spec
holds, and §8 lists each difference.

## 1. Summary

`voluspa/change` is a second library graph, beside `voluspa/software`. It runs on a project that exists: a change
request goes in as the brief, three planners write a proposal, a delta and a plan while they read a copy of the
project's committed files, the tasks go through the implement loop, then the grade and the retrospective run. Its
documents land in the project's change folder. The first project is `yggdrasil` itself, with its four engine leaves in
a new realm, `nidavellir-go`. The first change is part 1 of B-314, as a `mimir` task with a hidden suite.

## 2. Components

| Repo | What changes |
| --- | --- |
| `gungnir` | the contracts `ygg.proposal/v1` and `ygg.delta/v1`; the built-in source `project`; the publish field `layout`; the unbound input of a part's use |
| `gleipnir` | the session tool knows the two contracts |
| `nidavellir-go` (new) | the realm: pack, image, checks (the ladder and `accept`), implementer prompt, leaf template |
| `odin` | the input `project`; the views and the change layout of the two contracts and of the plan; the delta's leaf check; unbound inputs in prompts; the smoke kit |
| `jormungandr` | the steps `proposal`, `change-spec` and `change-plan` |
| `voluspa` | the graph `change` |
| `yggdrasil` | the realm's submodule, the leaf pointers, this spec folded, the run's report |
| `ouroboric` | the smoke script; later, the release (L0's pointer) |
| `mimir` | the B-314 task's public half |

`huldra` gets the hidden half. The founder writes it; no agent reads it.

## 3. Interfaces and contracts

### 3.1 The graph `voluspa/change`

`graphs/change/graph.yaml`, `schema: 3`, `serves: [nidavellir-go]`, no `design_input`. Its nodes, in order:

| Id | What | Notes |
| --- | --- | --- |
| `proposal` | step `jormungandr/proposal` | |
| `proposal-gate` | gate `design` | re-runs `proposal` |
| `proposal-docs` | publish `proposal`, `to: docs`, `layout: change` | |
| `spec` | step `jormungandr/change-spec` | the delta |
| `conformance` | step `jormungandr/conformance`, `reviews: spec`, `bind: {design: proposal}` | the step does not change |
| `spec-gate` | gate `spec`, `reruns: spec`, `deviation_from: conformance` | |
| `spec-docs` | publish `spec`, `to: docs`, `layout: change` | |
| `plan` | step `jormungandr/change-plan` | |
| `reuse-review` | step `jormungandr/reuse-review`, `reviews: plan` | |
| `plan-docs` | publish `plan`, `to: docs`, `layout: change` | |
| `ready` | tasks, `from: plan`, `back_to: plan`, no `leaves:` | |
| `plan-gate` | gate `plan`, `reruns: plan` | |
| `tasks` | foreach over tasks: `implement` (loop `jormungandr/implement`, `bind: {ui-design: null}`), `feature-gate`, `merge-gate`, `land` (`realm: leaf`, `recheck: changed`, `back_to: implement`), `pointer-gate`, `move` (`realm: leaf`, `acceptance: [accept]`, `recheck: changed`, `back_to: implement`) | no `pointer-contract` gate, no `generated:` |
| `grade` | grade | |
| `retro` | step `jormungandr/retro` | |

The node ids `spec` and `plan` are the ones the reused steps read (`reuse-review` reads `plan` and `spec`), so no other
bind is needed. The graph's parameters follow `software`'s: `<step>-turns` and `<step>-timeout` for `proposal`,
`spec`, `conformance`, `plan`, `reuse-review` and `retro`, and the loop's `implementer-*`, `spec-compliance-*`,
`simplicity-*` and `quality-*`, with the step's own default. `ygg run --graph voluspa/change` finds it.

### 3.2 The change request

The change request is the run's brief (`--brief`, a markdown file), as the design proposes (design §6.2). No flag and
no run state is added. For a graded run it is the `mimir` task's `instruction.md`.

### 3.3 The built-in source `project`

- **Who may declare it:** a scratch agent only. Gungnir's type check MUST refuse it on a loop, a reviewer and a
  non-scratch agent, with the node named.
- **What Odin gives:** the folder `project/` of the node's scratch workspace, beside `out/` and `design/`, filled by
  the same export the grade uses (`snapshot.Export` over the run's snapshot sources), with no release built. It holds the project
  umbrella's committed files and each listed leaf's committed files at the commit the umbrella records, with no `.git`
  and nothing a working copy ignores. An unlisted submodule is not in it.
- **When:** for every attempt and every retry, with the rest of the workspace (`seedScratch`), as `design/` is. It is
  not under `inputs/`, which Odin empties every time it builds a prompt. What a session writes there is discarded with
  the workspace.
- **Its prompt section** (`## Input: project`) says, in these words: "A copy of the project's committed files is in
  `project/`, at commit `<umbrella commit>`. It is a copy: what you write there is thrown away. Read it; do not
  edit it." and lists the leaves with their commits.
- **Its cap:** 64 MiB and 10,000 files. A project over either MUST fail the node before the session starts, with the
  size, the file count and the cap. (The yggdrasil umbrella with its four engine leaves is about 19 MB in 2,288 files
  on 2026-12-12.)
- A committed symbolic link fails the node before the session, naming the link: the export refuses every link, so
  the grade and the acceptance checks never follow one out of a snapshot, and the copy keeps that rule (B-406).

### 3.4 The unbound input of a part's use

A use of a step or a loop may bind one of the part's input names to nothing: `bind: {<name>: null}`.

- Gungnir's resolver MUST then leave the name out of the node's `input`, and record it in a new node field
  `unbound: [<name>, ...]`, on the node and on each reviewer of a loop that reads the name. A built-in source name
  can't be unbound (the existing refusal holds). Unbinding a name the part does not read is refused, as a bind is.
- Odin MUST give each unbound name a prompt section, `## Input: <name>`, whose body is
  "None: this graph gives no `<name>`." (with the name in place of `<name>`), after the bound sections.
- A graph with no unbound input resolves byte for byte as before, so `software`'s fingerprint does not change.

The change graph unbinds `ui-design` on the loop `implement`, which unbinds it for the reviewers `spec-compliance` and
`quality` too.

### 3.5 The contracts `ygg.proposal/v1` and `ygg.delta/v1`

Both are JSON contracts in Gungnir with a schema, a Go type, and their own checks, which `check` and `submit` run.
Gleipnir's session tool knows both, with the same reasons (Odin's pin guard asks for it).

**`ygg.proposal/v1`:** `title`; `slug` (`^[a-z0-9][a-z0-9-]{0,59}$`); `why`; `changes` (what changes as a person sees
it, at least one); `unchanged` (what must not change, at least one); `leaves` (the leaves it expects to touch, at least
one); `success` (criteria a person can check, at least one); `risks`; `decisions` and `open_questions` in the shapes of
`ygg.design/v1`; `blocked` and `notes` as every output has them.

**`ygg.delta/v1`:** `title`; `requirements`, at least one, each with `id` (`^R[0-9]{1,3}$`, unique), `kind` (`added`,
`modified` or `removed`), `where` (the spec and section it changes, such as "v0 spec §4.2"), `text` (the requirement
as it will read; for `added` and `modified`), `was` (as it reads now; for `modified` and `removed`) and `why` (for
`removed`); `leaves` (the leaves the change touches, at least one, unique, each a relative path without `..` and not
`.`); `blocked` and `notes`.

The contracts' own checks MUST refuse each rule above with its own reason. Odin MUST also refuse a delta whose
`leaves` name a path that is not a leaf the project's umbrella lists. That refusal goes back to the session as a
second attempt, as the UI's own check does (`verifyUI`), and names the project's leaves.

### 3.6 The steps

All three live in `jormungandr/steps/`, with `role: planner` and `scratch: true`.

| Step | Input | Output | Defaults |
| --- | --- | --- | --- |
| `proposal` | `brief`, `project`, `decisions`, `rejection`, `date` | `ygg.proposal/v1` | 40 turns, 30m |
| `change-spec` | `proposal`, `project`, `realm_rules`, `decisions`, `rejection`, `refusal`, `date` | `ygg.delta/v1` | 40 turns, 30m |
| `change-plan` | `spec`, `proposal`, `project`, `decisions`, `realm_rules`, `rejection`, `refusal`, `date` | `ygg.plan/v1` | 40 turns, 30m |

- `proposal` stays inside the request: it widens nothing, and puts what the request leaves open in `open_questions`.
- `change-spec` names only leaves the project has.
- `change-plan` is a copy of `plan` with four changes, each in a section its prompt marks: it reads the delta (`spec`)
  and the proposal, not a full spec and a design; it reads `project`, and each task's `text` names the files and
  functions it changes; it has no `ui-design`; and `plan`'s cuts for a web product (paths under `/api/`, a task's
  `contract` with OpenAPI text, `start.sh`) apply only where the leaf's realm rules ask for them, which
  `nidavellir-go`'s do not (§3.8). A drift test MUST fail when its prompt or manifest differs from `plan`'s
  outside the marked sections, as `plan-bound`'s does (CS-T03).
- `plan`, `conformance`, `reuse-review`, `implement` and `retro` do not change.

### 3.7 The publish layout `change`

A publish node takes `layout`: `docs` (the default: today's paths) or `change`.

- With `layout: change`, the files go to `<to>/2-engineering/changes/<date>-<slug>/`:
  `ygg.proposal/v1` as `proposal.json` and `proposal.md`; `ygg.delta/v1` as `delta.json` and `delta.md`;
  `ygg.plan/v1` as `plan.json` and `tasks.md` (the tasks view), with no `plan.md`. Any other contract is refused when
  the graph loads.
- `<slug>` is the proposal's, for all three: Odin finds the one node whose output is `ygg.proposal/v1` (never by id).
  Gungnir's type check MUST refuse a `layout: change` publish in a graph with no such node before it, or with two.
- `<date>` is the run's start date (UTC), so the three files share one folder when a run crosses midnight.
- Odin MUST refuse to publish into a change folder that holds a file whose last commit is not this run's own (its
  message carries `(run <id>, node`), and name the file. A rerun of the same run publishes over its own files.
- A delta's `<date>-<slug>` folder is made when it is missing.
- `layout: docs` publishes as today, word for word.

The changes README gains one line: the `.json` records may sit beside the three files.

### 3.8 The realm `nidavellir-go`

A new repo `ouroboric-dev/nidavellir-go`, made with `new-repo.sh` by the founder, at `yggdrasil/realms/nidavellir-go`
as a submodule that `umbrella.yaml` does not list. Version `0.1.0`, as yggdrasil's `umbrella.yaml` already pins it.

- **Checks:** `static`, `unit` (with `-race`), `tdd`, `deps`, `security` and `docs`, from `helheim-go`'s scripts
  without what needs an API (`contract`, `authz`, `integration`, OpenAPI, sqlc). Each check runs in module mode
  (`GOWORK=off`) and reads the leaf's own `.golangci.yml` when it has one.
- **`accept`:** on the acceptance stack, in the snapshot of the project, for each listed leaf with a `go.mod`:
  `GOWORK=off go build ./...` and `GOWORK=off go vet ./...`. A failure names the leaf and the first error.
- **Leaf recipe:** `leaf.implementer: prompts/implementer.md`; `leaf.checks: [static, unit, tdd, deps, security,
  docs]`; a template `templates/tool` with an `AGENTS.md` (the planners' `realm_rules`), a `go.mod` and a `main.go`
  with its test.
- **Sandbox:** the Go 1.26.12 image of `helheim-go` without sqlc, oasdiff, vacuum and the authorisation harness, plus
  node and npm from `midgard-react`'s pinned Node image (gleipnir's `.mjs` tools and their tests' `npm ci`);
  `egress: [proxy.golang.org, sum.golang.org, vuln.go.dev, api.osv.dev, registry.npmjs.org]`; an acceptance stack on
  the same image. No `needs`.
- **Dependencies:** the `deps` check wants tagged releases, except that a module under `github.com/ouroboric-dev/` may
  be pinned by pseudo-version: the engine's siblings pin each other that way and none is tagged yet (B-408).
- **Baseline:** the ladder MUST pass on each of the four engine leaves at the commit yggdrasil pins when the realm
  merges. A rung that cannot pass on code the factory did not write is a realm defect, fixed before the realm merges.

### 3.9 The run

- **Project:** a fresh clone of `ouroboric` with `products/yggdrasil` at the B-314 task's base commit and its
  submodules; `--project <clone>/products/yggdrasil`, so yggdrasil is the project and its change folder is its own.
- **Config:** a `factory.yaml` outside the clone, with `grader` (mimir and huldra), `sandbox`, a budget cap the founder
  sets, `realms.dir` and `libraries:` pointing at the release's checkout, never the clone's.
- **Command:** `ygg run --project <clone>/products/yggdrasil --graph voluspa/change --brief
  <mimir>/<task>/instruction.md`. The founder answers the approval points with `ygg review`.
- **The work leaves the clone by hand** until stage 1's second part (design §12).

### 3.10 The benchmark task

`mimir/b314-graph-from-run/` holds `instruction.md`, `task.toml` and `environment/`.

- `instruction.md` is the change request. It pins every surface the suite checks: the command and its flags, the
  `run.json` fields it reads (`graph`, `graph_version`, `graph_dir`, `graph_pack_sha256`, `process_sha256`), what
  happens when the pack folder changed since the run, and what the page serves. It forbids new module dependencies.
  The founder approves it before writing the suite.
- The founder's answers on the draft (mimir#13, 2026-12-13):
  - When the pack folder changed since the run, the page serves the folder as it is now and marks it: `pack.state` is
    `changed`, and `pack.error` names what changed. A graph-pack run keeps no copy of its pack, and keeping one
    would change `ygg run`.
  - Only a missing default `factory.yaml` means "no config". A `--config FILE` that is missing is still refused.
  - The request also reads `process_sha256`. A library run's pack is the run's own copy under `.factory/`, which is
    never committed. A folder in a git work tree is hashed from its commit, so without this field the page could never
    hash that copy, and the pack would always read `changed`.
- `task.toml` records the starting state in `[metadata.base]`: `yggdrasil` and `odin`, each a full commit id. Odin does
  not enforce it (the founder, 2026-12-12): a run on the same task should start there, so runs compare.
- `environment/Dockerfile`: Go 1.26.12, a module cache filled from `odin`'s `go.sum` at the base commit, and
  `GOPROXY=off`, `GOFLAGS=-mod=mod`. It also sets `GOWORK=off` (the yggdrasil tree has a `go.work`, and
  `-mod=mod` fails in workspace mode) and has `git` on PATH (Odin asks git whether a pack folder is in a work tree
  before it hashes it), as the request says (§4 and §6).
- The suite finds `odin` by its module path (`github.com/ouroboric-dev/odin`), never by a folder.

## 4. Acceptance criteria

1. `voluspa/change` validates, resolves with the pinned libraries, and runs to `done` on the smoke's fixture project
   with scripted agents; the fixture's change folder then holds `proposal.md`, `delta.md` and `tasks.md` and their
   `.json` records.
2. In the smoke, a scripted planner writes `project/WRITTEN` and edits a copied file; neither reaches the
   project.
3. `voluspa/software` and the content smoke pass unchanged, and `software`'s fingerprint is the same.
4. The real run on B-314 part 1 reaches its grade from the released `ygg`, in a fresh clone, and records a reward.
5. No agent session of that run can read the hidden suite: the suite store is never mounted into a sandbox, and it is
   outside every project copy.
6. A short report, `../plans/2026-12-12-change-graph/report.md`, compares the run's diff with what we would have
   written, with the reward, the cost, the reviewers' findings and the retrospective, and links the run's change
   folder.

## 5. Security considerations

- `project` gives planners the project's committed files and nothing else; they stay in the scratch sandbox, with the
  model hosts as their only egress. Ignored and untracked files, `.git`, unlisted submodules and every folder outside
  the project are not copied.
- `gungnir/schema/**`, `gleipnir/sandbox/**` and `voluspa/**/graph.yaml` are guarded paths. Each pull request that
  touches one says so; none loosens a rule: the new contracts, the source, the layout and the unbound input add
  refusals and remove none.
- The grader has no network; `GOPROXY=off` makes a dependency the request forbids fail the build, not fetch.

## 6. Testing approach

Each task writes its named test first and sees it fail. Scripted agents (`gleipnir/scripted`) and the fake sandbox
(`odin/internal/sandboxfake`) cover Odin. The realm's checks are tested on fixtures, and its baseline on the engine
leaves. The free smoke (`ygg-smoke-change.sh`) runs the graph on a real container engine. One paid run, with the
founder's yes and cap, ends the plan.

## 7. Decisions

| Decision | Chosen | Alternatives |
| --- | --- | --- |
| How the change graph uses `implement` (the founder, 2026-12-12) | a use may unbind an input (`bind: {ui-design: null}`); Odin says "None" | copies of the loop and two reviewers, with drift tests |
| The task's starting state (the founder, 2026-12-12) | recorded in `task.toml`, not enforced, no backlog item | Odin refuses another base; no record |
| The plan's scope (the founder, 2026-12-12) | design steps 2 to 8; the release, the paid run and the report wait for the founder's yes | steps 2 to 6 and the smoke only |
| Where the requirements live (the founder, 2026-12-12) | this spec, beside the plan, in one pull request | the plan alone |
| `conformance` with a proposal (design §14) | the existing `bind: {design: proposal}`; no `change-conformance` | a copy of the step |
| The publish layout's form (design §6.5) | a field `layout: change` beside `to: docs` | `to: change`, which today means a folder |
| The size cap (design §14) | 64 MiB and 10,000 files | none |
| `generated:` and `pointer-contract` (design §6.7) | neither, in this graph | the software graph's |

## 8. Deviations from the design

- **§6.4:** `implement` and its reviewers read `ui-design`, which the change graph lacks; the unbound input (§3.4)
  makes the reuse work. The design said "reused" and missed it.
- **§6.4:** `conformance` is reused by a bind, so no `change-conformance` exists.
- **§6.5:** the layout is `layout: change`, not `to: change`.
- **§7.2:** the realm also has an acceptance stack (the move's `accept` runs in a snapshot sandbox, which needs one).
- **§9.3:** `--project` names `<clone>/products/yggdrasil`, not the clone: ouroboric is the root and has no leaves.
- **§11:** Gleipnir's port of the two contracts is a task of its own; the design did not list it.
- **§6.3:** the copy is the workspace's `project/`, not `inputs/project/`: Odin empties `inputs/` every time it
  builds a prompt (`inputFiles`), after `seedScratch` has run.
- **§9.4:** the report sits beside this spec's plan, not in the run's change folder: the run's work leaves the clone
  only if the founder pushes it.
- **§6.4 (as built, CG-T13):** `change-plan` has a fourth marked section. Copied as is, `plan`'s web-product cuts
  would push a change to a Go leaf toward an `/api/` OpenAPI contract that `nidavellir-go` drops.
- **§6.3 (as built, CG-T09):** a committed link fails the node rather than being copied as a link. The spec said
  "as the export does today", but `snapshot.Export` refuses links; keeping links would need a second export mode
  (B-406). The umbrella and its four engine leaves have no committed link.
- **§7.2 (as ruled, CG-T07, the founder 2026-12-13):** the baseline found three rules that the engine leaves, written
  before the realm, cannot meet, and the founder ruled each one:
  - Lint: each engine leaf keeps a `.golangci.yml`, the realm's config with narrow exclusions for the findings it
    holds today, declared as a loosening (B-407).
  - Pins: `deps` accepts pseudo-versions under `github.com/ouroboric-dev/` only (B-408).
  - Image: it carries node and npm, and the egress adds `registry.npmjs.org`, as `midgard-react`'s has, for gleipnir's
    `.mjs` tools; `npm ci` holds the lockfile's integrity hashes.
- **§9.2:** the release moves ouroboric's pointer, which waits for B-401 (ruling P17 of the check-standards ledger).
- **§3.8 (as built, CG-T08, P23):** yggdrasil listed `realms/nidavellir-go` at its first commit (yggdrasil#277), before
  the realm's pack landed, so the realm repo's `check-standards` chain (ouroboric, yggdrasil) passed from its first pull
  request. The second half (yggdrasil#289) moved the pointer to the realm's released `main` and ran `ygg doctor`; its
  realms line was OK.
- **§3.1 (as built, CG-T14, P19):** voluspa's test parses the graph `change`: ids in order, binds, layouts and
  parameters. Voluspa has no jormungandr dependency, so the smoke (CG-T15) proves the full resolution against the
  steps, not a unit test.
- **§3.7 (as built, CG-T10, P22):** "not this run's" means a committed file whose last commit lacks the run's mark. An
  untracked file in the change folder is overwritten, as `layout: docs` does.
- **§3.8 (as built, CG-T06, P24 and P25):** the realm's static rung refuses any new or changed file that carries a
  "Code generated ... DO NOT EDIT" header. The realm has no generator, and a forged header could switch lint off.
  `devcontainer/Containerfile` is guarded again, as in `helheim-go`.
- **§3.8 (as built, CG-T07, B-409):** the engine baseline (`nidavellir-go/scripts/baseline.sh`) runs the ladder in the
  realm's image without the sandbox's egress or limits. It proves the ladder runs on the leaves, not the egress.
- **§3.8 (as built, CG-T15, P30, 2026-12-13):** the realm's image took node and npm with `COPY --from=<image digest>`.
  Odin's stack build (`gleipnir/sandbox/stackbuild.go`) pulls only `FROM` images and copies only from stages, so the
  first real smoke stopped at `ygg sandbox build`. The realm now has a `node` stage by the same digest, and a test
  holds its Containerfile to the stack build's rule (`nidavellir-go#3`).
- **§4 (criterion 3, CG-T15):** the content smoke passes unchanged on the same build. CG-T15 records both outputs in
  ouroboric#139.

## 9. Coordination

- The peer session builds binding contract stage 2 in the same files: Gungnir's `schema/graph.go` (CS-T11c), Odin's
  inputs and scratch sessions (CS-T16) and Gleipnir's `ygg-submit.mjs`. Each task here that touches those files is
  announced to it before it starts, and the later of two overlapping pull requests stacks on the earlier.
- Odin's Gungnir pin moves past this spec's Gungnir tasks only after Gleipnir knows their contracts, and after Odin's
  first pin past CS-T11 has landed with the `scenarios` gate row (CS-T15).

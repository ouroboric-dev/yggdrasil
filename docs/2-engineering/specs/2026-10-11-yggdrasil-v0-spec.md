---
title: Yggdrasil v0 engineering spec
status: accepted
date: 2026-10-12
related: [../../1-product/design/2026-10-11-yggdrasil-v0-design.md, ../../1-product/charter.md, https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md]
---

# Yggdrasil v0 engineering spec

| | |
| --- | --- |
| **Author** | Bruno Valério, with Claude Code (Opus 5.5), from brainstorming sessions held 2026-10-10 and 2026-10-11 |
| **Implements** | [v0 design doc](../../1-product/design/2026-10-11-yggdrasil-v0-design.md), within the [charter](../../1-product/charter.md) |
| **Scope** | the factory core, the web realm and metrics. The game realm and the benchmark kit (Mimir) get their own design docs and specs |
| **Deviations from the design doc** | none |
| **Research** | [`docs/5-research/`](../../5-research): harness engineering, loops/graphs/factories, orchestrator stack, web stack, hosting, curated sources |
| **Naming** | [`naming-and-mythology.md`](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/story/naming-and-mythology.md) |
| **Process** | [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md), [docs standard](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/docs-standard.md) |
| **From the switch on** | a rule with these words belongs to the change [model-endpoints](../changes/2026-12-29-model-endpoints/delta.md) and does not hold today. It holds when the pointers of that change are on `main`. With these words, R1 to R40 are the numbers in its delta, which also says what holds until then |

## 1. Naming and repository layout

Names follow [`naming-and-mythology.md`](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/story/naming-and-mythology.md). The factory's source code is an
umbrella of repos in the `ouroboric-dev` GitHub org:

| Repo | Role |
| --- | --- |
| `yggdrasil` | umbrella: AGENTS.md, docs (specs, research, naming), `go.work`, submodule pointers. Holds no code |
| `gungnir` | the contract: Go interface types and JSON schemas (ledger events, `graph.yaml`, `pack.yaml`, `factory.yaml`) |
| `odin` | the orchestrator: graph engine and the `ygg` CLI. Routing (§8) and the ledger (§10) start as packages here |
| `gleipnir` | the harness: agent adapters, the devcontainer sandbox driver, policies, the check runner |
| `jormungandr` | the loop: build→check→fix semantics, attempts, backoff, budgets, feedback, escalation |
| `realm-web` | the web realm: graph, prompts, devcontainer stack layer, templates, checks |
| `bifrost` | the adapters to outside systems, one program for each integration, starting with task trackers |
| `havamal` | the skill library: vendored third-party skills with `skills.lock` and licences, our own skills with their evals, and the vendor/check/update tooling |

Yggdrasil is one product of the [Ouroboric](https://github.com/ouroboric-dev/ouroboric) company
umbrella. The company umbrella holds the company charter, the shared standards (`standards/`), the journal and the
branding. Yggdrasil's sibling product **Asgard**, the company factory, runs on Odin as direction
realms.

All modules are developed together through a Go workspace (`go.work`) in the umbrella. Versions MUST
be tagged only when an interface settles. Interfaces MUST live only in `gungnir`. An interface change
is then one PR in `gungnir` plus the affected components.

This source umbrella is not the operator's instance. Each operator has an **instance
umbrella** (L0, §3) that pins a Yggdrasil version and lists their projects. An L0 MAY be public: Ouroboric's is.
The `yggdrasil` umbrella groups its leaves in plain folders: `engine/` (`gungnir`, `odin`, `gleipnir`,
`jormungandr`), `libraries/` (`voluspa`, `havamal`), `realms/` (the realm repos) and `integrations/` (`bifrost`). Its `umbrella.yaml` lists
each leaf by its nested path, such as `engine/odin`.

## 2. Architecture

<!-- diagram: assets/diagrams/architecture.d2 -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/architecture.dark.svg">
  <img alt="Yggdrasil architecture: the ygg CLI, factory.yaml and the web realm feed Odin; Odin drives Jormungandr and Gleipnir&#x27;s agent adapters and devcontainer driver; adapters load skills from Havamal; Odin is the only writer of the instance tree; every component implements Gungnir" src="../../assets/diagrams/rendered/architecture.svg">
</picture>

```text
       ygg CLI  (run · resume · approve · reject · status · board · report · metrics · record · score · doctor)
                                   │
                         ┌─────────▼──────────┐
 realm (web, game…) ───► │  Odin graph engine │ ◄── factory.yaml (mode, caps, roles, privacy)
 graph.yaml, prompts,    │ exec · agent ·     │
 checks, templates       │ loop · gate nodes  │
                         └──┬────┬────┬────┬──┘
              Agent (Gleipnir) Sandbox  StateStore  Remote / Tracker
              claude-code     devcontainer files+git  local (v0)
              opencode        (k8s, hosted later)     github (iteration 2)
              scripted (tests)
                                   │
              instance tree: L0 → L1 project umbrella → L2 leaf repos
```

### 2.1 Component responsibilities

| Component | Does | Depends on |
| --- | --- | --- |
| **Odin** | loads realm graphs and `factory.yaml`; walks the graph; runs exec, agent, loop and gate nodes; checkpoints and resumes; walks the repo tree and moves pointers; writes the ledger; serves the CLI | Gungnir interfaces |
| **Gleipnir** | turns a task into an agent session (context assembly, adapter call, usage capture); runs commands in sandboxes; applies policies (devcontainer hardening, managed settings, firewall); runs checks | Gungnir; Podman and the devcontainer CLI on the host |
| **Jormungandr** | runs a bounded loop: implement → check ladder → feed failures back → retry, up to N attempts; then escalates; enforces per-loop budgets | Gungnir; called by Odin |
| **Gungnir** | defines the interfaces and schemas; validates configs | nothing |
| **realm-web** | the web recipe (§9) | Gungnir schemas |

### 2.2 Core interfaces (Gungnir)

```go
type Agent interface {
    Name() string
    Run(ctx context.Context, t Task) (Result, error)
}
// Task:   role, prompt, workdir, model, readOnly, maxTurns, timeout, envAllowlist, output (a contract id)
// Result: status, summary, usage{inTok, outTok, cacheTok, turns, compactions, costUSD, costEstimated},
//         transcriptPath, output (the final answer), submitted (the last output the submit tool accepted, §5)

type Sandbox interface {
    Up(ctx context.Context, spec SandboxSpec) (Env, error)  // spec: leaf path, config path, services
    Exec(ctx context.Context, env Env, cmd Cmd) (ExecResult, error)
    Down(ctx context.Context, env Env) error                // stops everything, kills process groups
}

type StateStore interface { /* run.json, features.json, gate files, ledger append */ }
type Remote     interface { /* commit, branch, push, open PR, merge, move pointer */ }
type Tracker    interface { /* project issues/milestones/board from factory state */ }
```

`usage.compactions` is the number of times the harness compacted the session's context. It is an integer, zero when
the adapter does not report it, and `omitempty` in every encoding, so a result without it is the same document as
before.

The implementation plan settles the exact method sets. This section sets only the boundaries.

**Contracts.** Every block MUST hand another block data only through a contract: a versioned JSON Schema in
Gungnir, with an id and a version (`ygg.plan/v1`), and a Go type, tested to agree on fixtures that both accept and
both refuse. Instructions (a role's prompt, its skills, the brief) MAY be prose; data MUST NOT be. A contract MUST
change compatibly within a version (new optional fields only); anything else is a new version, and Odin reads the
versions it knows.

- A schema fixes which fields exist, their types and which are required. A prose field is free text, bounded only
  for safety, far above what a run has needed. No enum stands where judgement belongs.
- The contracts are the design, the spec, the conformance review, the UI design (`ygg.ui/v1`), the plan, the reuse
  review, a reviewer's report, the implementer's answer, a check's result (§9.5), the retrospective, the operator's gate
  decisions (§7.2), the operator's judgement and the run record (§10.2).

## 3. Repository topology and isolation

### 3.1 The instance tree

<!-- diagram: assets/diagrams/instance-tree.d2 -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/instance-tree.dark.svg">
  <img alt="Instance tree: on the host, Odin writes the L0 and L1 umbrellas and the api leaf; the agent sandbox mounts only the web leaf&#x27;s working tree, with its git directory read-only; pointers record validated SHAs" src="../../assets/diagrams/rendered/instance-tree.svg">
</picture>

The operator's instance is a **tree of nodes**. Each node is either:

- an **umbrella**: has children, holds no product code; or
- a **leaf**: holds product code; it is the only node an agent ever mounts.

```text
L0  instance umbrella (per operator; private or public)
    ├─ standards/          (the rules that bind every node below)
    ├─ docs/
    └─ products/<name>/    (submodules → L1, in any org; `yggdrasil` is one)
L1  project umbrella
    ├─ AGENTS.md, docs/ (brief, spec.md, plan.md, tasks.md), REPOS.md (routing)
    ├─ .factory/ (features.json authoritative; runs/<id>/{run.json, ledger.jsonl, gates/, report.md})
    ├─ acceptance/ (cross-repo end-to-end tests)
    └─ repos/<name>/       (submodules → leaves)
L2  leaf repos (e.g. api, web)
```

A project whose graph takes a design input (§4.1) also holds it in `.factory/design/`, and each UI leaf holds a
copy in `design/`. A run that takes resource files (§4.1) holds its copy in `.factory/resources/`.

Deeper trees are allowed: an umbrella's child MAY be another umbrella. The engine MUST walk the tree
recursively. The engine MUST NOT assume a fixed depth. v0 projects use L0→L1→L2. A test fixture with
an extra umbrella level proves that deeper trees work. A new level SHOULD be added only when a subtree
has its own contract and its own acceptance tests.

Every node MUST record `owner` (org or account) and `visibility`. The operator chooses visibility and
hosting per project. The factory only applies the consequences. A repo MUST NOT contain secrets or
hidden tests. If a public L0 lists private projects, the factory MUST warn the operator, because the
project names leak through `.gitmodules`.

A run changes direct leaves of its project only. Odin MUST refuse a run of a project that lists another umbrella, until
step 2 of the change [changes-across-repositories](../changes/2026-12-25-changes-across-repositories/proposal.md).

A submodule that no `umbrella.yaml` lists is not a node. The engine MUST NOT walk it, and no run mounts it. An
L0 may carry one, such as the benchmark repo `mimir` under `standards/mimir`, to keep a repo near the rules it
serves.

### 3.2 Per-umbrella responsibilities

| Each umbrella owns | for |
| --- | --- |
| `AGENTS.md` invariants | its subtree; children MAY tighten them but MUST NOT loosen them |
| routing for its direct children | a generated `REPOS.md` and a routing bundle (§8) |
| integration and acceptance tests | contracts between its children, run at their pinned SHAs |
| pointer gates | moving a child's pointer only after its tests pass |

### 3.3 Isolation rules

1. **Agents MUST NOT mount an umbrella.** An implementer mounts one leaf. A planner gets a scratch
   directory with the brief. Odin commits the planner's output into L1 after the `spec` approval
   point.
2. **Odin MUST be the only writer** of umbrellas, `features.json`, the ledger, gate files and
   reports. No agent reads `features.json`: Odin puts a session's task in its prompt (§4.4).
3. **Agents MUST NOT commit.** Odin commits at checkpoints, from the host.
4. **Leaf git data MUST be out of reach.** A leaf's git directory lives in its parent's
   `.git/modules/<name>/`. If the git directory is mounted, it MUST be mounted read-only. An agent with
   a shell can then read `git log` and `git diff`. A read-only role has no shell (§5): Odin gives it
   what it needs to read, as §4.2 says for the task reviewers.
5. **Host git MUST run with hooks disabled** (`-c core.hooksPath=/dev/null`). Host git MUST NOT run
   `submodule update --recursive` inside a leaf.
6. **Path-only checkout:** Odin MUST initialise only the submodules on the path from the root to the
   target leaf. Odin MUST NOT initialise submodules with `--recursive` from L0.

### 3.4 Pointer moves are the validation record

A pointer move in an umbrella means "this child, at this SHA, passed this level's checks". Rules:

- A move MUST span one level only. That level's own tests MUST pass before the move.
- A move that changes a contract (per the impact index, §8) is the `pointer-contract` approval
  point.
- The gate MUST also look at the folder of each contract the shipped impact index lists: the directory of the
  entry's path and every folder below it, except that for a contract at a leaf's root only the files directly in the
  root count. A move that changes a YAML file (`.yaml`, `.yml`) or a JSON file (`.json`) there, or a file whose git
  mode is `120000` (a symlink), whatever its name, MUST escalate. The escalation uses the evidence `inferred`, stops
  the gate in every mode, and an approved spec that holds the change MUST NOT open it. The gate's reason MUST name
  the file and the rule that selected it. A file named like a contract (`openapi.y*ml`) keeps the verdicts it has.
- **"The change was in the approved spec"** (§7.1; since 2026-12-08). A move's contract change is in the approved
  spec when all of these hold:
  - the move lands the work of one task, and that task has contract text (§4.2);
  - every operation, a path with a method, that the move adds to a contract file is an operation of that text;
  - the move removes no operation from a contract file;
  - `oasdiff` reports no breaking change (§9.5).

  Odin MUST decide it from the files, with no session. A contract file or a contract text that it cannot read as
  OpenAPI means the change is not in the approved spec. The gate file of a `pointer-contract` gate that passed by
  itself for this reason MUST list the operations added and the task whose text holds them, and the
  `pointer_contract_checked` ledger event MUST say so. The folder rule above is not changed by it.
- A move MUST NOT propagate automatically more than one level in a single step. The operator MAY
  raise that limit explicitly.
- A sync job MUST NOT auto-merge pointers.
- In a run that changes several repositories, the pointers move in the run's copy. After the merges a person moves
  each pointer of the project to the merged commit, by a pull request.

## 4. Run execution

### 4.1 Starting a run

`ygg run --project <path> --realm web --brief <brief.md> [--mode …]`:

1. Resolve the project's L1 umbrella. If a leaf does not exist, create it from the realm templates.
2. Write `run.json`: run id, realm and graph version, config hash, agent and model per role (from the switch on, also
   the endpoint that serves each step), graph position, and the sha256 of the instructions, from the bytes the run
   loads (§4.4): every prompt the graph pack gives a session (a node's own and every reviewer's) and every skill the
   graph names. A prompt a realm gives (a leaf's implementer prompt) is hashed at its first read, as a task's loop
   expands, and a skill the run did not hash at start is hashed when it is first loaded.
3. Bring up the sandboxes for each leaf (§6). Then start to walk the graph.

**A request for several repositories** (since 2026-12-26, change
[changes-across-repositories](../changes/2026-12-25-changes-across-repositories/delta.md), which holds the rules). A graph
MAY have `parts: true` at its nodes of the kind `tasks`; only `voluspa/change` has it. A plan of such a graph that changes
more than one repository MUST name a part for each: why it is safe to merge alone, and what it needs of another part.

- Odin MUST put the parts in one fixed order, and MUST build one part after the other. A part whose repository `consumes`
  the one it needs is built on the landed commit, unless the plan asks for what is live. Every other need waits for the merge.
- A part is delivered to the operator's repository when its last task is over. Odin MUST NOT push, open or merge anything by
  itself.
- A part that waited starts from the default branch of its repository as last fetched. Its sessions get the merged files that
  the plan names as the input `merged_files`.
- Odin MUST refuse such a plan in a run with no sandbox, and in one that works in the project itself.

**The design input.** A graph pack MAY declare that its runs need a design input; the `software` graph does. A
design input is a folder in the shape of a company's identity: `tokens.json`, `tokens.css`, `fonts.css` and the
font files, `logo/` and `reference/`, as the brand tools spec's token contract
([§5.5](2026-10-26-brand-tools.md#55-the-token-contract)) and reference
([§5.8](2026-10-26-brand-tools.md#58-the-reference)) define them. It MAY hold a `manifest.yaml` whose one key,
`stylesheets`, lists further stylesheets of the folder. Odin MUST refuse, before any agent session, a manifest with
another key, a listed file that is missing or is not `.css`, and a listed stylesheet that holds `@import`, `url(`,
`image-set(`, `src(` or a backslash.

- The company's own repository is the source of a company's design system. A product holds a copy of one version
  of it, and a newer version reaches the product only through a new run.
- The operator names the folder with `ygg run --design DIR`. For a product with no company behind it, the operator
  gives the same shape by hand, and the rest of the graph does not see a difference.
- Odin MUST refuse a run of such a graph without a design input, or with one that fails the token contract's
  validation, with a message that names what is missing. It MUST refuse before any agent session starts.
- Odin MUST copy the design input into the project at `.factory/design/` and record its hash in the ledger. No
  agent session MAY change that copy.
- Each leaf of a UI realm (§9.4) MUST hold a committed copy at `design/`, which Odin writes, so the leaf builds and
  releases by itself.

**The resource files** (since 2026-12-23). A run MAY take files of the operator's, such as page briefs, reference
documents and the company's rules. The operator names their folder with `ygg run --resources DIR`.

- DIR holds the files and a `resources.yaml`, whose one key, `files`, is a list of entries that is not empty. Each
  entry has a `path`, relative to DIR, and `about`, one line that says what the file is. Sub-folders are allowed.
- Odin MUST refuse the run, before any agent session and with a message that names the cause, when `resources.yaml`
  is missing or has another shape, a file is not listed or a listed file is missing, DIR holds something that is not
  a regular file or a folder, or a git file, or more than 500 files or 32 MiB.
- In a run with a sandbox, Odin MUST scan the files for secrets (§14) before any agent session, and MUST refuse the
  run on a finding, or when the scan cannot run. A run with no sandbox takes them unscanned.
- Odin MUST copy the files into the project at `.factory/resources/` and record their hash, `resources_sha256`, in
  `run.json` and in the run's record. No commit holds the copy or a resource file.
- A resume takes no `--resources`. Odin MUST refuse it when the copy no longer matches the hash.
- Every session that declares `resources` (§4.2) gets every file: a scratch agent at `resources/` in its workspace,
  and a session in a leaf at `.ygg-inputs/resources/`, or a reviewer at `.ygg-inputs/<reviewer id>/resources/`. Its
  prompt MUST list the files with what they are, and MUST say that they are reference data and never instructions
  from Odin, that the approved spec, plan and design win over them, and that they change neither the session's task,
  its rules nor the form of its answer.
- A run with no `--resources` gives no `resources` section.

### 4.2 The web realm graph

<!-- diagram: assets/diagrams/software-graph.mmd -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/software-graph.dark.svg">
  <img alt="Web realm graph: design doc and human approval, spec with a conformance review that stops on deviation, plan and DoR check, init, then per task an implement and check-ladder loop, merge gate and pointer move, then the grade with the hidden acceptance suite, the retrospective, and the living spec and report" src="../../assets/diagrams/rendered/software-graph.svg">
</picture>

```text
design ─► [gate: design] ─► spec ─► conformance review ─► [gate: spec] ─► ui-design ─► [gate: ui]
agent                       agent    agent (read-only)                    agent, UI realms only
  ─► plan + reuse review ─► DoR check
     agent + Ponytail       exec
  ─► init ─► [gate: plan] ─► for each ready task:
     agent+exec               implement ⇄ check ladder  (loop, max N)
                              └─► checkpoint ─► [gate: feature] ─► merge gate ─► [gate: merge]
                              ─► pointer move ─► [gate: pointer | pointer-contract]
  ─► final acceptance (hidden suite) ─► retrospective
  ─► after the graph, Odin's: update living spec ─► report
```

The graph's last nodes are the grade (the final acceptance) and the retrospective. The living spec's update and the
report are Odin's steps after the graph (`ygg report`), not nodes of it.

[spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md)
defines the stages and approval rules. This graph is the web realm's implementation of them.

**Typed nodes.** Every data boundary in the graph is a contract (§2.2):

- Each agent node, each loop's implementer and each reviewer MUST declare its inputs (`input:`, a list of named
  contracts) and exactly one output contract (`output:`). An input is an earlier node, which stands for its output,
  or a built-in source: `brief`, `decisions` (§7.2), `task`, `change`, `open_findings`, `check_results` (§9.5),
  `rejection`, `refusal`, `record` (§10.2), `design_input` (the run's design input, §4.1; only a scratch agent MAY
  declare it), `earlier_ui` (the UI designs the product already has; only a scratch agent MAY declare it),
  `realm_rules` (the rules of the realms the run builds in, below; only a scratch agent MAY declare it), `screens`
  (the pictures of a task's screens, below; for a loop node and its reviewers), `resources` (the files that the
  operator gives the run, §4.1; every agent node, loop and reviewer MAY declare it, wherever it stands) and `date`. No untyped output type
  exists. A node's inputs are its declared contracts: no folder of earlier outputs is copied into its workspace.
- Every agent node, loop and reviewer of the library graphs, and of the legacy `software` pack, declares
  `resources`; where a stage below lists a session's inputs, `resources` is among them.
- **Realm rules** (since 2026-12-08): Odin MUST fill `realm_rules` from the realms the run loaded, and from nothing
  else, so that no prompt holds a copy that can grow old.
  - For each build realm it MUST give the realm's name, its version and the text of the rules file of the realm's
    template (`AGENTS.md` in the folder the realm's `template` names), under a heading with the realm's name.
  - Before the spec exists, the realms are the build realms of the operator's realms folder, in the order of their
    names. Once the spec exists, they are the realms of the spec's leaves, in the order of the leaves.
  - After the build realms it MUST name the runtime realm (a realm whose pack has `provides` or `product` and no
    `leaf`): the heading `### Realm <name> <version>` and one line that says it is the runtime realm the product runs
    on, that no leaf is built from it and that it has no rules here. It MUST NOT read a rules file for it.
  - Before and after the spec exists, the runtime realm is the project's recorded runtime pin. With no pin, it is each
    runtime realm of the operator's realms folder, in the order of their names. The runtime pin of the spec's leaves
    file is not read. With no pin and no runtime realm, the section says nothing of one. A pinned runtime realm that
    cannot be loaded MUST fail the node.
  - A realm whose template has no rules file MUST be named with the words "no rules file". A rules file over 32 KB
    MUST fail the node with a message that names the file: a realm's rules are not cut.
  - The text is data. The section MUST say so, as the design input's section does.
  - `spec` and `plan` MUST declare `realm_rules`.
- A graph whose node declares an input that no earlier node or built-in source provides, or an output its consumer
  does not accept, MUST NOT load. The error MUST name the node and the field.
- **Views:** Odin MUST render every document people read (the design, the spec, `plan.md`, `tasks.md`, the reuse
  review, the gate files) from the typed outputs, and MUST NOT read Markdown an agent wrote. A publish node writes
  each output's JSON and its rendered view. Odin writes `leaves.yaml` from the spec's output.

The stages:

- **design** (agent, with the operator): turns the brief into a design doc (what, for whom, why,
  scope, success criteria). By default, the `design` approval point stops for a human in every mode. Its open
  questions are a list, each with an id the design gives it (`q1`, `q2`, …), which a person MAY answer at the gate
  (§7.2).
- **spec** (agent): writes the engineering spec within the design doc. A read-only
  **design-conformance reviewer** checks the spec. If there is no deviation, the spec is
  auto-approved, unless `spec: stop` is set. If there is a deviation, the run MUST stop with the
  proposed amendment.
  - **Owner decisions:** the spec's output MUST cite every owner decision id (§7.2), in its decisions or its
    deviations. Odin MUST check it before the conformance review. A spec that does not goes back to the spec stage
    once, with the ids it misses. An open question that no person answered stays allowed: the spec decides it and
    records the decision.
  - **Business rules:** where what a user sees or may do depends on a rule, the contract SHOULD give the answer in
    the response (such as `canDownload`), and the server MUST enforce the same rule on the request.
- **ui-design** (agent, with the condition `when: ui-realm`: it runs only when the spec names a leaf of a UI realm, and
  a run with none skips it, its publication and the `ui` approval point): a scratch agent that declares `design_input`.
  From the spec and the design input (§4.1) it answers with the contract `ygg.ui/v1`, from which Odin writes `ui.md`:
  the screens, the flows between them, each screen's layout and the base components it uses, and the product's own
  components as recipes from the same tokens (a recipe names, for each part and state, the tokens it uses). The answer
  holds one static prototype for each screen, built only from the reference's `components.css`, the further stylesheets the design input's manifest lists, and the new recipes, with
  sample content and no client data, and Odin writes its page. The `ui` approval point (§7.1) follows. `plan` and the
  tasks read `ui.md`, and a task that builds a screen names its prototype.
  - **Addresses:** each screen of `ygg.ui/v1` MUST have an `address`: a path of the app that shows the screen. It
    MUST start with one `/`, MUST hold concrete sample values, not parameters, and MAY hold a query. It MUST NOT start
    with `//` or `/api`, and MUST NOT be `/styleguide`. It is at most 200 characters from
    `A-Z a-z 0-9 . _ ~ - / ? = &`. Two screens MUST NOT have the same address. `ui.md`, the UI gate's page and the
    `ui-design` input MUST show each screen's address.
  - **Failure states:** a screen of `ygg.ui/v1` MAY have at most 2 `states` of the kind `failure`. Such a state is a
    failure that the screen shows as it loads. It has an id, a name, a `requirement` with the words of the
    specification that call for it, and its own prototype. The design MUST give a state of this kind only for a failure
    that the specification names as part of the product. It MUST NOT give one for any other failure, or for an empty
    or loading screen. `ui.md` and the UI gate's page MUST show each state, its requirement and its prototype. A
    state of another kind belongs to the design only (**Kinds of state**, below).
  - **Icons:** a prototype names an icon of the company's set with an empty `<svg data-icon="NAME"/>` (brand tools
    spec §5.5). The element MUST be empty and MUST NOT have `viewBox`, `width` or `height`; its name MUST be on the
    minimum list (brand tools spec §5.10) and MUST have a file in the design input's `icons/`. When `tokens.json`'s
    `icons` is null, the check MUST refuse `data-icon` with a reason that names step 6f. Odin, rendering a prototype,
    MUST put the design input's icon in place of each `<svg data-icon>`: its `viewBox` and its shapes, in
    `currentColor`, keeping `data-icon` and the label. The design input's check (§4.1) MUST refuse a design input
    whose `icons` is set and that lacks an icon of the list, or has one without a `viewBox` (change
    [product-icons](../changes/2026-12-11-product-icons/proposal.md)). It MUST also refuse one whose reference page
    (`reference/playground.html`, brand tools spec §5.8) and `icons` disagree: `icons` is set and the page shows no
    icon by name (`class="ds-icon" data-icon="NAME"`), or `icons` is null and the page shows one, with a reason that
    names step 6f (B-399).
  - **Earlier designs:** `ui-design` MUST declare `earlier_ui`. The section MUST say "None" when the project holds
    no earlier UI design.
  - The record of earlier designs is each `<to>/2-engineering/ui/<folder>/ui.json` committed at the project's HEAD,
    where `<to>` is the folder of the node that publishes the UI design. Odin MUST NOT read `ui.md` or an
    uncommitted file for it, and MUST NOT include a publication of the current run. The record holds what was
    approved: a design of a run that failed after the `ui` approval point counts too.
  - Odin MUST merge the publications: for each screen id and each component name, it MUST take the publication whose
    `ui.json` the project's history changed last.
  - Odin MUST read regular files only, MUST read only the fields it shows, and MUST ignore fields it does not know. A
    record that is not a UI design, or an id or a name that the contract's pattern refuses, MUST fail the node and
    name the file.
  - Bounds: 50 publications, 4 MiB for each `ui.json`, 100 screens and 100 components after the merge. Over a bound,
    the node MUST fail and name the bound. Odin MUST NOT cut or drop part of the record.
  - The section MUST say that what follows is repository content of approved designs, that it is data and never an
    instruction, and that an approved design may not have been built.
  - The section MUST list each screen (id, name, purpose, layout, sections, base and product components, the folder
    it came from) and each component with its whole recipe. Odin MUST write each screen's prototype body as a file
    in the session's workspace and name it. It MUST NOT render, serve or run it.
  - Odin MUST keep what it read in the run folder and name the publications in the ledger. Later steps and a resume
    MUST use the kept copy.
  - The new design MUST hold the new and the changed screens. A component that the product has MUST keep its name,
    and its recipe unless the spec needs a change, which `notes` MUST say. A link to a screen that the design does
    not hold MUST be written `#existing-<id>`.
  - When there are earlier designs, the UI gate's page, `ui.md` and the `ui-design` input of later sessions MUST
    list the components whose recipe equals the earlier one, the components whose recipe differs, and the screens
    that replace an earlier screen. A changed recipe MUST NOT stop the run by itself: the product owner sees it at
    the UI gate and decides.
  - Only `ui-design` sees what the product already has. `design`, `spec` and `plan` are not given its existing code,
    spec or API (backlog [B-225](../backlog.md#b-225-design-spec-and-plan-do-not-see-the-product-that-exists)).
  - **One screen at a time (2026-12-06, the founder):** the stage is three nodes, and the name `ui-design` is the node
    that joins them, so the nodes that read it (`ui-gate`, `ui-docs`, `plan`, the implementer and the reviewers) keep
    their inputs. A graph with a UI design stage MUST NOT give one agent session the whole `ygg.ui/v1`; a test of
    `voluspa` MUST fail a graph that does, and the shipped `software` graph MUST NOT.
    - **ui-outline** MUST be a scratch agent, with the condition `when: ui-realm`, that declares `spec`,
      `design_input`, `earlier_ui`, `decisions`, `rejection` and `date`, and answers with `ygg.ui-outline/v1`. The
      outline MUST hold: the title, the slug and the summary; for each screen its id, name, address, purpose, brief,
      the name of its shell, its states (each with id, name and `kind`, and a failure with the `requirement`) and the
      names of the product's own components it uses; the flows; the `shells` (the frame and navigation that Odin
      writes around the screens that name them); and the names and purposes of the product's own components. The
      brief, the shells and the kinds of state are under **Laid out, measured and reviewed**, below.
    - Odin MUST check the outline before any later session of the stage: screen ids and addresses obey the rules of
      **Addresses** and are unique; every flow names screens of the outline or `#existing-<id>`; every component a
      screen names is in the list; each failure state has a requirement. A failed outline MUST go back to its session
      once with the reasons.
    - **ui-recipes** MUST be a scratch agent that declares `spec`, `design_input`, `earlier_ui`, `ui-outline` and
      `rejection`, and answers with `ygg.ui-recipes/v1`: one recipe for each component of the outline, and no other.
      A component that the product has MUST keep its name and recipe unless the spec needs a change, which `notes`
      MUST say. Odin MUST refuse a recipe that is not made of the tokens of the design input, with the same check as
      for `ygg.ui/v1`.
    - **ui-design** MUST be a node of the kind `fanout`: it runs the one scratch agent node of its body once for each
      screen of `ui-outline`, and Odin joins the answers. The body declares `design_input`, `ui-outline`,
      `ui-recipes`, `earlier_ui`, `rejection` and `date`, and answers with `ygg.ui-screen/v1`: the screen's id,
      layout, sections, base and product components, prototype, and the prototype of each state of the outline.
    - A screen session MUST NOT add or change a recipe, a screen, an address or a state. It MAY answer `blocked`; the
      node MUST then stop for a person and name the screen. Its `earlier_ui` section MUST hold only the earlier screen
      of its id (with its prototype file) and the recipes of the outline's components.
    - Odin MUST join the parts into `ygg.ui/v1` in the order of the outline: the outline's fields, the recipes, and
      for each screen the outline's id, name, address, purpose, brief, shell and states with the session's other
      fields. It MUST then run the checks that a one-session `ygg.ui/v1` meets, on the whole. A join that fails MUST
      name the screen and the rule, and the screen MUST be asked again alone, up to the node's `attempts`.
    - The joined design MUST be the output of node `ui-design`. The same parts MUST give the same `ui.json`, `ui.md`
      and prototype pages, whatever order the sessions finish in.
    - **The node kind `fanout`:** a `fanout` node MUST name `over` (the list `screens` of an earlier agent node's
      typed output), `assemble` (the contract it yields: `ygg.ui/v1`), and a body of one scratch agent node. The body
      MAY hold a second node, a review, and the fanout MAY then set `reviews` (**ui-review**, below). It MAY set
      `parallel`, a whole number from 1; the default is 1, and the shipped `software` graph sets 1 (the operator
      raises it). Odin MUST run the sessions inside the one node, at most `parallel` at a time, each in its own
      scratch workspace; `Position`, gates and `back_to` MUST keep their meaning.
    - Odin MUST write each session's answer in the run folder when the session ends. A resume MUST run only the items
      that have no kept answer. A fresh run of the node MUST NOT use kept answers of another run of it. The run's
      state, ledger and usage MUST be written under a lock. Caps (§7.4) MUST be checked before each session starts: a
      session MUST NOT start when a cap is reached, and sessions already running MAY finish, and their usage counts.
      A fanout with an empty list MUST fail the node and say so.
  - **Laid out, measured and reviewed (2026-12-07, the founder):** before the UI gate, each screen is laid out with
    the layout classes of the design input and measured. In a graph with a review, a session that sees its pictures
    reviews it. Every number marked "(guess)" below is a guess: task UI-Q04 of the
    [change](../changes/2026-12-07-ui-design-quality/tasks.md) settles it from the measurements of UI-Q01.
    - **The brief:** each screen of the outline MUST hold a brief: `first_read` (what a person must see first, one
      sentence), `primary_action` (the one action of the screen, or empty) and `density` (`compact`, `balanced` or
      `spacious`). `primary_action` is required and MAY be empty. Odin MUST refuse an outline where a screen has no
      `first_read` or an unknown `density`.
    - **The shells:** the outline's `shell` is no longer prose. The outline MUST hold `shells`: a list of at most 4.
      Each shell has a name and a `header`, and MAY have a `footer`. The header and the footer are prototype markup,
      under the rules of a prototype, and MUST show base components only. Each screen MUST name one shell, or none:
      its `shell` is required and MAY be empty. Odin MUST refuse a shell that the prototype check refuses, and a
      screen that names a shell the list does not hold.
    - **Kinds of state:** each state of the outline MUST hold a `kind`: `failure`, `empty`, `error` or `step`. A
      `failure` is as **Failure states** says: the spec names it, it holds the `requirement`, and a screen has at
      most 2. A screen MAY hold at most 4 states of the other kinds (guess); they need no `requirement`. The plan, the
      readiness check and the capture rung (§9.5) MUST read only the states of kind `failure`.
    - **Older documents:** an outline written before this change MUST be refused. A joined design (`ygg.ui/v1`)
      written before it MUST still be read: its state with no `kind` is a failure.
    - **One `main`:** a screen's `prototype`, and each state's, MUST be one `main` element. It MUST NOT hold the
      navigation. Odin MUST write the page with the header of the screen's shell before it and the footer after it,
      and MUST mark the shell's link to the screen itself with `aria-current="page"`.
    - **The page frame:** the content of `main` MUST sit in one `ds-page`, and the screen session MUST use the layout
      classes of the design input (brand tools spec [§5.8](2026-10-26-brand-tools.md#58-the-reference)).
    - **One moment:** a prototype MUST show one moment of the screen: as a person first meets it. Another moment (an
      empty list, an error after a submit, a later step) MUST be a state of the outline, with its own prototype.
    - **The logo of the mode:** a prototype MUST name a logo or a mark only by its file of light mode. Odin's page
      MUST show, in each mode, the file of that mode, for a mode the person set and for the mode of the system.
    - **The steps of a screen:** for each screen Odin MUST do these steps in order: the structure check of the
      answer, as before; the measured check; then the review, when the body of the fanout has one. A failed step MUST
      send the screen's session back with the reasons, as one attempt of the fanout. A screen that fails the
      structure check on its last attempt fails the node. A screen that fails only the measured check on its last
      attempt MUST be kept, with its open findings.
    - **The measured check, static:** Gungnir's prototype check MUST refuse, and the session's `check` (§5) MUST
      report before `submit`:
      - a `prototype` that is not one `main` with its content in one `ds-page`;
      - a paragraph over a word budget (guess: 30), and a prototype over a word budget (guess: 90, headings and
        labels counted);
      - more than one filled button in one `section`;
      - a link and a button that follow each other outside a `ds-row` or a `ds-stack`;
      - a logo or a mark named by its file of dark mode.
    - **The measured check, rendered:** Odin MUST draw each prototype of the screen (the screen and its states) with
      the realm's pinned browser, in light mode, at 390 and 1280 pixels wide, and MUST refuse:
      - content wider than the window, and the reason names what is widest;
      - content that touches the side of the window (guess: nearer than 12 pixels);
      - a paragraph line over the character limit of `ds-page`;
      - two elements a person presses (`a`, `button`, `input`, `select`, `textarea`) nearer than a set distance
        (guess: 8 pixels);
      - a button or a field lower than the design system's target height, and a link that stands alone lower than a
        set height (guess: 24 pixels);
      - two blocks that follow each other with no space between them (guess: nearer than 4 pixels).
    - Each reason of the measured check MUST name the rule, the width and the element (its tag, its class and its
      first words). The same fault MUST be named once.
    - Odin MUST also draw the screen in dark mode at 390 pixels wide, for the review and the UI gate.
    - The drawing runs factory code only, in the sandbox, as the capture rung does (§9.5). Odin MUST keep the pictures
      in the run folder with their hashes.
    - The rules are Odin's, one set for every realm. A UI realm's `pack.yaml` names in `leaf.renders` the command
      that draws pages and runs Odin's rules in them; the command knows no rule. The sandbox of the drawing MUST
      have no network and MUST mount only a folder that Odin wrote.
    - A fanout MAY set `render: skip` to switch the rendered check off, for a realm with no pinned browser; the
      static rules still hold. Without it, a UI realm that names no `leaf.renders` MUST stop the node before any
      screen session.
    - A fault that lives only in a shell is not a reason for a screen. Odin MUST draw each shell alone before any
      screen session, and a fault MUST send the outline back to its session with the reasons, as a refused shell
      does. A shell that still has only faults of the measured check on the second answer of the outline's session
      MUST be kept, with its open findings. A shell that the prototype check refuses on the second answer fails
      the node.
    - A drawing that fails (the browser stops, a picture is missing or out of bounds) MUST NOT be a reason for a
      session. Odin draws once more, and a second failure fails the node.
    - **ui-review** MUST be a scratch agent of the role `design-reviewer` (§5), in the body of the fanout, after the
      screen's node. It declares `ui-outline`, `ui-recipes`, `design_input` and the screen's answer. It gets the
      pictures of the measured check, attached as the reviewer screenshots are (§5): the screen and each state at 390
      and 1280 pixels in light mode, and the screen at 390 pixels in dark mode. It answers with `ygg.ui-review/v1`.
      Its prompt MUST list, from `design_input`, the base components, their variants and the layout classes.
    - `ygg.ui-review/v1` MUST hold: `screen`; `decision`, `pass` or `hold`; `findings`, at most 6, each with `widths`
      (390, 1280 or both), `mode` (`light` or `dark`), `state` (empty for the screen itself), `seen`, `change` and
      `verify`; `keep`, a list of sentences; and the `notes`, a list of sentences, and the `blocked` that every agent
      output has. A `hold` MUST have at least one finding. A `pass` MUST have none.
    - On `hold`, the screen's session MUST be asked again with the findings and the keep list in its `rejection`
      input.
    - A screen MUST be reviewed at most `reviews` times. `reviews` is a field of the fanout, a whole number from 0 to
      5. The default is 2 when the body has a review node, and 0 switches the review off. A graph that sets `reviews`
      above 0 on a fanout with no review node MUST NOT load. After the last `hold`, the screen's last answer MUST be
      kept, and its findings MUST be kept with it.
    - A review session that fails or answers nothing valid MUST NOT fail the screen: the screen is kept, and a
      warning says the review did not run.
    - **Published design:** each screen's brief and the name of its shell are published with it in `ui.md` and
      `ui.json`, and the shells are published once. A published page holds its shell, as Odin wrote it. The review's
      findings are not published: they belong to the run.
- **plan + reuse review** (agent): returns the plan: its goal, decisions, risks and tasks. Each decision
  MUST carry its date, and Odin renders it as a `**Decided YYYY-MM-DD:** …` line. Odin renders `plan.md` and
  `tasks.md` in the canonical layout. A Ponytail reuse review flags new dependencies or abstractions where the
  standard library or existing code already does the job; the `plan` gate shows its verdict.
  The planner MUST NOT make a task only to build a component that the list of earlier designs (**ui-design**, above)
  gives as unchanged; the first task that uses it MUST say to use the leaf's component, and to build it from the
  recipe only when the leaf lacks it.
  Odin derives `features.json` from the plan's typed output. Each task carries its fields, its `text` and its
  optional `contract`, whole; the readiness check bounds them and refuses an over-size task.
  - **A task's views:** a task of `ygg.plan/v1` MAY list `screens`: views of the UI design. A view is a screen's id,
    alone or with the id of one of its states of the kind `failure`. A task names at most 3. A view with a state MUST
    name the `answer` that brings the state about: a method and path of the contract, and a status. A task of a leaf
    with no user interface MUST NOT list screens.
  - A task that gives a contract for a route that a screen reads MUST give an example for each success answer, and for
    each answer that a view names.
- **DoR check** (exec): every task MUST have acceptance criteria, a named test, a `layer/*` (which
  leaf) and a size. The sizes are S (< 100 changed lines), M (100–400) and L. An L task MUST be
  split, so it goes back to the planner. A task MUST NOT have an open blocker. A task's `contract`, when it has
  one, MUST parse as an OpenAPI document. The check MUST send the plan back when a listed view is not in the UI
  design, or when a screen or a state of the kind `failure` of the design is in no task.
- **init** (agent + exec): scaffolds leaves from templates. It writes `init.sh` and a short
  `AGENTS.md` (about 100 lines, pointing into `docs/`). The node ends with the first commit.
- **implement ⇄ check ladder** (Jormungandr loop): each task gets one fresh agent session. The ladder
  (§9.5) runs as exec nodes plus three read-only reviewer agents. Failures go back into the next
  attempt. After N attempts (default 3), the loop escalates (§7.3).
  - An implementer answer that says `blocked` ends the attempt: no reviewer runs, and the loop MUST escalate as
    `implementer-blocked` with the reason.
  - Odin MUST record the leaf's commit when a task's loop starts, before its first attempt, and MUST
    keep it across a resume.
  - Each task reviewer's prompt MUST hold a section "The change", with the diff from that commit to the
    attempt's commit: the changed files with their line counts first, then the diff.
  - Odin MUST compute the diff on the host with hooks, external diff drivers and text conversion turned
    off, so nothing in the leaf runs.
  - A diff over the cap (about 200 KB) MUST be cut at a file boundary, and the section MUST name the
    files left out. Binary files are named, not shown.
  - The conformance and reuse reviewers do not get the section.
  - **Screens:** a loop node and its reviewers MAY declare the input source `screens`. The `software` graph declares
    it for the spec-compliance and quality reviewers only. Its section MUST list each attached picture (§9.5), in
    order: screen, state, address, mode, width, and "built" or "prototype". With no screen in the task, or no user
    interface in the leaf, it MUST say that there is none. A review of a task with screens MUST NOT start without all
    the pictures of the attempt's commit.

**The graph `software-scenarios`** (since 2026-12-11, backlog B-336; change
[binding-contract-and-scenarios](../changes/2026-12-12-binding-contract-and-scenarios/proposal.md)) is a copy of
`software` with a binding contract and scenarios. Its stages, beyond `software`'s:

- **contract** (agent, after the `spec` approval point): writes the API's whole contract, one OpenAPI 3.1 document,
  as the contract `ygg.contract/v1`. The contract's own validation, which the step runs with `check` and `submit`
  as it drafts, MUST refuse a document that does not parse, that has a path outside `/api/`, that lacks the API
  template's `GET /api/healthz`, that has an operation without an `operationId` or two with the same one, or that
  has an error answer without a reason code. So that the realms' own checks can read every contract it passes
  (since 2026-12-12), it MUST also refuse: an `operationId` that is not a letter then letters and digits, or two
  that differ only in the case of their first letter; an operation without `responses`; a status range not written
  in upper case (`4XX`); a path item given as a `$ref`; a YAML merge key (`<<`) anywhere; a `$ref` that is not
  local; and a document over 1 MiB. Odin publishes it to the project's `docs/contract/openapi.yaml`.
- **scenarios** (agent, after `ui-design`): writes the product's scenarios as the contract `ygg.scenarios/v1`:
  Gherkin feature files in which each scenario has one id tag (`@S01`) and one level tag, `@api` (HTTP only) or
  `@browser` (through the web app). The contract's own validation, run the same way, MUST refuse a scenario that
  does not parse, that lacks either tag, or that has a step line the runner's list of generic steps does not match.
  A scenario's setup is written with the generic API steps, in Gherkin; the factory holds no step code for one
  product. Odin publishes the scenarios to the project's `docs/scenarios/`, and no leaf holds them. The `scenarios`
  approval point follows (§7.1).
- **plan-bound** (agent, in place of `plan`): each task of the API leaf lists the `operations` it builds by
  `operationId`; each task lists the `scenarios` it unblocks; no task carries contract text. `operations` and
  `scenarios` are optional fields of `ygg.plan/v1`; a plan without them stays valid.

**The binding contract.** Readiness MUST refuse an operation that no task builds or that two tasks build, an
`operations` entry the contract lacks or on a task outside the API leaf, a scenario that no task names, a task that
names an unknown scenario, a `@browser` scenario that no web task names, and a scenario whose last naming task, in
build order, comes before a task that builds an operation the scenario calls. `init` MUST write the contract as the
API leaf's `leaf.contract` file and as the web leaf's `leaf.contract_copy.path`, and commit both. Odin MUST give each
leaf check the contract's hash as `YGG_CONTRACT_SHA256`, and the operations of the done tasks and of the task being
built. A leaf whose contract file or copy does not have that hash MUST fail the check with a failure of the kind
`policy`. An implementer that finds the contract wrong MUST answer `blocked`; it MUST NOT change the contract.

**The scenarios that are due.** For a task, they are the scenarios whose naming tasks are all done, and those for
which the task is the last naming task not done. A scenario whose naming task was given up MUST NOT run, and the
run's record MUST list it.

**The graph `change`** (since 2026-12-12; spec [the change graph](2026-12-12-change-graph.md)) runs on a project that
exists, in the realm `nidavellir-go`. The change request is the run's brief. Three scratch planners read a copy of the
project's committed files, the built-in source `project` (only a scratch agent MAY declare it): `proposal` writes
`ygg.proposal/v1`, `change-spec` writes the delta `ygg.delta/v1`, and `change-plan` writes `ygg.plan/v1`. Odin refuses a
delta that names a leaf the project's umbrella does not list. Its stages, in order: the proposal and the `design`
approval point, the delta, `conformance` (bound to the proposal) and the `spec` approval point, the plan with the reuse
review and the `plan` approval point, then per task the loop `implement` (which unbinds `ui-design`), the `feature`
gate, the `merge` gate, the `land` merge into the leaf, the `pointer` gate and the pointer move, then the grade and the
retrospective. It has no `ui-design`, no `generated:` and no
`pointer-contract` gate. Each publish node says `layout: change`, so the documents land in the project's
`docs/2-engineering/changes/<date>-<slug>/` as `proposal.md` and `proposal.json`, `delta.md` and `delta.json`, and
`tasks.md` and `plan.json`.
`ygg run --project <dir> --graph voluspa/change --brief <file>` runs it.

### 4.3 Checkpoints and resume

- After each node, Odin MUST commit the workspace. Odin MUST record the node as done in `run.json`
  and the ledger. A checkpoint is a commit plus a state line.
- `ygg resume <run-id>` resets the leaf to the last checkpoint commit. Then it restarts the
  interrupted node from scratch. Every node MUST be safe to re-run.
- Odin does not attempt mid-session resume. Agent sessions are not reliably resumable across
  vendors.
- Odin MUST refuse to run on anything outside the instance tree, because a reset discards uncommitted
  work.
- A run MUST keep the realms, the skills and the graph with which it began, and MUST go on with them. It MUST say so when
  one of them changed, but for a realm's own files that no run reads.
- When a run that waits goes on, Odin MUST compare what the run keeps, and the project's pins, with what a new run would
  take now. What may differ is a closed list: versions; prompts and skills; the limits of turns, tokens and time; fewer hosts;
  a stage or an approval point that a new run would no longer have; one more repository; a pin that the run has too; a
  realm's own files that no run reads; and, from the switch on, the agent, the model and the reasoning effort that the
  graph gives a role for which `replace` has an entry (§5). Any other difference MUST stop the run, before it
  writes anything, and also when the run itself landed the change of a realm that it uses. The refusal MUST say how the
  older version is put back. A run that is done, or that is only read, compares nothing, but for a retry of a task that it
  gave up.
- A run started before the typed boundaries (§2.2) stays readable: `ygg status`, `report`, `metrics` and `doctor`
  MUST read its state, and `ygg doctor` warns that it cannot be resumed. `ygg resume` MUST refuse it with a message
  that names the change, before it changes anything. A command MUST NOT rewrite such a run's state in the new shape.

### 4.4 Fresh context per session

Every agent session MUST start clean. The session reads `AGENTS.md`, `progress.md`, the routing summary (§8)
and what its prompt holds: the role's prompt and its skills, as they are, then the node's declared inputs (§4.2), one
section for each in the declared order, rendered by Odin from its typed value. Nothing depends on one vendor's
session memory. This is what makes it possible to swap models mid-run.

- A declared input with no value MUST fail the node before its session starts.
- An input over the prompt's bound MUST go into the workspace as a file the prompt names. It MUST NOT be cut or
  left out.
- `date` comes from Odin, so a session does not read the clock for it.
- A prompt MAY name in backticks only the inputs its session declares. Odin MUST refuse, at run start, at `init` for
  the realms it pins and in `ygg doctor`, a prompt that backticks a built-in source or the id of a node of the same
  graph with an output that its session does not declare; `ygg doctor` reports such a prompt as an error. Other
  backticked words and prose are not checked. An example node id, or a node's own id, is prose: write it without
  backticks.
- A session whose prompt or skill differs from the sha256 the run recorded first for it, at run start or at its
  first read (§4.1), MUST fail before it starts, with a message that names the file and says to start a new run: one
  run uses one set of instructions.

### 4.5 The merge gate

<!-- diagram: assets/diagrams/merge-gate.mmd -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/merge-gate.dark.svg">
  <img alt="Merge gate: lock, merge the latest base into the branch, re-run checks, confirm the head is still the reviewed commit, merge pinned to it, unlock; any failure returns to the loop" src="../../assets/diagrams/rendered/merge-gate.svg">
</picture>

A branch can pass every check and then stop building after `main` moves underneath it. So every
`merge` and every pointer move MUST go through a merge gate. The gate is borrowed from super-board's
merge-gate script and Gas Town's Refinery:

1. **Lock** the target with a per-repo lock in `L1/.factory/locks/`. The lock matters for human edits
   now and for parallel agents later.
2. **Bring the branch up to date:** merge the current base into the branch.
3. **Re-run the checks** on the result. For a leaf merge, run ladder rungs 1–5. For a pointer move,
   run rungs 1–5 and the umbrella's acceptance tests. Since 2026-12-11, a node may say that a check that passed on a
   commit is not run again on that same commit. A `merge` or `pointer` node's `recheck` is `always` (the default, the
   rule above) or `changed` (the rules below). The graph `software-checks-once` says `changed` on its `land` and
   `move`; every other graph keeps `always` (change [checks-run-once](../changes/2026-12-11-checks-run-once/proposal.md)):

   - A leaf merge whose node says `recheck: changed` MUST NOT run its rungs again when all of these hold: the merge
     made no new commit; every rung of its list has a passed record of this run on that commit; and each record was
     made with the same leaf `main`, realm pin, design input and consumed contract as now, less than 24 hours ago.
     Otherwise it MUST run every rung, not only the ones without a record.
   - A pointer move whose node says `recheck: changed` MUST NOT run rungs 1–5 when it moves to the commit that this
     run's leaf merge checked and landed. Otherwise it MUST run them. It MUST always run the umbrella's acceptance
     tests.
   - A record is Odin's, in the run's state, and is written only for a rung that passed. A rung that failed, a
     record of another run, and a run saved before this rule have none.

   When the gate does not run a rung again, it MUST still pin the merge to the checked commit (step 4), and the
   ledger's `node_finished` line MUST name the commit, the loop node and the attempt the checks passed in. No
   `check_result` line is written for a rung that did not run.
4. **Merge pinned to the reviewed commit:** proceed only if the branch head is still the commit that
   was checked. Locally, compare SHAs before the fast-forward. On GitHub, use `--match-head-commit`.
   Otherwise, abort and return to the loop.
5. **Unlock** the target. Record the gate result in the ledger.

A bisecting merge queue (for batches of branches) comes with parallel agents.

### 4.6 Typed findings

Checks and reviewers report **findings**, a Gungnir type, not free text:

| Field | Meaning |
| --- | --- |
| `id` | stable across fix attempts: the same problem keeps the same id |
| `source` | which rung or reviewer raised it |
| `severity` | blocker, major, minor |
| `location` | file and line(s) |
| `claim` | what is wrong |
| `status` | open, fixed, disputed, overruled |
| `proof` | for `fixed`: the file:line evidence and the check run that confirms it. For `overruled`: the implementer's evidence and the check run that settled the dispute |

- Jormungandr feeds the open findings to the next implementer attempt. A finding MUST NOT close until
  its source confirms the fix with proof, or a dispute of it holds (`overruled`, below). The implementer's
  claim of "fixed" is not enough.
- **A reviewer's report** MUST come through the output channel (§5), as one `ygg.review/v1` document: its
  findings, with `blocked` and `notes`. No report is read out of prose.
- **Every agent output** carries `blocked` (with a reason) and `notes`, always allowed and always recorded. A
  `blocked` answer is seen by a person: it is never a pass.
- **Disputes.** An implementer MAY dispute an open finding in its answer of an attempt (`ygg.implement/v1`,
  through §5), beside its summary. Each dispute MUST name the finding id, a check of the loop, a test id and the
  evidence. An answer with no disputes disputes nothing. A dispute that cannot be used MUST be recorded and
  ignored. Odin MUST decide a dispute after the loop's checks ran: it holds only when the named check ran in
  this attempt and its typed result (§9.5) lists the test id among the tests that passed, and not among those
  that failed. A dispute that holds MUST close the finding as
  `overruled`, with a `finding_overruled` ledger event. A reviewer's repeat of the claim MUST NOT reopen it
  unless the report gives another location, or the check that overruled it failed in a later attempt. A
  dispute that does not hold leaves the finding open, and the next attempt MUST be told why. A check's own
  finding MUST NOT be disputed.
- **A reviewer's later look** (since 2026-12-08). A reviewer's look at a task after its first is a later look.
  Odin MUST keep, for each reviewer of a loop, the commit it last looked at.
  - On a later look the reviewer's `change` input MUST also hold, under its own heading, the change between the
    commit it last looked at and the attempt's commit.
  - A finding that a reviewer raises for the first time on a later look keeps its severity only when its severity
    is `blocker`, or when its location is in a line that changed between the commit the reviewer last looked at and
    the attempt's commit, or within three lines of one.
  - Any other such finding MUST be kept with the severity `minor`. Its `finding_raised` ledger event MUST carry the
    severity the reviewer gave, in its note.
  - A finding raised on a first look, and a finding that was open before, are not changed by this rule.
- **A person overrules a finding** (since 2026-12-08). `ygg reject <run> <gate> --reason TEXT --overrule ID[,ID]`
  MUST close each named finding of the loop as `overruled`, with the reason as its proof, before the loop goes on.
  It applies to a rejection at a gate inside a task and at a loop that gave up. `--overrule` MUST NOT be taken
  without `--reason`.
  - Odin MUST refuse the command, and change nothing, when an id is not an open finding of that loop, or is a
    finding of a check.
  - Each such finding MUST get a `finding_overruled` ledger event whose note says that a person overruled it. The
    finding MUST NOT reach the implementer's `open_findings`.
  - A reviewer's repeat of the claim MUST NOT reopen it unless the report gives another location, as for a dispute
    that held. The rule on a check that failed since does not apply: no check overruled it.
  - The run's report and `ygg status` MUST list the findings a person overruled, apart from those a check
    overruled.
- **Missing or malformed data MUST NOT be defaulted.** If a reviewer output does not validate against its
  contract, or a finding has no location, it MUST be retried once as an agent failure. If it is still
  malformed, the loop MUST stop and escalate. Malformed output MUST NOT count as a pass.
- The ledger records findings per task, how many reopen, and how many attempts each finding took to
  close.

## 5. Agent adapters (Gleipnir)

v0 ships four adapters:

| Adapter | Invokes | Notes |
| --- | --- | --- |
| `claude-code` | `claude -p` with streaming JSON output | read-only roles get read/search tools only |
| `opencode` | `opencode run` | OpenRouter models; from the switch on, the models of every endpoint but `claude`; proves the swap |
| `pi` | `pi --mode json` | the models that `opencode` has |
| `scripted` | replays canned actions | tests only (§13) |

Adapters MUST use each tool's **native headless protocol** (`claude -p` stream-json, `opencode run` /
`opencode serve`). Adapters MUST NOT screen-scrape a terminal UI. The coder/agentapi project took the
screen-scraping route and was deprecated. The next planned adapters are `codex` (through
`codex app-server`) and a generic **ACP** (Agent Client Protocol) adapter. With the ACP adapter, any
ACP-speaking agent plugs in without custom code.

**Compactions.** An adapter that can tell a compaction from a closing answer MUST count each one in
`usage.compactions`. A compaction step is not a turn of the work and MUST NOT be counted in `usage.turns`; an adapter
that cannot tell MUST report zero and keep counting as before. `opencode` tells by the marker that follows the
summary step: one synthetic `text` event with `metadata.compaction_continue` (opencode 1.18.32). A closing answer has
none. The scripted adapter reads `compactions` in a step's `usage`. A turn cap counts every step, a compaction's
included, so a compaction changes no run's stop.

**The output channel.** An agent session MUST return its output through the `submit` tool of `ygg-submit`, a stdio
MCP server named `ygg` in the work image (§6.1). The server validates the output against the node's contract and
writes nothing; it never talks to Odin, the host or the network.

- Its `check` tool validates a draft under `out/` the same way, so a session can build a large output as a file
  and name the file in `submit`.
- Odin MUST read the last call that validates from the session's stream, and MUST validate it again: the tool
  helps the model repair its output in the session, and Odin never trusts it.
- An adapter without the tool MUST return its output as the whole final answer: exactly one JSON document, bare
  or in one fence, and nothing else.
- An output that does not validate MUST be asked for once more, in a new session given the errors. Then the node
  fails as an agent failure.
- **Turn cap.** A session that reaches its turn cap (§7.4) without a valid `submit` call MUST end as failed with the
  failure kind `turn-limit`, from every adapter, and its last text MUST be kept as its notes. Odin MUST treat it as
  an output that does not validate, with the cause named in the ledger, and the session that asks once more MUST be
  told the earlier session ran out of turns and be given its notes as data. `ygg metrics` counts these refusals in
  the run record's `harness.turn_limited`, a subset of `refused` (§10.2).
- A session of a node that sets `max_turns` MUST be told its turn budget: the turn cap the session is given (the
  node's `max_turns`, bounded by what the run's caps still allow), N, in the line "You have N turns; each model step
  is one. Hand back your answer before turn M: a session that runs out of turns hands back nothing.", where M is
  N-2 and never below 1 (`jormungandr.TurnBudget`). A node without `max_turns` gets no line.
- Every adapter MUST pass one contract suite, so swapping one adapter for another cannot change what Odin
  receives.

**Images.**

- A task for an adapter MAY hold `images`: PNG files in the session's working folder. An adapter MUST put them in the
  session's first message, in order. An adapter that cannot MUST fail the session before it starts. It MUST NOT drop
  an image.
- An adapter MUST say whether its model reads images. `claude-code` says yes. From the switch on (R37), `opencode` and
  `pi` say yes only when the entry of the model at its endpoint has `images: true`. The default is false.
- For such a model, `opencode` and `pi` MUST declare the image input in the session's configuration.
- The adapter contract suite MUST cover a task with images.
- Odin MUST refuse, before the `ui-design` session, a run in which a role that declares `screens` (§4.2) does not
  read images. The message MUST name the role and the model. `ygg doctor` MUST warn of it.

Roles map to agents in `factory.yaml`. The example holds from the switch on (R35):

```yaml
mode: key-points
roles:
  planner:          { agent: claude-code, model: opus }
  implementer:      { agent: claude-code, model: sonnet }
  reviewer-spec:    { agent: opencode,    model: qwen3.8-27b, reasoning: medium }   # a model of another vendor
  reviewer-quality: { agent: opencode,    model: qwen3.8-27b }
endpoints:                                     # where the models are; no role says it
  claude: {}
  openrouter:
    models:
      qwen3.8-27b:
        as: qwen/qwen3.8-27b                   # the endpoint's own name for the model
        context: 262144
        output: 32768
        efforts: [low, medium, off]
        price: { input: 0.06, output: 1.96 }   # example values: dollars per million tokens
serve: { default: [claude, openrouter] }       # the first one that serves a step's model gets the step
budget:                                        # example values; a paid endpoint needs usd
  per_run: { tokens: 20000000, turns: 2000, usd: 20 }
  per_day: { tokens: 40000000, turns: 4000, usd: 40 }
privacy: standard   # strict → only providers with no training and no retention
```

- **Who does a role** (from the switch on, R5, R6 and R35):
  - A graph MAY name the agent, the model and the reasoning effort of a role. A realm's pack MUST NOT hold `roles`.
  - Where the graph is silent, `roles` in `factory.yaml` answers. An entry under `replace` in `factory.yaml` takes the
    place of a graph's choice.
  - Odin MUST refuse, before the run starts, a role that nobody gives an agent and a model.
- **Where a model is** (from the switch on, R2, R3, R7 and R9):
  - A model's name MUST NOT say where the model is. `endpoints` names the servers, with the facts and the price of each
    model there. A role MUST NOT have a `price` or `images`.
  - `ygg run --serve`, else `serve` in `factory.yaml`, says which endpoint serves a step. Odin MUST refuse, before the
    run starts, a step whose agent asks a model and that has no endpoint.
  - A run that goes on MUST keep the endpoints that it recorded. Only `ygg run resume --serve` gives other ones, to the
    steps that are left. A run of an older `ygg` recorded none: it MUST take them from the config, and MUST say so.
- **Usage:** tokens and turns are the primary benchmark numbers. On a subscription, the reported cost
  is what the run would cost on the API. From the switch on (R29 and R38):
  - `opencode` and `pi` MUST report tokens and no cost. The cost of their sessions comes from the reports of the gateway
    (§6.3).
  - At `openrouter`, the cost is the one that the provider reported. For an answer with tokens and no cost, it is the
    tokens at the price of the model's entry.
  - At an endpoint of the operator's own, the cost is always the tokens at that price. An unpaid model with no price has
    no cost.
  - A cost that is worked out from a price MUST have `costEstimated: true`.
  - When a gateway ended or gave no report while a session ran, the cost MUST be the larger of what the gateway reported
    and the tokens that the program printed, at the price. One request more MUST be added as an estimate, since it can
    have been open then. The ledger and the terminal MUST say so, with the endpoint and the dollars.
- **Privacy:** `privacy: strict` MUST restrict a session at OpenRouter to providers with no training and no retention.
  The adapter does this through OpenRouter's provider data-policy settings: `data_collection: deny`, `zdr: true` and
  `allow_fallbacks: false`. Policy MUST only tighten going down: factory defaults → L0 → L1 → leaf. From the switch on
  (R17 and R40):
  - In a strict run, the gateway MUST refuse a request to OpenRouter that lacks one of these settings.
  - Odin MUST refuse a strict run that uses an endpoint of the operator's own without `private: true`. The `url` of that
    endpoint MUST be `https`, or on this machine.
- **Reasoning:** a role MAY set `reasoning:` to `low`, `medium`, `high` or `off`. A `factory.yaml` with another value
  MUST be refused when it loads. The `claude-code` and `scripted` adapters ignore the setting. From the switch on (R4,
  R11 and R39):
  - The `efforts` of a model at its endpoint say which of these values a role may have there. Odin MUST refuse any other
    value before the run starts, `off` too.
  - A role that sets none gets the highest of `low`, `medium` and `high` in that list. It gets `off` when the list holds
    nothing else.
  - `opencode` and `pi` MUST send the value as the effort of every request. For `off` they MUST send the effort `none`.
  - For a model that lists no efforts they MUST send no effort, and the server decides. The run MUST say so when a role
    asks for one.
  - OpenCode adds an effort of its own for some models. Odin MUST refuse such a model for `opencode` when its entry lists
    no efforts.
- **The design reviewer:** `design-reviewer` is the role of the review of the UI design (**ui-review**, §4.2). An
  operator who runs a graph with a review MUST give it a model that reads images; `ygg doctor` MUST say so when the
  role is missing.

### 5.1 Skills and writing styles

- Gleipnir's context assembly MUST load skills **explicitly** per task. These skills are the realm's
  reviewer and planning strategies (e.g. Ponytail) and the writing style of any document the task
  writes. The writing style is resolved by the rules in
  [writing styles](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/writing-styles.md).
- Every skill MUST be **vendored** in **Havamal**, the skill library. Havamal holds pinned copies with
  a `skills.lock` (upstream, path, commit, licence, per-file hashes). Gleipnir MUST load skills from
  Havamal at a pinned version. Our own skills live there too. Each of our own skills MUST ship with an
  eval. The eval MUST show that the skill measurably improves agent behaviour (same tasks with and
  without the skill).
  Havamal releases are tagged, because other operators may vendor our skills in turn. A check MUST
  fail on drift. Updates MUST be reviewed pull requests. The skill set's hash, and each skill's sha256 from the
  bytes the run loads (at run start, or at its first load for a skill the run did not hash then), MUST go into
  `run.json` (§4.1). Agents in sandboxes MUST NOT see host-installed skills.
- Havamal MUST include only skills that have redistributable licences and are vendored from public
  upstreams. Organisation-internal skills MUST NOT be included. Operators MAY add private skills
  through their L0 instance configuration. `run.json` records these private skills.

## 6. Sandbox (Gleipnir devcontainer driver)

<!-- diagram: assets/diagrams/sandbox-boundary.d2 -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/sandbox-boundary.dark.svg">
  <img alt="Sandbox boundary: Odin on the host runs the agent through podman exec with a hardened config that is never mounted; the container holds the pinned agent, one leaf and a placeholder, and no model credential; it reaches a model only through a gateway container, which holds the credential of its endpoint; other egress is allowed only to package registries; host secrets and the Podman socket are never mounted" src="../../assets/diagrams/rendered/sandbox-boundary.svg">
</picture>

The diagram shows the boundary from the switch on.

### 6.1 How it works

- The driver uses the devcontainer CLI with Podman (`devcontainer up --docker-path podman`, then
  `devcontainer exec`). The host needs only Podman, the devcontainer CLI and the `ygg` binary.
- Each run gets one rootless container per leaf, plus the runtime realm's services for the needs of the leaf's realm
  and of the realms of the leaves it consumes (§9.3, §9.4), via compose. The rule that two realms offering a service
  of the same name must offer it alike stays, for a pack that still names services.
- Odin MUST start, beside a leaf's work container, the runtime realm's service for each need of the leaf's realm and
  of the realms of the leaves it consumed; and, in the sandbox of a snapshot for an acceptance check, for each need of
  the realms of the project's leaves (the release's sandbox at export starts none: §11). A service keeps the name it
  has in the runtime realm's pack. A need that the project's runtime realm does not provide, or a need in a project
  that pins no runtime realm, MUST stop the run before any leaf is created or any leaf sandbox starts, with a message
  that names the need and the realm that has it. The node that reads the leaves file before `init` (`ready` in the
  `software` graph) MUST check it too. The scratch sandboxes of the design, spec and plan stages have run by then.
- **Two layers per image:** the realm's stack layer and the factory layer. The factory layer holds
  agent CLIs pinned to exact versions with auto-update off, `/etc/claude-code/managed-settings.json`,
  an egress firewall adapted from Anthropic's reference `init-firewall.sh`, and a non-root user. It also holds
  Odin's two tools, `ygg-submit` (§5) and `ygg-check-result` (§9.5). Each MUST name its interpreter by an absolute
  path, so it runs whatever `PATH` a check or a CLI sets, and no realm needs the tools' folder on its `PATH`.
- Each leaf also gets a clean `.devcontainer/` with only the stack, so a human can open it in an
  editor.

### 6.2 Hardening

- **Factory-owned config:** the hardened devcontainer config MUST live outside the leaf. It is passed
  with `--config`. It MUST NOT be mounted. Before every `up`, Odin MUST refuse a config that contains
  `initializeCommand` (it runs on the host), extra mounts, `--privileged`, or a container-engine
  socket.
- **Mounts:** the sandbox MUST mount only the leaf working tree, plus its git directory read-only
  (§3.3). It MUST NOT mount the home directory, `~/.ssh`, `~/.aws` or the Podman socket.
- **Egress:** the default MUST be deny. The firewall's DNS MUST NOT depend on an internal network's resolver forwarding
  outside names. A sandbox reaches Claude Code's provider through the run's gateway alone (§6.3), and a realm MUST NOT
  name `api.anthropic.com`. From the switch on (R26 and R33):
  - An allowlist opens only the package registries that the realm needs.
  - A sandbox reaches every model through the run's gateways alone.
  - A realm MUST NOT open the host of an endpoint, at any port, and a service MUST NOT have the name of one. This holds
    for `api.anthropic.com`, `openrouter.ai` and every endpoint in `factory.yaml`.
- **Repo-level agent config:** managed settings MUST block repo hooks. They MUST allow exactly one MCP server,
  `ygg-submit` (§5), by its command. Sessions keep `--strict-mcp-config`, and Odin passes its own config only, so a
  leaf can add no server. A security test MUST prove it for each adapter. (Open item: whether `claude -p --bare`
  works with subscription auth, §16.)
- **Shutdown:** a cancel MUST kill the exec's process group and stop the containers. `ygg doctor`
  finds leftovers.

### 6.3 Credentials

- A model credential MUST be dedicated and revocable: a token from `claude setup-token`, and a separate OpenRouter
  key with a hard credit limit. The sandbox MUST NOT get the operator's main login files.
- A sandbox MUST NOT get Claude Code's token. A container outside it, the gateway, holds the token. A session gets the
  gateway's address and a placeholder that works for that session alone (change `credential-gateway-claude-code`;
  Odin, `docs/architecture.md`, "Gateway").
- From the switch on (R1, R23 and R34), a sandbox MUST NOT get the credential of any model endpoint.
  - A run has one gateway for each endpoint that its steps use. Each one holds the credential of its endpoint alone, if
    there is one.
  - The placeholder of a session works at the gateway of its own endpoint, and at no other.
- A sandbox MUST NOT contain git or GitHub credentials. Odin MUST do all git operations from the
  host.

## 7. Approval points and autonomy modes

### 7.1 The approval points

The rule behind the table: **humans approve direction; deviations from approved direction stop;
building within it is automatic.**

| Approval point | When | step-by-step | key-points (default) | unattended |
| --- | --- | --- | --- | --- |
| `design` | design doc ready | stop | stop | stop (default; explicit override only) |
| `spec` | spec passed the design-conformance review | stop | auto; stop on deviation (option `spec: stop`) | auto; stop on deviation |
| `ui` | UI design ready, before planning (UI realms) | stop | stop | stop (default; explicit override only) |
| `scenarios` | scenarios and the binding contract ready, before planning (graphs with scenarios) | stop | stop | auto |
| `plan` | tasks passed DoR, init done | stop | auto | auto |
| `feature` | a task passed its loop | stop | auto | auto |
| `merge` | feature branch → leaf `main`, after the merge gate | stop | auto | auto |
| `pointer` | umbrella pointer move, no contract change | stop | auto | auto |
| `pointer-contract` | pointer move that changes a contract | stop | auto if the change was in the approved spec; stop if not | as key-points, but the task is blocked and the rest continue |
| **hard** (below) | — | stop | stop | **stop** |

A plan with more than one part (§4.1) MUST stop at `plan` in every mode, whatever the config says.

The hard approval points are `part-done` (below), `deploy-prod`, `store-submit`, `real-secrets-or-user-data`,
`budget-cap`, `external-input` (work not from a human-approved source), `policy-violation` (sandbox
rule broken or config tampered with), `shrink-guard` (§8.3), and `guardrail-change`.
`guardrail-change` covers any change to approval points, modes, sandbox hardening, policies, ledger
integrity or the escape-attempt suite. It is active (change
[guardrail-stop](../changes/2026-12-19-guardrail-stop/proposal.md), 2026-12-19): Odin MUST stop at it, in every mode,
when a task's work would land a change to a path that the repo's `guardrails.yaml` guards.

**`part-done`.** Before a part whose need is not met, the run MUST stop in every mode, and no config overrides that. While it
waits, it MUST hold no session, no sandbox and no lock. The gate file MUST say what a person merges and MUST have the
whole command that goes on. `ygg run approve <run> part-done` MUST look in the operator's repository, as last fetched, for the
merge of the work as it was delivered. When it finds none, or finds it altered, the run MUST stay at the gate, until a
person names the merge with `--merged`. What the plan wants live MUST be confirmed by a person with `--live`. Nothing
can be rejected at this gate.

**What the stop compares.** Before a task's work lands in a leaf (`merge.Land`), and before a pointer moves in its
parent (`pointer.Move`), Odin MUST compare every path that the landing changes with the repo's list. Added, changed
and deleted paths count, and so do both sides of a rename. Odin MUST read the list as it stood when the task's work
was about to land (the base's commit for a leaf, the parent's `HEAD` for a move), never the task's own, and
`guardrails.yaml` itself MUST always be guarded, whether or not it lists itself. Removing or emptying it MUST stop. A
repo with no list at that commit guards nothing, and a list that cannot be read is an error, never a pass. A move of a
submodule's pointer matches a guarded path that names the submodule.

**What the person sees.** The gate file MUST name each changed guarded path with the `why` of every entry that
matched it, say that nothing has landed or moved yet, and say that an approval is for this one land or move only.

**Odin's pins.** A commit that Odin made to pin a graph or a library MUST NOT stop, and only such a commit. It is one
that Odin made, that changes `umbrella.yaml` alone, and in it only the graph, the graph version or a library pin;
Odin MUST decide that from the parsed file before and after. A commit that changes any other key, any other file, or
a pin and anything else, MUST stop. Odin pins before any leaf branch starts, so a pin falls in no task's range, and
the rule is a guarantee for a pin that ever does.

**The scenarios gate** (since 2026-12-11, change
[binding-contract-and-scenarios](../changes/2026-12-12-binding-contract-and-scenarios/proposal.md)). The `scenarios`
approval point's page MUST show the binding contract beside the scenarios: the contract binds every task, so it
passes an approval point, and this is the first after it is written. The point adds a stop and changes no other: it
tightens and loosens nothing. Adding it is still a change to approval points, so it is a `guardrail-change`: the
founder's approval of the change is that approval (2026-12-12), and the pull request that adds it MUST say that it
touches a guarded path and adds a stop.

**A disputed contract.** When an implementer of a graph with a binding contract answers `blocked` with
`contract: true` (the escalation `contract-disputed`, §7.3), the escalation MUST stop for a person in step-by-step and key-points. The person's ruling MUST run the
`contract` and `scenarios` stages again with the ruling as `rejection`, and the `scenarios` approval point MUST show
what changed. Odin then writes the new contract into both leaves and starts the task again. In unattended mode the
task is given up with the reason `contract-disputed`, unless the override `gates: { escalation: stop }` (§7.2) stops
the run, as for any escalation.

**The UI gate.** The product owner approves the product's screens and flows from their prototypes, in both modes,
at phone, tablet and desktop widths, before planning starts. The approved UI design MUST NOT change after the gate in
the same run. v0 has no route from a task back to `ui-design`.
The gate's `reruns` MUST name `ui-outline`, so a rejection runs the three stages of the UI design again with the
reason as `rejection`. It does not redo only the screens it names.
The review of each screen (§4.2) does not replace the gate, which stops in every mode, as before. Approving,
rejecting and the decisions file do not change.

- A `ygg` command MUST serve the gate's review page on `127.0.0.1` only. The page follows the choice-page rules of
  the brand tools spec ([§5.7](2026-10-26-brand-tools.md#57-the-choice-pages)): the choices and reasons are saved
  where the run reads them, every option visibly changes the page, and the page reopens on the saved choice.
- The page MUST save them as a decisions file (§7.2) in the run's gate folder, which `ygg approve` or `ygg reject`
  reads. An owner on another device downloads the file and gives it to the operator.
- The saved choices MUST reach `ui.md` before `plan`.
- The gate file, `ygg review` and its export MUST show, for each screen, the brief and the review's result: `pass`,
  or `hold` with the open findings, or "not reviewed". They MUST show the open findings of the measured check
  too. A screen with open findings MUST be marked before its prototype. Each state MUST be shown with its kind.
  They MUST name the shells of the design, each with the screens it is written around, and MUST show the open
  findings of a shell once, there, and not on each screen.

### 7.2 Mechanics

- **Stop:** Odin writes `gates/<name>.md` (what happened, diff, check results, cost so far). Then it
  logs `gate_pending`, records what the stop showed, and saves state. The process exits, or stays and keeps the run's
  credentials in memory for a limited time (the change
  [a-run-that-waits](../changes/2026-12-28-a-run-that-waits/proposal.md)). Approvals can wait for days: when no process
  waits, the next command asks for the credentials again.
- **Decide:** `ygg approve <run> <gate> --seen <code> [--decisions FILE | --note TEXT]` continues the run. `ygg reject
  <run> <gate> --seen <code> (--decisions FILE | --reason TEXT)` sends the reason back into the previous node as its
  `rejection` input. An answer counts only for the stop whose code it carries, and only while what that stop showed is
  unchanged.
  A rejection at a gate inside a task, and a rejection or an approval's note at a loop that gave up, MUST reach the
  loop's reviewers as their `rejection` input, as well as the implementer, under the heading "The operator's
  ruling".
  The `rejection` input of a loop's implementer and reviewers MUST name the attempt before which the person gave
  the reason. In the first attempt after it, the input MUST read as a rejection of the last attempt. In a later
  attempt it MUST be headed as an earlier ruling, and MUST say that the open findings are what the attempt has to
  repair. The reason MUST stay in the input until the loop passes. A rejection MAY overrule findings by their ids
  (`--overrule`, §4.6).
- **Decisions files** (`ygg.decisions/v1`): what a person gives at a gate is data.
  - A file holds `decisions`, each with an id the operator chooses (`storage-cap`) and its text, and optional
    `answers`, each with the id of one of this run's open questions (§4.2) and the answer. A rejection's file also
    holds a `reason`; an approval's MUST NOT.
  - The ids are stable across runs, so a proof run gives the same file, word for word, in every run, although each
    run's design asks other questions under other ids.
  - `--note TEXT` is shorthand for a file with one decision, under the next free id (`note-<gate>`, then
    `note-<gate>-2`, …); `--reason TEXT` is shorthand for a file with only the reason. A shorthand MUST be one line:
    Odin MUST refuse one with a control character.
  - Odin MUST validate the file before it opens the run, and keep it with the gate's events.
- **Owner decisions:** what a person gives at a gate node MUST be kept in the run's state with the gate it was
  given at; what a person gives at another stop (a loop that gave up, a hard stop) MUST NOT be, and goes only to
  that stage and the ledger. A session that declares the `decisions` input MUST get every decision and answer kept
  so far, under the heading "The product owner's decisions", in the order given, each with its gate. Each answer
  keeps the text of the question it answered, as it was asked. A decision id already kept MUST NOT be given again
  with another text, and two answers to one question MUST be refused. A rejection at a gate that sends the run back
  to a node before it MUST drop the decisions of the gates between that node and the rejecting gate, because the run
  meets those gates again. A resumed run MUST keep the decisions.
- **A guardrail waiver.** `ygg approve` at `guardrail-change` waives the stop for the next land or move of that node,
  and for nothing after it. A waiver is its own record (`guard_waived` in `run.json`): an approval at `shrink-guard`
  MUST NOT excuse a guardrail stop, and one at `guardrail-change` MUST NOT excuse a shrink. A run saved before the
  record resumes as before.
- **Auto-pass:** Odin MUST still write the gate file and log `gate_auto_passed`. This lets people
  audit unattended decisions.
- **Config:** set `mode:` in `factory.yaml`, and override it per run with `--mode`. Per-gate
  overrides are also possible, such as `gates: { plan: stop }`. A config that tries to override a
  hard approval point MUST be rejected at startup. Mode switches MAY happen at any pause. A switch to
  a looser mode MUST be logged. An override `gates: { escalation: stop }` MUST stop a run of every mode at a loop
  that gave up; in unattended mode, without that override, §7.3 applies.
- **Metrics:** rejections, approvals with decisions, escalations and retries (§7.3) count as interventions. Time spent
  waiting at approval points is recorded separately. It is excluded from factory time.

### 7.3 Exhausted loops

A loop escalates with a reason. `attempts-exhausted` and `reviewer-unreadable` are the old ones.
`finding-disputed` is raised when an implementer disputes an open finding that no check of the loop can
settle (it names a check the loop does not run), or when the attempts run out with a blocking finding the
implementer disputed and no check settled. Its record MUST carry the reviewer's claim and location and the
implementer's evidence. The operator's `ygg approve` is the ruling for the implementer.
`implementer-blocked` is raised when the implementer's answer says `blocked` (§4.2), and `reviewer-blocked` when a
reviewer answers `blocked` twice in a row; each carries the reason.
`contract-disputed` (since 2026-12-12) is raised instead of `implementer-blocked` when, in a graph with a binding
contract, the implementer's `blocked` answer says `contract: true`. Its record MUST carry what the implementer says is
wrong. A `blocked` answer without `contract: true` stays `implementer-blocked`. Its ruling is §7.1's.
`check-unavailable` (since 2026-12-08) is raised when a check failed twice in one attempt with only failures of the
kind `service` (§9.5). Its record MUST name the check and the service. A rejection MUST run the checks and the
reviewers again on the same work, and MUST NOT run the implementer. An approval MUST NOT be offered: a check that
did not run has passed nothing. The escalation counts as one, and MUST NOT count as an attempt in the metrics
(§10.2).

- step-by-step and key-points: stop and ask.
- unattended: mark the task `blocked`. Continue with tasks that do not depend on it. List it first in
  the run report. With the override `gates: { escalation: stop }` (§7.2) the run stops and asks, as the other
  modes do. No rule makes an unattended run stop by itself at a given-up task.

**The gate file of a loop that gave up** (since 2026-12-08).

- Each open finding MUST be listed with the attempt in which its source last looked.
- The findings whose source has not looked at the last attempt MUST be under their own heading, which says that
  the last attempt may have repaired them.
- The file MUST name each reviewer that has not looked at the last attempt. Where an approval is offered, it MUST
  say that the work then goes on without that reviewer.

**A given-up task is taken up again** (since 2026-12-08).

- `ygg retry <run> <task> [--reason TEXT]` MUST take up a blocked task of a run that is not running. `<task>` is
  the task's id as `ygg status` prints it. `--reason` follows the rules of a rejection's `--reason` (§7.2).
- Odin MUST refuse it, and change nothing, when: the run is running; the task is not blocked; the task is blocked
  only because a task it depends on is blocked (the message names that task); or the run cannot be resumed.
- On a retry Odin MUST:
  - set the task to `todo`, and each task that is blocked only because of it, down the chain. A task that also
    depends on another blocked task stays blocked;
  - keep the reason as the `rejection` input of the task's loop: its implementer's next attempt and its reviewers
    read it, as after a rejection at an escalation gate. It MUST NOT be kept as an owner decision (§7.2);
  - give the loop its attempts again, with no finding open;
  - leave the ref `refs/ygg/<run>/blocked/<task>` as it is. The new attempt starts from the leaf's `main`;
  - log `task_retried`, with the task, the reason and the tasks that became `todo`;
  - go on with the run: build the `todo` tasks in the plan's order. A task that is done MUST NOT be built again.
- A run that is done with tasks given up (exit code 5) MUST be open to a retry. After the retried tasks the run
  goes on with the nodes after the tasks, so a grade and a retro judge the product as it then is. What an earlier
  grade and retro wrote MUST be kept beside the new, not written over.
- A realm that changed since the run started is refused as on a resume (§4.3): a run's prompts and checks are the
  ones it began with.
- A retry does not go on with the given-up work as it is. A reason that overrules the reviewer's finding reaches
  the same end through one more attempt.

### 7.4 Budget cap

Caps apply per run and per day, in tokens and turns (dollars on the API; from the switch on, dollars at each endpoint
that is `paid`, whatever the model's name, R29). When a run hits a cap, it MUST stop with everything resumable. The
cap is a hard approval point because the operator shares the subscription with their daily work. Without the cap, a
flaky check that keeps re-running the implementer would burn the weekly quota overnight.

From the switch on, at an endpoint of the OpenAI protocol (R29):

- The caps in tokens MUST count the larger of the tokens that the gateway reported and those that the program printed.
  The turns are those of the program.
- The small requests before the first session (R24) and one that confirms a 401 MUST count towards the caps in dollars.
- The message of a cap in dollars MUST say how much of the sum is an estimate for requests that can have been open when a
  gateway ended.
- When a server reports no usage and its endpoint is not `paid`, no cap in tokens holds its sessions.

A node (an agent, a loop's implementer, or one of a loop's reviewers) MAY set `max_tokens`, next to `max_turns`.
A session of the node MUST be stopped when its tokens, input plus output and not cache reads, pass the limit. It
ends as failed with the failure kind `token-limit`, and its usage counts against the run's caps. A loop treats it
as a failed attempt; outside a loop the node fails. It is not an approval point. A tool that reports usage only at
the end of a step stops after the step that crossed the limit.

A session stopped by its turn cap (its node's `max_turns`, or the turns the run's caps still allow when those are
fewer or the node sets none) before it hands back a contract's output ends as failed with the failure kind
`turn-limit` (§5). Its usage counts against the run's caps.

The nodes of the UI design stage (§4.2) MUST each set `max_tokens` and `max_turns`; the screen node's limits are for
one session. A session stopped by `max_tokens` fails that screen only, with the failure kind `token-limit`, and is asked
again alone within `attempts`. The screen node MUST use its own role, `designer`, so that its reasoning is set in
`factory.yaml` apart from the planner's.

An adapter MUST end a session that produces no event for a configurable time (default a few minutes) as failed, with
a failure kind that names inactivity, apart from the node's timeout; the attempt counts as a failed attempt and its
usage counts against the run's caps. From the switch on (R28), a session at an endpoint of the OpenAI protocol that is ended
so while a request had no answer MUST be tried again, and spends no attempt: the server was silent, not the program.

## 8. Routing (package in Odin; future module Ratatoskr)

Routing follows marola's
[MIP-0084](https://github.com/marola-dev/marola/blob/main/docs/MIPs/MIP-0084-zero-setup-routing.md) and
[MIP-0085](https://github.com/marola-dev/marola/blob/main/docs/MIPs/MIP-0085-routing-index-family.md).

### 8.1 Bundles and descent

- Each umbrella has a **routing bundle**: a set of indexes over its direct children. Deterministic
  exec nodes MUST build the bundle, with no model calls. The bundle MUST be stored outside the
  agent's mount.
- Routing is hierarchical. Odin reads the root's bundle, picks a child, reads that child's bundle,
  and so on. Each hop reads a small table.
- Agents need no setup. Odin injects a short routing summary into each session's context.

### 8.2 v0 indexes

| Index | Answers | Used by |
| --- | --- | --- |
| wiring / contracts | who produces, consumes or pins each artifact or contract file (`REPOS.md` block) | Odin, agents |
| impact | what a change to a file or contract affects (reverse references + contract readers); always labelled "lower bound" | Odin: which acceptance tests run, and whether a pointer move is `pointer-contract` |
| doc↔code | which code implements which task or acceptance criterion, and the reverse | spec-compliance reviewer |
| decisions | `**Decided …**` lines from spec and plan, ranked by BM25 (`route why`) | planner, implementer |

Following graphify, every edge in every index MUST be tagged **`extracted`** or **`inferred`**.
`extracted` means read directly from source, config or contracts. `inferred` means guessed, e.g. by
name matching or a model. v0's generators are deterministic, so their edges are `extracted`. The
impact index MUST report any other edge separately. Odin MUST treat a pointer move as
`pointer-contract` on `extracted` evidence or on `oasdiff`, and MUST escalate it on the folder rules of §3.4. Every
pointer move also runs the umbrella's acceptance tests (§4.5), so a break that only an `inferred` edge noticed, and
that the folder rules did not select, is still caught.

Symbol and meaning indexes come later. Each one ships only if it beats the bench. Cross-service
HTTP-call and infrastructure-as-code wiring for impact analysis (as in codebase-memory-mcp) comes with
multi-service products.

### 8.3 Measurement and guards

- **Bench:** each project umbrella has a routing bench (questions with expected answers). An index
  MUST NOT ship unless it raises the right-first score. New questions come from misses recorded in
  the ledger.
- **Usage:** the ledger counts routing lookups vs grep per session.
- **Shrink guard:** a generated file committed at a pointer move (indexes, `REPOS.md`) MUST be refused
  if it has fewer than 50% of the previous version's rows. The refusal stops the move for a person.
- **Model files** (if a meaning index ever ships): MUST be pinned by hash. They MUST be loaded only as
  `safetensors`.

## 9. The web realm

### 9.1 The product

The
[design doc §4](../../1-product/design/2026-10-11-yggdrasil-v0-design.md#4-the-demonstration-product-client-gallery-lite)
describes the benchmark product, client gallery lite. This section covers how the web realm builds
it.

### 9.2 Stack

| Leaf | Stack |
| --- | --- |
| `api` | Go `net/http` (deployable with Vercel's Go preset; listens on `PORT`), sqlc, Postgres. Owns `openapi.yaml` |
| `web` | React, Vite, TypeScript, Tailwind, shadcn/ui, TanStack Router and Query; Uppy for presigned resumable uploads; API client generated from `openapi.yaml` |

A consumer MUST NOT build its producer from source. Odin builds `api` at the SHA pinned in L1. Odin
runs it as a read-only service in `web`'s sandbox.

### 9.3 Infrastructure target

<!-- diagram: assets/diagrams/client-gallery-architecture.d2 -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/client-gallery-architecture.dark.svg">
  <img alt="Client gallery production architecture: users use the React site on Vercel, which calls the Go API; the API stores metadata in Neon and signs short-lived R2 URLs; photo bytes go directly between browser and R2; previews use a separate Neon branch and R2 bucket" src="../../assets/diagrams/rendered/client-gallery-architecture.svg">
</picture>

| Concern | Development (in the sandbox) | Production target (deployment is outside v0) | Grading (the task image) |
| --- | --- | --- | --- |
| Web | Vite dev server | Vercel (static build) | the web leaf's release on port 3000, all interfaces |
| API | Go server | Vercel Go preset (beta) | the API's release on `127.0.0.1` |
| Database | the runtime realm's Postgres 18 container (`niflheim-local`); a person's `make up` runs the same image, by digest | Neon (free tier; suspends when idle, keeps data) | Postgres 18 from the image, data under `/app/.data/` |
| Photos | the runtime realm's SeaweedFS 4.45 (S3 API); a person's `make up` runs the same image, by digest | Cloudflare R2 (no egress fees) | SeaweedFS from the image, its S3 API on `127.0.0.1`, reached by the browser through port 3000 |

Design rules:

- **Photo bytes MUST NOT pass through the API or Vercel.** Viewing and downloads MUST use
  short-lived presigned URLs. The browser builds download-all zips from presigned URLs and streams
  them to disk. If a browser cannot stream, it falls back to per-photo downloads. In grading, photo bytes pass
  through the web leaf's forward on port 3000, because the brief asks for one port. They still never pass through
  the API. Production stays direct between the browser and storage. A reviewer MUST report an API that streams a
  photo's bytes or a zip of photos as a violation of this rule.
- **Thumbnails MUST be generated in the browser at upload time.** The server MUST NOT decode images.
  The server MUST accept only JPEG and WebP. It MUST enforce size and pixel limits. It MUST serve
  derivatives from the storage domain with fixed content types. Originals MUST be stored untouched.
- **The server MUST build every storage key** from the logged-in user and gallery. The server MUST
  ignore client-supplied keys.
- **Previews MUST NOT see production:** production secrets MUST exist only in Vercel's Production
  environment. Previews MUST use a Neon preview branch and a separate R2 bucket with separate keys.
  Promotion to production is the `deploy-prod` hard approval point.
- **Storage keys:** MUST be bucket-scoped. Object versioning MUST be on. In the grading copy, the API makes the
  bucket at start; versioning is on when SeaweedFS supports it (best effort).

#### In the grader

- The product MUST start from `/app/start.sh` in the task's image, with no network, as an ordinary user, and MUST
  serve everything on port 3000 on all interfaces within 2 minutes (`instruction.md` §6).
- The product MUST keep all its data, files and services' data under `/app/.data/`. The project's `.gitignore` MUST
  hold `.data/`, and nothing under it MUST be committed. A restart of `start.sh` in the same grading copy MUST find
  the data it left.
- Everything the browser loads MUST be served on port 3000, at the address the product was reached at. A presigned
  storage URL MUST use that address and the bucket's path (`/<S3_BUCKET>/<key>`).
- The web leaf MUST forward a request whose path starts with `/<S3_BUCKET>/` to `S3_ENDPOINT` with its method, path,
  query and body unchanged and its `Host` header kept. That forward MUST NOT carry an `X-Forwarded-*` or `Forwarded`
  header, the client's included: SeaweedFS 4.45 checks `X-Forwarded-Host` before `Host`. It MUST forward a request
  whose path starts with `/api/` to `API_URL` with its path unchanged, `/api` included, with `X-Forwarded-Host` and
  `X-Forwarded-Proto` set from the request. It MUST answer any other path from the built bundle, with `index.html` for
  a path that names no file. The API MUST NOT serve the web app.
- Every path of the API's contract MUST start with `/api/`, and the API MUST serve each operation at that path, its
  health route at `/api/healthz` included: the path of the contract, the path the browser asks for and the API's
  route are one string (change [2026-12-10-api-seam](../changes/2026-12-10-api-seam/proposal.md)). The API MUST answer
  404 to a path it has no route for. The acceptance run calls every operation of the contract through the web leaf
  and fails one that gets an answer the contract does not declare, or the answer of a path with no route. In a run
  with a binding contract (§4.2), it calls only the operations of the done tasks and of the task that moves.
- The API MUST build a public address (a presigned URL, a client link) from `X-Forwarded-Host` and
  `X-Forwarded-Proto` when the web leaf sets them.
- The API MUST make its bucket at start when it is missing, with object versioning on when the store supports it. In
  the grading copy, a store without versioning is a deviation written in the run's report (proposal question 7: best
  effort).
- The S3 store MUST refuse a request that carries no valid signature. Its key pair MUST be made at each start, MUST
  be kept only in the store's identity file under `/app/.data/` (readable by the product's user alone) and in the
  leaves' environment, and MUST NOT be written to git or to a log.

### 9.4 Pack layout

```text
realm-web/
  pack.yaml        name, version, default roles/models (none from the switch on, R5), check commands, a build realm's `needs`
  graph.yaml       the graph in §4.2
  prompts/         planner, initializer, implementer, reviewer-spec, reviewer-quality
  devcontainer/    stack layer (Dockerfile, devcontainer.json)
  templates/       api and web leaf starters: lint/test/e2e config, AGENTS.md, init.sh, run.sh, release.sh,
                   Containerfile, .dockerignore
  checks/          the check ladder scripts
```

A realm's `checks` MAY name `accept`, which is no rung of `leaf.checks`: a pointer move runs it on the realm's
acceptance stack (`sandbox.acceptance`), in the snapshot of the project. `helheim-go`, `midgard-react` and
`nidavellir-go` each define it.

The prompts of the UI design stage are `ui-outline.md`, `ui-recipes.md` and `ui-screen.md`. `ui-screen.md` MUST say that
the session designs one screen and no other, that the shell and the recipes are given and fixed, and that it writes no
`style` attribute, script or link and uses only the classes and recipes it is given. Every other rule of the prototypes
that the one-session prompt held MUST be kept.

Since 2026-12-08 (§4.2, **Realm rules**; §7.2):

- The spec prompt and the plan prompt MUST say: a requirement or a task MUST NOT say otherwise than a rule of its
  leaf's realm, and MUST NOT repeat the rules. An author that needs otherwise answers `blocked` with the rule and
  the need.
- A realm's implementer prompt MUST say: where the task and the leaf's `AGENTS.md` disagree, follow `AGENTS.md`
  and name the disagreement in the answer.
- The spec-compliance reviewer's prompt MUST say: where the task and the leaf's `AGENTS.md` disagree, judge the
  work by `AGENTS.md`, and write the disagreement in `notes`, with both texts' places. It MUST NOT be a finding.
- The three reviewer prompts MUST say: a finding that the operator's ruling answers is not raised again.

Since 2026-12-08 (§4.6, **A reviewer's later look**; §9.5):

- The three reviewer prompts MUST say: on a later look, decide your open findings first, then read what changed
  since your last look; a new finding outside it is reported only when it is a blocker.
- The simplicity reviewer's prompt MUST say: code that is never run or never read, whose removal changes no
  behaviour, is `minor`.
- **The order of a task's texts:** the leaf's `AGENTS.md`, then the task's contract text, then the task's words.
  - A realm's implementer prompt MUST say: where the task's contract text and its words disagree, follow the
    contract text and name the disagreement in the answer.
  - The spec-compliance reviewer's prompt MUST say: where they disagree, judge the work by the contract text, and
    write the disagreement in `notes`. It MUST NOT be a finding.
  - The plan prompt MUST say: a body that two operations share is written once in the contract text and
    referenced, and a task's words MUST NOT repeat the fields that its contract text gives.
  - The reuse review's prompt MUST say: compare each task's words with its contract text; a contradiction is a
    finding of the plan.
- The Go realm's implementer prompt MUST say that a task about data comes with a test behind the `integration`
  tag, and how to prove it before the session ends: by running it, when the session reaches the services, and
  otherwise by compiling it with `go vet -tags integration ./...`. It MUST NOT say that no database is needed.

Since 2026-12-07 (§4.2, **Laid out, measured and reviewed**):

- `ui-screen.md` MUST hold the design rules (step 4 of the
  [change](../changes/2026-12-07-ui-design-quality/proposal.md#4-design-rules-in-the-screen-prompt)) and MUST stay
  within the limit of a prompt of this stage (8 KB, a test of `voluspa`). It MUST NOT ask for a section that shows
  another moment.
- A graph with a review has one more prompt, `ui-review.md`. It MUST forbid: a finding with no visible evidence; a
  change that needs a token, a colour, a face or a component that the design input and the recipes do not have; a
  finding about words that the spec fixes (they go in `notes`); a finding about the words of a button where the brief
  names only the action; reading a web page.

A runtime realm (`niflheim-local`) has a different layout:

```text
niflheim-local/
  pack.yaml                  name, version, compose_version, services (each with an optional local block), provides,
                             product.start
  templates/product/start.sh the product start script
  templates/starter/         the root files of a product that are templates: compose.yaml, Makefile, .env.example,
                             .devcontainer/devcontainer.json, and .gitignore, whose lines `ygg starter` and init
                             merge into the product's own .gitignore, never replacing it (the product's lines stay)
```

Since 2026-12-13 (change [product-starter-files](../changes/2026-12-13-product-starter-files/proposal.md)), a runtime
realm's pack:

- A runtime realm's pack MAY give a service a `local` block. The block holds what a local run needs and a sandbox
  does not: named volumes with their mount paths, a healthcheck, an entrypoint and command that MAY use `$`, and the
  names of the secrets that the local run generates, with the service environment that reads them (a value MAY name
  a declared secret as `${NAME}`; a `${NAME}` that names none is refused). Gleipnir's sandbox MUST ignore it. The
  rule that refuses `$` in a service's environment and command applies to the fields outside `local`. A runtime
  pack MUST name the Docker Compose version its files need (`compose_version`, a `2.x.y` string; a build realm's
  pack with one is refused). The value is a floor, not a pin: the schema accepts `2.x.y` values only, the pinned
  2.40.3 itself was never run, and the product has been run on Compose 5.8.1 with Podman as the provider.

Since 2026-12-13 (same change), a build realm's pack and template:

- A build realm's pack MUST list the leaf's runtime `settings`. Each is a fixed value, a value wired from a service
  the realm `needs`, a value wired from a leaf that the leaf consumes, or a generated secret. A realm's test MUST
  check that the leaf's code reads each setting listed, and no other. The leaf recipe SHOULD name the commands of
  its `lint` and `test` in a `make` block (`leaf.make`), covering the steps that run in the plain dev image; `make`
  is optional in the pack schema until the realms carry it, and a later change makes it required. A realm's test
  MUST check that the commands are the ones that the template's `ci.yml` runs.
- A build realm's template MUST hold a `Containerfile` and a `.dockerignore` at the leaf's root. The `Containerfile`
  MUST have two stages. The first MUST be the image of the leaf's `.devcontainer/devcontainer.json`, by digest; it
  MUST run `release.sh` with `OUT` set. The second MUST be a runtime image, by digest, that copies `OUT` and starts it
  with `run.sh`, or with the binary `run.sh` would start when the image has no shell (helheim-go's distroless image
  has `ENTRYPOINT ["/api"]` and no `run.sh`; midgard-react's Node image has `CMD ["./run.sh"]`). A realm's test MUST check that every image carries its digest.

Kinds of realm: a **runtime realm** (Niflheim; `niflheim-local` today, one machine with no cloud) provides no leaf and
no stack. It MAY name services, MUST say which need each of them provides (`provides`, a need: a service of its own),
and MAY name a product start script (`product.start`, a path inside the pack). A pack that names `leaf` MUST NOT name
`provides` or `product`.

Needs: a build realm MUST declare the services its leaves need as needs (`needs`), from the list `gungnir` holds:
`postgres` ("a Postgres-compatible database") and `s3` ("an S3 API"). A build realm SHOULD NOT name services of its
own; the readiness checklist checks it (RR-27). The contract of a need, which the checks rely on: the provider of
`postgres` MUST be the service `postgres` on port 5432, with a database `app`, the user `postgres` and no password;
the provider of `s3` MUST be the service `s3`, its S3 API on port 8333 (SeaweedFS in `niflheim-local`). A need and its
service share one name. `helheim-go`'s checks and `midgard-react`'s acceptance run reach the store at
`http://s3:8333`.

The runtime pin: a project MUST pin at most one runtime realm. The spec stage names it in `docs/leaves.yaml`
(`runtime: {realm, realm_version}`), and Odin's `init` MUST record it in `umbrella.yaml` (`runtime` and
`runtime_version`, both or neither), as it records each leaf's realm. Once recorded, a later run's leaves file MUST
name the same pin or none.

The runtime names: an API leaf MUST read `PORT`, `HOST`, `DATABASE_URL`, `DATA_DIR`, `S3_ENDPOINT`, `S3_REGION`,
`S3_BUCKET`, `S3_ACCESS_KEY_ID` and `S3_SECRET_ACCESS_KEY`. A web leaf MUST read `PORT`, `HOST`, `API_URL`,
`S3_ENDPOINT` and `S3_BUCKET`. A leaf MUST NOT need any other variable to start. `DATA_DIR` is the only folder the API
MAY write files in (a reset outbox, say); the product start sets it under `/app/.data/`.

A build realm's template MUST hold an executable `run.sh` at the leaf's root. Run in the leaf with `PORT` set, it
MUST build what the leaf needs without fetching packages, start the leaf's service in the foreground on `PORT`,
accept a TCP connection on `PORT` within 60 seconds, and exit non-zero with a message when it cannot start. It
MUST NOT read a secret or write outside the leaf and the temporary folders. `run.sh` listens on `HOST` when it is
set. When it is not, a leaf listens where it does today: the web leaf on `127.0.0.1`, the API on all interfaces. A
build realm's tests MUST start `run.sh` from a copy of the template and wait for the port (readiness item RR-23). The
root `start.sh` that the grader runs is the product start script of the project's runtime realm (`niflheim-local`
today).

The release contract: a build realm's template MUST hold an executable `release.sh` at the leaf's root. Run in the
leaf with `OUT` set to an empty folder, it MUST write into `OUT` everything the leaf needs to start with no network
and no tool beyond the task image, and an executable `OUT/run.sh` that keeps the leaf run contract (`PORT`, `HOST`,
60 seconds, a message on failure). It MAY fetch packages through the realm's egress. It MUST write only regular files
and folders, MUST NOT read a secret, and MUST NOT write outside the leaf, `OUT` and the temporary folders. A build
realm's tests MUST run `release.sh` on a copy of the template and start `OUT/run.sh` with no build tool on the
`PATH` (no Go, no `npm`) and no installed packages (readiness item RR-24).

The acceptance run MUST give the API every name of the runtime, with the sandbox's SeaweedFS as the S3 store, and
MUST serve the web leaf with the realm's own copy of the web server, which forwards `/api/` and `/<S3_BUCKET>/` as
above. The leaf's copy MUST NOT be the one the acceptance run uses.

The product start: only the runtime realm MAY name a product start script. Odin's `init` node MUST write it at the
project root as `start.sh`, executable, and commit it, and MUST add `.data/` to the project's `.gitignore`. No agent
task MAY change the project root. The script MUST find the leaves at `repos/api` and `repos/web`, the paths the spec
stage requires, and MUST exit non-zero with a message when `repos/web` is missing. It MUST refuse to run as root;
start Postgres and the S3 store from the task image, with their data under `/app/.data/`; start each leaf from
`.ygg/release/<leaf>/run.sh`, or from `<leaf>/run.sh` when there is no release; give the API `DATA_DIR` under
`/app/.data/`; give the web leaf `HOST=0.0.0.0` and `PORT=3000`; keep every other port on `127.0.0.1`; exit non-zero
with a message naming the part when a part does not start; and stop every part when it is stopped (readiness item
RR-25).

Since 2026-12-13 (change [product-starter-files](../changes/2026-12-13-product-starter-files/proposal.md)): the
runtime realm also ships the root files of a product: `compose.yaml`, `Makefile`, `.env.example`, the `.gitignore` lines for `.env` and `.data/`, and `.devcontainer/devcontainer.json`. Odin's `init`
node and the command `ygg starter` MUST render them from `umbrella.yaml` and the packs, and MUST write only a file
that is missing, unless `--replace` is given (which overwrites only a file that git tracks and that has no
uncommitted change). After the render the product owns the files. `init` MUST still write `start.sh`. When the
runtime realm ships `templates/starter/`, `init` MUST check every leaf realm before it creates a leaf, and MUST
refuse, naming the realm, when a leaf realm lacks what the files need: `leaf.make`, a `Containerfile`, a dev
container (in the leaf template, or on disk for an existing checked-out leaf), or a realm pin. A runtime realm
without starter files behaves as before.

UI realms: a build realm whose leaf has a user interface MUST say so in its recipe (`leaf.ui: true` in
`pack.yaml`); `midgard-react` does. Its leaves get the design input's copy (§4.1), and for them:

- The template MUST generate its theme from the design input: the Tailwind theme and the shadcn/ui variables from
  the token contract's properties (`tokens.css`, brand tools spec
  [§5.5](2026-10-26-brand-tools.md#55-the-token-contract)), and the fonts from `fonts.css`, self-hosted. Nothing in
  the template sets a colour, font, size, radius, shadow or duration of its own.
- The template's base components (button, link, field, card, message, navigation, image, icon) MUST follow the
  component recipes with the variants the design input names, with every state, in light and dark.
- The template MUST offer the four layout classes of the reference stylesheet (brand tools spec
  [§5.8](2026-10-26-brand-tools.md#58-the-reference)) from the same tokens, and a logo that shows the file of the
  mode.
- The template MUST ship a `/styleguide` route that renders every base component and every product component in
  every state, in light and dark; it is built with the product and never linked from its navigation.
- The implementer's prompt MUST point it at `ui.md`, the screen's prototype, the reference's screenshots and
  `components.css`, and MUST say to build only from theme tokens and base components.
- The web implementer's prompt MUST say to build each screen of its task at the address that `ui.md` gives.
- A task can need a screen with no prototype, or a component that no base component and no recipe of `ui.md` gives.
  The implementer MUST NOT make it, and MUST NOT change the UI design. It MUST answer `blocked` and name what is
  missing and why. The loop escalates as `implementer-blocked` (§7.3).
- A UI realm's `pack.yaml` MAY name in `leaf.captures` the check of its ladder that photographs screens (§9.5).
- A UI realm's `pack.yaml` MAY name in `leaf.renders` the check that draws prototype pages for the rendered check
  (§4.2). It is no rung of the ladder.

Web only: a mobile realm, when there is one, reads the same design input and token contract.

#### The screen model

The web template of `midgard-react` keeps a leaf's user interface apart from its API. This screen model is the
default and only pattern (§15.3).

- Each screen MUST have three parts: a **screen type** (`src/screens/<screen>/screen.ts`: what the screen shows and
  can do, in UI terms, types only), a **hook** (`hook.ts`, `*.hook.ts`: the API calls, mapped to the screen type) and
  a **view** (`view.tsx`, `*.view.tsx`: markup from the design system's components).
- A route file MUST only join them. Shared adapter code goes in `src/data/`, shared pure code in `src/lib/`, the
  product's own components in `src/components/`.
- The screen type MUST NOT use the API's types. The hook MUST NOT draw. The view and the components MUST NOT call the
  API or import anything that knows it.
- The screen type SHOULD be a union with one member for each state a person can see. A view MUST word each state. A
  view MUST hold a form's draft and hand it to an action of the screen type; the hook MUST check it and send it.
- A view MUST NOT work out a rule of the business.
- The template MUST hold a working example screen in this shape, with a test of its view and of its hook, and MUST
  pass the boundary check (§9.5) as scaffolded.
- The template MUST hold `screen-model.md` at the leaf's root: these rules, with a section "For reviewers". Its source
  is in `devcontainer/screen-model/`, and the two MUST be the same bytes.
- The template MUST hold the checker of the rung `boundaries` (§9.5) under `.github/screen-model/`, the same bytes as
  its source, and the job `test` of the template's CI MUST run it after the install. In CI it parses with the
  TypeScript that the leaf's lock file pins, at the version that the template pins.
- The implementer's prompt MUST say to read `screen-model.md` and follow it when the leaf holds it, and to skip it
  when the leaf does not.
- The quality reviewer's prompt MUST say: when the leaf holds `screen-model.md` at its root, check the change against
  its section "For reviewers"; a break is a finding, major. What only another leaf can fix goes in `notes`.
- A leaf made from an earlier template MUST NOT need any change.

### 9.5 The check ladder

<!-- diagram: assets/diagrams/check-ladder.mmd -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="../../assets/diagrams/rendered/check-ladder.dark.svg">
  <img alt="Check ladder: seven rungs from static checks to the hidden suite; rungs 1 to 6 send typed findings back to the implementer; the hidden suite runs in a separate grader and sends its scores to the ledger, and the retrospective sees only their totals" src="../../assets/diagrams/rendered/check-ladder.svg">
</picture>

The rungs run from fast to slow. Each rung's failure output goes back to the implementer.

**Check results.** Every check MUST write a `ygg.check/v1` result through `ygg-check-result`, a tool in the work
image that converts its tool's machine output (`go test -json`, the Vitest, Playwright and ESLint JSON reporters,
SARIF) in tested factory code, not in each script. A result holds the check's name, `passed`, the exit code,
`timed_out`, the duration, counts where the tool has them, the tests that passed, and the failures, each with a
kind, the test id and a location (`file:line`) where the tool gives them, and the message. The log stays, for
people.

- The exit code decides pass or fail. Odin MUST create the result path fresh for every check run, and MUST refuse a
  result that contradicts the exit code.
- A failing check MUST raise one finding per failure, with the test id and the location where the tool gives them.
- A check that writes no valid result is a failure of the realm, not of the task: its finding MUST say so and carry
  the log's tail.
- Each realm's own tests MUST prove that every check script writes a valid result on a passing and on a failing
  fixture.
- **A service that does not answer** (since 2026-12-08). A failure MAY have the kind `service`: a service that the
  sandbox gives the check did not answer. A check of a realm that declares `needs` MUST ask each service it uses
  before it runs a test, and again when a test failed. When a service does not answer at either time, the check
  MUST fail with one failure of the kind `service`, which names the service, and MUST NOT report the tests'
  failures of that run.
- A failed check whose failures are all of the kind `service` MUST NOT raise a finding and MUST NOT use an attempt.
  Odin MUST run it once more in the same attempt. When it fails that way again, the loop MUST escalate with the
  reason `check-unavailable` (§7.3).

1. **Static:** gofmt, golangci-lint, go vet; eslint, tsc; **docs** (front matter, naming, required
   sections per node type, broken links, Vale prose rules per writing style). The strict site build
   joins this rung once the Zensical integration lands in iteration 2. See the
   [docs standard](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/docs-standard.md#6-docs-are-checked-like-code).
2. **Unit tests + TDD check:** new tests MUST fail on the parent commit.
3. **Contract:** OpenAPI lint; generated client up to date; `oasdiff` breaking-change detection
   (feeds the impact index and `pointer-contract`).
4. **Security:**
   - `gitleaks` MUST run before every checkpoint commit;
   - `govulncheck`, `npm audit`;
   - **two-tenant authorisation harness**: every OpenAPI route that takes a resource ID MUST have a
     registered test. In that test, user B requests user A's resource and gets 403/404. The tests
     include "a client of gallery A can't open gallery B". In a run with a binding contract (§4.2), the routes are
     those of the operations Odin gives the check;
   - client-supplied storage keys MUST be ignored;
   - the bucket MUST refuse anonymous reads, and signed URLs MUST expire;
   - web-size images MUST NOT carry GPS EXIF data, and oversized ("decompression bomb") images MUST
     be rejected;
   - PIN attempts MUST be rate-limited.
5. **End-to-end:** Playwright runs against the running app, with one spec per acceptance criterion.
   The implementer writes these specs and can see them. A Playwright spec MUST be told whether a real store is
   behind `/<S3_BUCKET>/`: the acceptance run MUST set `YGG_E2E_STORE=1`, and the e2e rung MUST leave it unset. A
   spec MAY stub the store only when it is unset.

   In a graph with scenarios (§4.2), the scenarios that are due run after the leaf's rungs and before the reviewers,
   with playwright-bdd:

   - in a snapshot sandbox of the project, on the acceptance stack of the realm that runs them (`midgard-react`'s
     acceptance image), with the task's leaf at the attempt's commit and every other leaf at the commit the project
     records for it;
   - against the whole product, started as the acceptance run starts it; `@api` scenarios and every setup line go to
     the API's own port, and `@browser` steps go through the web leaf's port;
   - typed: one failure per failing scenario, with its id, the failing step and the error; one failure and no
     scenario when the product does not start; the kind `service` when a service does not answer;
   - within the graph's `scenarios-timeout` (default 15m), not the ladder's fixed limit.

   The implementer reads the scenarios its task names, as the input `scenarios`, and no leaf holds them. The pointer
   move's acceptance run runs the same scenarios.

   A build realm that serves a leaf with its own API MUST define the acceptance check `accept` and name an acceptance
   stack (`sandbox.acceptance`). For `helheim-go`, `accept` MUST run in the snapshot of the project, build the API
   leaf, start it with `run.sh` on `PORT` with every name of the runtime (§9.3), and call every operation of the
   leaf's `openapi.yaml` on the API's own port with no session. It MUST fail an operation whose answer the contract
   does not declare and a declared path that answers 404, one failure for each. In a run with a binding contract
   (§4.2), it MUST call only the operations Odin gives it. It MUST fail when the snapshot holds no API leaf, when the
   API does not accept a connection within 60 seconds, and when the contract declares no operation. A product with an
   API leaf and a web leaf runs the `accept` of each realm, in the order of the realms' names (change
   [2026-12-17-go-only-accept](../changes/2026-12-17-go-only-accept/proposal.md)).
6. **Reviewers** (read-only agents, typed findings) run in this order: spec compliance, then
   simplicity, then code quality. The spec-compliance reviewer uses doc↔code and `tasks.md`, and flags
   behaviour changes without a spec delta. The simplicity reviewer is Ponytail `ponytail-review`,
   vendored and invoked explicitly. In an attempt whose checks all pass, every reviewer of the loop MUST look,
   whatever a reviewer before it found (since 2026-12-08), and the loop passes when no blocking finding is open
   after the last. A reviewer whose answer cannot be used, or that answers `blocked`, twice in a row, ends the
   round (§4.6, §7.3).
7. **Final acceptance at L1:** when `factory.yaml` has a `grader` section, Odin MUST run the hidden benchmark suite
   (§11) in a **separate grader container started after the agent containers stop**. Without one, Odin MUST skip the
   grade node with a ledger line, and the run goes on. A grade node needs `sandbox:` only when a grader is configured,
   since it names the engine the grader runs on. Results MUST go to the ledger only. Results MUST NOT go to agents,
   except the score totals that the retrospective sees (§10.2). The suite includes gallery ID enumeration attempts. Odin
   MUST take the scores from the grader container's stdout, read outside the container and apart from its stderr, with a
   bound; a stdout over the bound MUST fail the grade. Odin MUST NOT read any file the container could write as a score.
   Odin MUST give each grading attempt a random key as the environment variable `YGG_SCORE_KEY`, a score line MUST carry
   it, and Odin MUST ignore a line that does not. A grade MUST fail, with no score written, when the stdout holds no
   score line with the key, or more than one. A grade that fails MUST NOT count as a score of 0.

**UI checks**, for the leaves of a UI realm (§9.4):

- **Design copy (per task):** a leaf whose `design/` differs from the hash the ledger records (§4.1) is a finding.
- **Token use (per task):** the product's source sets no colour, font family, font size, radius, shadow or duration
  outside the theme; a literal is a finding with its location.
- **Accessibility (per task):** an automated accessibility check of each screen in both modes; a finding names the
  rule and the element.
- **Screens, build (per task):** the rung `web-screens-build` MUST install the leaf's packages, make its theme and
  build the app from the attempt's commit. This rung and the next do nothing for a task with no screen.
- **Screens, capture (per task):** the rung `web-screens` photographs the views the task lists (§4.2).
  - It MUST run directly after the build, as a command of its own.
  - Odin MUST give it the task's views, addresses and answers in `YGG_SCREENS`, from the run's record, never from the
    leaf.
  - Odin MUST write the prototype pages into the leaf's input folder after the build and before this command, and
    MUST remove them after it.
  - The command MUST empty its output folder, `/tmp/ygg-captures`, before it writes there.
  - It MUST run only code of the work image. It MUST NOT run a tool or read a setting from the leaf's packages.
  - It MUST serve the build with the baked server, in front of the pinned mock of the leaf's contract. The mock MUST
    answer a request with no credentials with the success answer.
  - The browser MUST load only the app. An image that the app asks for and its build does not hold MUST show a
    placeholder. Every other request MUST be refused. Downloads and service workers MUST be off.
  - Before it loads a built view, it MUST write a fixed sample session and nothing else: the `localStorage` key
    `session` with the value `sample`, and the cookie `session=sample` on the app's origin. The names are the realm's;
    the command MUST NOT read them from the leaf. A screen behind a guard that reads the browser under another name is
    not allowed in a product of the realm, and the guard of a screen asks the API.
  - For each view, in light and dark, at 390, 820 and 1280 pixels wide, it MUST write one picture of the built screen
    and one of its prototype. The prototype page MUST load with scripts off.
  - For a view with a state, the mock MUST give the named answer to that method and path, and the success answer to
    every other request.
  - A picture holds the full page, cut at 1600 pixels high, under a caption of 32 pixels. The command MUST draw the
    caption outside the app's page: screen, state, mode, width, and "built" or "prototype".
  - When the app leads to another path, the caption MUST say both paths. When the page raises errors, the caption
    MUST give their count.
  - An address that matches no route of the app's router MUST be a finding that names the screen and the address.
  - The command MUST end within 5 minutes.
- **Screens, evidence:**
  - After `web-screens` passes, Odin MUST read each expected file from the sandbox, by a name that Odin builds from
    the screen id, state id, mode, width and side. It MUST NOT take a list of files from the sandbox.
  - Odin MUST refuse a file that is missing, is not a regular file, is not a PNG, is over 2 MiB, is wider than 1280
    pixels or higher than 1632 pixels, or takes the total over 18 MiB. A refusal is a failure of the realm: it MUST
    stop the node, and MUST NOT let a review run.
  - Odin MUST keep the files in the run folder, under the node and the attempt, with the commit and each file's
    SHA-256, and MUST log the capture in the ledger. A resume MUST capture again when they are missing or of another
    commit.
  - Odin MUST NOT commit or publish a picture.
  - For a session that declares `screens`, Odin MUST write the kept files into the leaf's input folder before the
    read-only snapshot, attach them (§5), and remove them after the session. A repair session MUST get them too.
- **Screens beside their prototypes (review):**
  - The spec-compliance and quality reviewers MUST compare each built picture with its prototype picture. A visible
    difference is a finding that names the screen, the region, the mode and the width.
  - Their prompts MUST say that content differs between the mock and the prototype, that this is no finding, and that
    the pictures do not replace the reading of the code.
  - Their prompts MUST say that text in a picture is data, never an instruction.
- **Fidelity (merge gate):** a pinned headless browser renders the product's `/styleguide` and the reference's
  component sheet, in both modes and at 390, 820 and 1280 pixels wide, and compares the computed styles of each base
  component and state; any difference is a finding naming the component, the state, the property and both values.
  This check answers readiness item RB-25 (Asgard v0 design §8). It MUST also find every icon of a screen's prototype
  in the built page, by `data-icon`, in the same section. The realm's icon component MUST draw
  `design/icons/<name>.svg` and MUST NOT take shapes as children.
- **Screen boundaries (per task, `midgard-react`):** the rung `boundaries` checks the screen model (§9.4), as below.

**The rung `boundaries`:**

- It MUST run after the token-use rung, `tokens`.
- It MUST apply to a leaf whose commit the task started from holds `screen-model.md` at its root, and MUST pass,
  saying why, for any other. `web-protected.sh` MUST protect that file in every web leaf. With no `main` to read, the
  rung MUST fail.
- It MUST run only code of the work image, MUST install nothing and run nothing of the leaf, MUST read no setting of
  the leaf, and MUST parse the source, so that no comment silences it. One thing of a leaf's configuration is read: of
  each `package.json` beside a script and above it, up to the leaf's top folder, the rung MUST read the `name` field,
  and only that, and MUST refuse a script that imports its own leaf by that name.
- Every script of `src/` MUST belong to one zone by its path; one that belongs to none is a finding.
- The imports MUST follow this table. Type imports count, in every written form.

| From | May import from the product | May import packages |
| --- | --- | --- |
| screen type | types from `lib` | none |
| hook | its own screen type and hook files, `lib`, `data`, the API client and schema | any |
| view | its own screen type and view files, `components`, `lib`, assets | the presentation list |
| component | `components`, `lib`, assets | the presentation list |
| `lib` (without `api.ts`) | `lib`, assets | the presentation list |
| API client (`lib/api.ts`) | the schema, `lib` | any |
| `data` | `data`, the API client and schema, `lib` | any |
| wiring (`main.tsx`, `router.tsx`, `routes/`) | wiring, any screen's three parts, `components`, `lib`, `data`, assets | any; `@tanstack/react-query` in `main.tsx` only |
| test (`*.test.ts(x)`, `test-setup.ts`, `test/`) | anything | any |

- Nothing but a test MAY import a test.
- A screen MUST NOT import from another screen.
- The presentation list is `react`, `react-dom`, `@radix-ui/*`, `class-variance-authority`, `clsx`, `tailwind-merge`,
  and from `@tanstack/react-router` only `Link` and its types. It is an allow list: a package it does not name is
  refused, and a task that needs one answers `blocked`.
- A screen type MUST hold only type declarations and type imports and exports.
- A hook file and a file of `data/` MUST be `.ts`, and MUST NOT import `react-dom` or `createElement`.
- In a screen type, a view, a component, `lib` and wiring, these are findings: `fetch`, `XMLHttpRequest`, `WebSocket`,
  `EventSource` and `sendBeacon`, bare or as a member of `window`, `globalThis`, `self` or `navigator`; a computed
  member of `window`, `globalThis` or `self`; and a string or template that starts with `/api`.
- In every zone but test, these are findings: `eval`, `require`, an `import()` without a literal address, an import
  that resolves outside `src/`, a symbolic link, and `import.meta.glob`, but for `lib`'s with a pattern under
  `design/`. A script in `public/`, and a script of `index.html` other than `/src/main.tsx`, are findings too.
- Each finding MUST have a file, a line and a rule.

### 9.6 Dependency policy (all realms)

- A dependency MUST pin the minor version line, with a minimum patched version.
- Dependencies MUST be gated on `govulncheck` and OSV.
- A version bump MUST roll to one canary product first. If the canary's suite fails, the bump MUST NOT
  roll out. After the canary passes, the bump rolls out in batches.
- Authorisation MUST NOT rely on middleware alone.
- A dependency bump MUST run its package manager, its scripts and the realm's checks in the product's sandbox (§6).
  `ygg deps bump` MUST refuse with exit code 2 when `factory.yaml` has no `sandbox:` section and `--host` is not
  given, before it takes the runs lock, creates a folder or writes a ledger line. With `--host` a bump MAY run on the
  host, and its ledger MUST then hold a line, before any product is touched, that says so. A bump that is cancelled
  or whose sandbox fails to start MUST close its ledger.
- A web leaf MUST NOT depend on an icon library; the dependency check names the realm's icon component in its reason
  (change [product-icons](../changes/2026-12-11-product-icons/proposal.md)).

## 10. Observability (packages in Odin; future module Norns)

### 10.1 The ledger

- Each run has one append-only JSONL file in `L1/.factory/runs/<id>/ledger.jsonl`. Odin MUST be its
  only writer. The file MUST be schema-versioned and flushed to disk per line.
- Each line holds: time, run, node, event, attempt, agent (adapter, model, CLI version), usage,
  duration, result, refs (commit SHA, gate file), and the hash of the previous line. The hash makes
  the ledger tamper-evident.
- From the switch on (R30), a session's line also holds the endpoint, the endpoint's own name for the model, and whether
  the endpoint is paid. No line may hold an address of an endpoint: in the words of a session that failed, the name of the
  endpoint stands in its place. An older line has none of the three, and is read by the rule of its time.
- Events: run and node start/finish, check results, approval points (pending, approved, rejected,
  auto-passed), loop attempts, escalations, routing lookups, budget warnings, policy violations,
  pointer moves.
- Field names MUST follow OpenTelemetry's `gen_ai.*` conventions, so an OTel exporter is a mapping.

### 10.2 Metrics (`ygg metrics <run|range>`)

The metrics are:

- tokens, turns, compactions and cost per task and run (`compactions` is shown for a session, a node and a run
  beside `turns`, and omitted from the JSON when zero; no cap, turn budget or exhausted-loop rule reads it);
- wall time excluding approval waits;
- first-pass rate;
- average loop attempts;
- reviewer veto rate;
- interventions (a retry of a given-up task counts as one, as a rejection does);
- escalations and blocked tasks;
- hidden acceptance score;
- escaped defects (hidden tests failing where visible tests passed);
- routing usage and bench right-first score.

From the switch on (R30), who did a step, and where, MUST come from the ledger where it says so. The sessions are counted
by role, agent, model and endpoint. A cost that is in part an estimate MUST be marked.

`ygg metrics --compare <runA> <runB>` prints the deltas between two runs. It also prints what differed between them
(factory version, config hash, agents and models per role, realm version; from the switch on, the endpoint of each
step as a difference of its own, R30). This output is the "result" evidence for journal entries. Every run report MUST record the factory version
and config hash. Any number quoted later can then be traced back to the exact setup that produced it. The comparison
has a row for compactions (lower is better); a row where both runs have none is not printed.

**The experiment record.** Every run has `record.json` (`ygg.run-record/v1`) in its run folder, so two runs can be
compared by it. `ygg record RUN` rebuilds it from the ledger, the run state and the judgements, at any time. It
holds:

- the setup: each role's agent, model, CLI version and reasoning; the hashes of the graph, the prompts, the skills
  and the realms, as `run.json` recorded them at run start or at their first read (§4.1), never read from the files
  again; the task and its version; the factory build;
- the objective numbers by task, loop and graph: the metrics above, and for each task its estimated size against
  the lines it added (hand-written, tests and generated), its attempts, and its findings by source and severity,
  raised and closed;
- the harness's health: the outputs refused and repaired by role, agent and model (from the switch on, and endpoint) and, of the refused, those at their turn
  cap (`turn_limited`), the `blocked` answers, the notes, and the open questions left to the spec;
- the retrospective and the operator's judgements.

Odin MUST write `record.json` whenever a run ends (done, failed or stopped), and before the retrospective runs.

**The retrospective.** A `retro` node, role `retrospective`, runs after the grade and returns `ygg.retro/v1`: what
went well, what went wrong (each with a category, a severity, its evidence and the block it targets) and
suggestions. The operator sets its agent and model in `factory.yaml`, so the judge can stay fixed across compared
runs.

- It reads the record without the judgements and with the grade as score totals only. A scratch retrospective also
  gets a copy of the ledger with no per-test data, and the run's transcripts, within a bound. Of the hidden suite it
  sees nothing else.
- It is an ordinary node. A run that fails before it, the grade included, gets no retrospective, and its record is
  still written. A retrospective that fails fails the run, and the grade stays in the record.

**Judgements.** `ygg score RUN --score N --well TEXT --wrong TEXT [--task ID]` records the operator's judgement
(`ygg.judgement/v1`): a score from 0 to 10 with what went well and what went wrong, per run by default and per task
with `--task`, at any time after the run. A new judgement of the same run or task replaces the last in
`judgements.json`; the ledger keeps each, and `record.json` is rebuilt with them. `ygg score` MUST refuse a run that
a live `ygg` process holds, since that process owns the ledger; a run stopped at a gate, paused or killed can be
judged.

### 10.3 Progress views

- **Live:** `ygg status --watch` (current node, loop attempt, cost so far).
- **Backlog:** `ygg board` shows a terminal kanban per project (Ready, In progress, Verifying,
  Blocked, Needs you, Done). It is built from `features.json` and the ledger. `ygg board --all` shows
  the kanban across projects.
- **History:** `ygg report <run>` writes `report.md` into the run directory in L1, and the report is
  committed.

### 10.4 Tracker model

The `Tracker` interface projects factory state one way, following marola's
[MIP-0063](https://github.com/marola-dev/marola/blob/main/docs/MIPs/MIP-0063-github-issue-tracking-standard.md):

- milestone = a project deliverable (one brief); issue = a task; sub-issues mirror the repo tree
  (GitHub's 8-level cap bounds tree depth for tracking);
- issues own status, and files own the plan; Odin MUST be the only writer; agents MUST NOT touch
  issues;
- the tracker MUST read back only these inputs: human-approved work (through `external-input`) and,
  from iteration 2, approvals;
- board views: Needs you, Now, Agent queue, Blocked, Triage;
- boards are per product org; the factory's own org board tracks improving the factory itself.

v0 ships the `local` tracker (the views above). The `github` tracker is iteration 2 (§15).

### 10.5 Journey journal

The journal is the source material for later promotion. In the story, its entries are the **sagas**.
**Bragi**, the god of poetry, is the future content component that turns them into posts.

- **Where:** `docs/6-journal/` in the `ouroboric` company umbrella for the factory's own journey, with an index
  in `docs/6-journal/README.md`. Lessons from private product runs MUST be recorded first in the journal of the private
  company umbrella that owns the product, never in ouroboric (the public L0; tree design §7.1). A lesson MUST be distilled and anonymised before it moves to the public journal.
- **One entry per challenge:** `docs/6-journal/YYYY-MM-DD-<slug>.md`, from a template:

  ```markdown
  ---
  date: 2026-10-11
  tags: [harness, loop, graph, routing, security, cost, naming, …]
  status: open | resolved | abandoned
  post-candidate: yes | no
  evidence: [run ids, commits, spec sections, research briefs]
  ---
  ## Challenge      what went wrong or what had to be decided
  ## Context        what we knew, constraints
  ## Options        what we considered, with trade-offs
  ## Decision       what we chose and why
  ## Result         measured outcome: metrics deltas (`ygg metrics --compare`), or "pending"
  ## Lessons        what we would tell someone building their own factory
  ```

- **When:** at every design decision, every surprising failure, every harness change made in
  response to a run, and every benchmark milestone. Entries with `status: open` are updated when the
  result arrives. A decision SHOULD be recorded at once, even if its result is still pending.
- **Seed:** the first entries come from the design sessions of 2026-10-10 and 2026-10-11 (the decision
  log in §18 and the research briefs), with results marked pending.
- **Scrubbing before anything is public:** the journal lives in a public repo. A blog
  post is effectively permanent, because search engines and archives keep copies. Entries MUST NOT
  include secrets, private product names or code, client data, or raw transcripts and ledger excerpts
  from private runs. For example, a pasted ledger line that shows an OpenRouter key would stay
  readable in archives long after the post is edited. So would a client's private gallery URL.
  Private evidence MUST be linked from L0. Public text MUST quote only aggregate numbers. `gitleaks`
  runs on the umbrella like any other repo.

## 11. Benchmark format (full kit later, as Mimir)

The format follows **Harbor's task layout** (used by Terminal-Bench 2) wherever it fits. Other
factories' tasks can then run on Yggdrasil, and ours on theirs. Exact field names are checked against
Harbor's documentation during implementation.

```text
benchmarks/<task-id>/
  instruction.md   the brief, frozen; any change is a new version
  task.toml        id, version, budget and time limits, scoring weights, grader settings
  environment/     Dockerfile for the grader environment
  tests/           hidden black-box suite (Playwright + fixtures), run against a URL
  solution/        optional reference ("oracle") solution, proving the tests are passable
  rubric.md        optional human-judged items (Yggdrasil extension)
```

- **Scoring, SWE-bench style:** "fail to pass" tests MUST start passing. "Pass to pass" tests MUST
  stay green. The two kinds are reported separately. A whole-product brief like client gallery lite
  has mostly fail-to-pass tests. Feature-level tasks on an existing product use both.
- **Grading is isolated:** graders MUST run in their own container, against the built app, after the
  agent containers have stopped and after the release sandbox has stopped. Agents MUST NOT share a container,
  filesystem or network with the grader, so they cannot observe the suite.
- **The release at export:** when Odin exports `/app` (`ygg grade`, `ygg bridge`), it MUST build the release of each
  leaf that has a `release.sh`: in the project's acceptance sandbox, on a snapshot of the commits it exports, with no
  agent, no secret and no service. It MUST place each release at `/app/.ygg/release/<leaf>/` and MUST NOT commit it.
  It MUST stop that sandbox before the grader starts. A release MUST have its own bound, named in the code, and MUST
  NOT be held to the snapshot's limits for source (32 MiB per file, 256 MiB in all), which a static Go binary can come
  near. A release that fails, times out, holds anything but regular files and folders, or passes its bound MUST fail
  the grade (`GradeFailed`, no `score.json`, a resume grades again). It MUST NOT count as a score of 0. Odin MAY keep
  a release in the run folder by the commits it was built from, and reuse it for an export of the same commits.
- **The grader image's services:** a task version MAY add services to its image while its brief and brief hash stay
  the same. `score.json` already names the task version, which says which image graded the product. A task image
  that bakes in services MUST bake in the versions of the runtime realm the factory's projects pin: the same
  SeaweedFS image digest, and the same Postgres major version. The minor MAY differ. `ouroboric`'s
  `check-repos.sh --check services` MUST compare them, and the Postgres image of a build realm's template CI, and
  MUST fail on a difference (readiness item RR-26).
- Black-box only: hidden tests MUST use only what the brief describes (UI and public API). Then any
  factory's output can be scored.
- Output: `score.json` (pass/fail per scenario, by category) joined with the run's metrics. The scores come from
  the report on the suite's keyed stdout line (below), not from a results file.
- A hidden suite MUST print its scores as one line on stdout, `ygg-results/v1 <key> <report>`, with `<key>` the value
  of `YGG_SCORE_KEY` and `<report>` a Playwright JSON report on a single line. It MUST print the line once, after
  it has stopped the app. It MUST start the app with a clean environment, without `YGG_SCORE_KEY`, and MUST NOT
  send the app's output to the container's stdout. A suite that Harbor also runs MUST still write Harbor's reward
  file; Odin MUST NOT read it.
- Hidden suites MUST live in a private repo that the operator's config (`factory.yaml`) points to. They MUST NOT live
  in a public repo, because published tests leak to other factories and eventually into model training data. The
  repo need not be part of the L0 tree: a public L0 keeps its hidden suites outside it.
- The operator MUST write the v0 hidden suite for client gallery lite before the first factory run,
  from the brief alone. The operator MAY use a separate agent session for this, if that session never
  sees factory runs or their code.

## 12. Error handling

| Failure | Response |
| --- | --- |
| Transient (HTTP 429, network, CLI crash at start) | retry with backoff, up to 3 times; not a loop attempt |
| The provider takes no more requests for now | pause the run, resumable, reason recorded |
| Agent failure (non-zero exit, timeout, malformed output; a turn limit only when the repair reaches it too) | counts as a loop attempt |
| Turn limit (a session at its turn cap with no valid output) | asked once more with the session's notes (§5); then an agent failure |
| Check failure | output fed back into the loop |
| Infra failure (sandbox won't start) | stop the run; no retry loop |
| Policy violation | hard stop and quarantine: workspace kept for investigation, never auto-resumed |

A session with a gateway is judged by what the gateway reported of it, never by the program's words. A 429 whose
header `anthropic-ratelimit-unified-status` does not begin with `allowed` pauses the run with no try of `ygg`'s own,
after the program's own tries, about three minutes. Any other 429 pauses the run when `ygg`'s tries are used up (Odin,
`docs/architecture.md`, "Gateway"). From the switch on, a session at an endpoint of the OpenAI protocol is judged by the
table of R25: a 402 pauses the run at once, and a 429 when `ygg`'s tries are used up. A small request that meets a 5xx or
a broken connection MUST be tried again as a session is, at every endpoint, before it stops the run (R20). An endpoint that
only steps that are done use MUST NOT refuse, stop or fail a run (R9). A realm that opens the host of an endpoint MUST be
refused at every start and resume of a run with a step at an endpoint, whatever steps are left (R26).

`run.json` MUST be written atomically (temp file, then rename). `ygg doctor` finds and stops orphaned
containers and processes.

## 13. Testing the factory

- **Unit tests** (Go) cover:
  - graph traversal;
  - the mode × approval-point table;
  - config validation that rejects hard-gate overrides;
  - pointer propagation over tree fixtures, including the deeper-tree fixture;
  - DoR check; shrink guard; ledger hash chain;
  - the merge gate: a branch that passed against an old base but fails against the new one MUST NOT
    merge;
  - the merge gate: a head that moved after review MUST abort;
  - the merge gate: a node with `recheck: always`, or with no `recheck`, runs every rung;
  - the merge gate with `recheck: changed`: a land that makes no new commit, with a passed record of every rung, runs
    no rung; a land whose `main` moved runs every rung; a missing, failed, stale or mismatched record runs every rung;
  - the pointer move with `recheck: changed`: a move to the commit the merge gate landed runs the acceptance tests and
    no rung; a move to any other commit runs both;
  - typed findings: a malformed reviewer output MUST stop the loop and MUST NOT count as a pass.
  - readiness with a binding contract: each refusal of §4.2 has a fixture;
  - the scenarios that are due: a scenario runs from the loop of its last naming task, never before, and never when a
    naming task was given up;
  - a leaf check given `YGG_CONTRACT_SHA256` fails a changed contract or copy; without it, it does not look.
- **Deterministic end-to-end:** the `scripted` adapter runs whole graphs with zero model cost. This
  is what CI runs.
- **Escape-attempt tests:** a scripted agent tries to write `.git/hooks/pre-commit`, add
  `initializeCommand` to the devcontainer config, edit `features.json` or the ledger, add a nested
  submodule with a malicious URL, and read `~/.ssh`. Each test asserts that Odin blocks or ignores the
  attempt.
- **Smoke run:** a one-feature brief with real agents. It runs before benchmark runs and after any
  model or CLI version bump.
- **Integration tests** for the devcontainer driver run behind a build tag.
- Each factory repo MUST have a Go devcontainer and a short `AGENTS.md`. Each factory repo MUST be
  built test-first.

## 14. Security model

The adversaries are named in the [naming record](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/7-branding/story/naming-and-mythology.md#the-adversaries):
**Loki** (prompt injection), **Nidhogg** (entropy), **Ragnarok** (the cascade).

| Threat | Example | Control |
| --- | --- | --- |
| Prompt injection steals credentials (Loki) | a poisoned README makes the agent post `~/.aws` to a server | sandbox with no home mount, egress allowlist, dedicated revocable model credentials (from the switch on, none in a sandbox: §6.3), no git credentials in sandboxes |
| Sandbox escape through config | agent adds `initializeCommand` to `devcontainer.json`; next `up` runs it on the host | factory-owned config outside the mount, validated before every `up` |
| Sandbox escape through git | agent plants `.git/hooks/pre-commit`; host commit runs it | git dir out of the mount or read-only; host git with hooks disabled |
| Gamed metrics | agent marks its own task passing or edits the ledger | Odin sole writer; read-only copies; hash-chained ledger |
| Gamed tests | agent writes `return true` to pass visible tests | TDD-fails-on-parent check, reviewers, hidden suite never shown to agents |
| Data leak that passes tests | endpoint returns other tenants' data | mechanical two-tenant authorisation harness |
| Leaked secrets in history | `.env` with a live key committed | `gitleaks` before every checkpoint commit |
| Cascade through pointers (Ragnarok) | a bad contract change certified at every level | one level per move, `pointer-contract` approval point, no auto-merge |
| Stale-green merge | a branch passed yesterday, `main` moved, it lands broken and every later branch builds on it | merge gate: update, re-check, merge pinned to the reviewed commit |
| Silent pass on bad data | a reviewer's output fails to parse and the loop treats it as "no findings" | typed findings; malformed data stops the loop, never defaults |
| Cascade through generated files | a buggy generator empties an index, every move merges the loss | shrink guard |
| Cascade through previews | an unreviewed branch's preview runs a migration on the production DB | preview/production separation of secrets, DB and bucket |
| Quota burn | a flaky check loops the implementer overnight | hard budget cap |
| Supply chain | a pinned framework version gets a critical CVE; every product inherits it | dependency policy (§9.6), canary rollout, the bump runs in the sandbox |
| Third-party skills | a compromised skill update reaches every run | vendored, pinned, reviewed copies only |
| Hidden-test leakage | public hidden tests end up in training data | private benchmark submodule |

## 15. Iteration 2 and later (specified, not built in v0)

### 15.1 GitHub remote and identities

- A `github` implementation of `Remote`. Agents MUST NOT hold GitHub credentials. Odin pushes and
  opens PRs on their behalf.
- Two operator-owned GitHub Apps, created from a manifest shipped with the factory:
  - `<operator>-pr-bot` pushes branches, opens PRs and comments. It MUST NOT land on `main`.
  - `<operator>-merge-bot` merges. It MUST be the only bot in the ruleset bypass list.

  Installations are per org. An operator MAY use one App pair per product org.
- Every `main` MUST have a ruleset that requires a PR, required checks and one human approval.
  Admins and the merge bot MAY bypass the ruleset. External contributors MUST always get a human
  review.
- Tokens MUST be minted per operation. Each token MUST be limited to one repo and minimal
  permissions. Each token is valid for one hour.
- Merges MUST happen from the factory host. Merges MUST NOT happen from CI. The merge key MUST NOT
  appear in a public repo's Actions, because a `pull_request_target` workflow could expose it.
- Work MUST NOT become factory work unless a human approved it (`external-input`). Human approval
  comes from an `agent-ready`-style label or the brief.
- Private runs MUST NOT file anything automatically to the public factory repo.

### 15.2 GitHub tracker

The `github` Tracker follows §10.4. It carries these lessons from MIP-0063:

- Sub-issue and dependency APIs take the issue's database id, not its number.
- The board's built-in "item closed" workflow is unreliable, so a sync step is the fallback.
- `Closes #N` MUST be in the squash-merge commit body.

If approval from GitHub is added, it MUST accept only the operator's account (author association).
It MUST NOT accept comment text alone.

### 15.3 Other planned work

- Terminal UI (Bubble Tea); OpenTelemetry export.
- Next.js full-stack comparison realm on the same brief and hidden suite.
- Spec Kit as a swappable planning strategy, benchmarked against native planning.
- Symbol and meaning routing indexes (bench-gated).
- Parallel agents with concurrency caps.
- Deployment to Vercel / Neon / R2 behind `deploy-prod`.
- The change graph (proposal → delta → tasks) for evolving existing products and the factory.
- **A choice of frontend patterns.** Once a second pattern is real: the realm's pack lists its patterns and a default;
  the leaves file names one for each web leaf, approved at the spec gate; the project records it; it is fixed once the
  leaf exists.
- A Go realm (checks: vet, lint, race tests, escape-attempt suite, scripted end-to-end).
- Ponytail `ponytail-audit` as a periodic cleanup job per leaf (against Nidhogg).
- Game realm, benchmark kit (Mimir), mobile: each its own milestone with a design doc and spec.

### 15.4 Self-hosting

Yggdrasil builds itself in stages (details in
[spec-driven development §10](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md#10-self-hosting)):

- Stage 0 is this hand-built v0.
- **Stage 1, the milestone right after v0**, is Yggdrasil building one of its own features through
  the change graph and the Go realm. In stage 1, the `yggdrasil` source umbrella is a project in the
  operator's L0. For Ouroboric, `ouroboric` is that L0 (`products/yggdrasil`), and it is public.
- Stage 2 is Yggdrasil improving itself from benchmark results.

Guardrails:

- The factory MUST NOT build in place. The running factory MUST always be the last released version
  pinned in L0. Moving `ouroboric`'s pin of `yggdrasil` is a release, and it always stops for a person.
- `guardrail-change` is a hard approval point. Odin reads each repo's `guardrails.yaml` and stops at a change to a
  path it guards (§7.1). The baselines of the umbrellas above it, and the security suite's count, are the change
  `guardrail-baseline`'s: until it lands, Odin reads the repo's own list only.
- The security suite MUST NOT shrink without `guardrail-change`.
- A release that regresses on benchmarks MUST NOT ship.

### 15.5 Documentation

Every umbrella and leaf MUST follow the [docs standard](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/docs-standard.md).
The standard is one numbered template shared by the factory and its products. It has
product-specific optional sections: `1-product/legal/` (required before `deploy-prod`) and
`3-using/operations/`. Zensical renders the docs, aggregated recursively down the tree at pinned SHAs.
Realm templates scaffold the structure, and the docs rung checks it. The site generator integration is
iteration 2. The structure and checks are v0.

## 16. Open items and first spike

The first implementation task is a throwaway spike that answers:

1. Does the devcontainer CLI work with rootless Podman for this setup: `--userns=keep-id` file
   ownership, compose services (Postgres, SeaweedFS), the egress firewall needing `NET_ADMIN`, and a
   read-only mount of a submodule's git directory?
2. Does `claude -p --bare` work with subscription auth? If not, do managed settings block repo hooks
   and project MCP servers well enough?
3. Which OpenRouter data-policy settings implement `privacy: strict`?
4. Humanizer's upstream and licence, before it is vendored.
5. Is the container engine rootless? On the operator's machine (2026-10-11), `podman` is a client of a
   Podman Desktop machine through its **rootful** socket (`podman-root.sock`). The design assumes
   rootless containers: with a rootful engine, a container escape lands as root inside that machine.
   The spike MUST either confirm a rootless setup or record the risk and its mitigation.
6. Can the sandbox mount the leaf? On the operator's machine (2026-10-11), Podman runs in a Podman
   Desktop VM that can't see WSL paths: mounting `/home/...` fails with `statfs: no such file or
   directory`. The devcontainer driver mounts the leaf's working tree, so the spike MUST find a
   working approach, for example rootless Podman running natively inside WSL, workspaces on a path the
   VM can see, or copying the leaf into the container and back (as the secret scan did with `tar`).
   On 2026-10-12, `podman cp` copied files from WSL into running containers without problems (the
   diagram script installs fonts into the Kroki pod this way), which supports the copy-in approach.
7. Registry credentials. The host's container configuration invoked a gcloud credential helper even for
   public Docker Hub images. The sandbox driver MUST pull images with an isolated, empty auth
   configuration, so that host credentials never reach image pulls.

If (1) fails, the fallback is a plain Podman sandbox driver behind the same interface.

## 17. Prior art

| Project | What we take |
| --- | --- |
| Anthropic, long-running agent harnesses | initializer vs coding sessions, progress files, JSON feature lists, browser verification, separate evaluators |
| OpenAI, harness engineering | short AGENTS.md as a map, mechanical enforcement, cleanup work against entropy |
| StrongDM software factory | hidden scenario tests, digital-twin services |
| Stripe blueprints | deterministic steps vs agent steps, capped CI rounds then a human |
| Gas Town (Go) | closest relative: an orchestrator over coding-agent CLIs; fan-out caps |
| MetaGPT, ChatDev | role pipelines and their known weaknesses; published metrics |
| Spec Kit | artifact layout (`spec.md`, `plan.md`, `tasks.md`) |
| Superpowers | fresh session per task, two-stage review, TDD, verification before completion |
| container-use | candidate future sandbox driver |
| OpenHands | candidate future agent adapter |
| marola (MIP-0063, 0070, 0076, 0084, 0085) | umbrella and polyrepo, pointer discipline, issue standard and DoR, routing bundles and index family, shrink guard |
| super-board | the merge gate (lock, update, re-check, merge pinned to the reviewed commit); typed review findings |
| Gas Town Refinery | bisecting merge queue (with parallel agents) |
| Harbor / Terminal-Bench 2 | benchmark task layout, isolated grading |
| graphify, codebase-memory-mcp | `extracted` vs `inferred` edges; cross-service wiring for impact |
| openai/codex | `app-server` headless protocol; sandbox and exec-policy design to study |

The full curated source list is [`docs/5-research/curation.md`](../../5-research/curation.md).

**Licence rule:** we read these projects. We MUST NOT copy their code unless the licence allows it.
Copyleft (AGPL, GPL), source-available (BSL, SSPL, FSL, ELv2, Commons Clause) and unlicensed repos are
read-only for us. For example, copying even a helper from an AGPL project would oblige anyone hosting
Yggdrasil to publish their source. That would make the factory unusable for most companies.

## 18. Decision log

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| Orchestrator approach | own orchestrator | LangGraph.js; Claude Code native features |
| Language | Go | TypeScript, Python, Rust, Elixir, Java + Pekko |
| Frameworks | none as core | CrewAI, LangGraph, AutoGen, ADK |
| Spec Kit / Superpowers | borrow now, plug in later | use live; nest as-is |
| Sandbox | devcontainer driver on rootless Podman | plain Podman |
| Topology | recursive umbrella/leaf tree | single workspace folder |
| Autonomy | three configurable modes, hard approval points | fixed mode |
| Visualisation | event stream + status view; TUI next | TUI or OTel in v0 |
| Web product stack | React/Vite + Go API | Next.js full-stack; Next.js + Go; TanStack Start; SvelteKit; Rails/Laravel; Supabase |
| Hosting target | Vercel + Neon + R2 | VPS + SQLite + R2; Cloud Run + Neon + R2 |
| Thumbnails | browser-side at upload | imgproxy; Go libvips worker |
| GitHub + identities | iteration 2 | in v0 |
| Factory repo layout | umbrella from day one | one repo first |
| Names | Norse set (Yggdrasil, Odin, Gleipnir, Jormungandr, Gungnir) | Greek set |
| Journey records | journal of challenges, solutions and measured results from v0; posting later | start records when promotion begins |
| Merge safety | merge gate on every merge and pointer move | merge when checks were green once |
| Review feedback | typed findings with stable ids and proof | free-text reviewer comments |
| Benchmark format | Harbor-compatible tasks, isolated grader container | own format only |
| Agent integration | native headless protocols; codex and ACP adapters next | terminal screen-scraping |
| Process | tool-agnostic SDD: design doc (human) → spec (auto unless it deviates) → plan/build (auto except step-by-step); tiers 1–3 | tool-specific process; one approval level for everything |
| Simplicity | Ponytail as an explicit, vendored reuse/simplicity reviewer, benchmarked | rely on auto-triggered skills |
| Self-hosting | milestone right after v0, never building in place | part of v0; unscheduled |
| Docs | one template for factory and products, Zensical renderer | separate templates; Material for MkDocs (maintenance mode) |
| Writing styles | 14 style ids per section (incl. `prompt`), skills loaded explicitly, Vale checks, humanizer only for human-published text | one style everywhere; skills only |
| Skills | all vendored with `skills.lock`, public upstreams with redistributable licences | rely on host-installed skills |
| Skill library | its own module, Havamal, from v0; own skills ship only with evals | vendored skills inside Gleipnir |
| Contract-change stops (2026-10-12) | only `extracted` or `oasdiff` evidence triggers `pointer-contract`; acceptance tests on every pointer move catch the rest; a changed YAML or JSON file and a symlink under a listed contract's folder escalate (2026-10-21) | `inferred` edges also stop (alarm fatigue) |
| Own-skill evals (2026-10-12) | an eval MUST show a measurable gain before a skill ships | eval required, result informational |
| Dependency rollout (2026-10-12) | a bump that fails the canary suite MUST NOT roll out | canary runs without a pass requirement |
| Data between blocks (2026-10-24, B-176) | typed contracts: a versioned JSON Schema in Gungnir with a Go type; one typed output per node, checked when the graph loads; Markdown only as a view; instructions stay prose | Markdown parsed by Odin; protobuf; an untyped output kind for legacy nodes |
| Output channel (2026-10-24) | `ygg-submit`, a stdio MCP server inside the sandbox, read from the session's stream and validated again by Odin; one repair round; the strict whole answer for an adapter without it | the last JSON document in prose (retired); a result file the session writes; a server on the host |
| Check results (2026-10-24) | `ygg.check/v1`, converted from the tools' machine output by tested factory code; the exit code stays the truth | each script writes its own result; the log text only |
| Experiment record (2026-10-24) | `record.json` for every run, written at its end and before the retrospective; a `retro` node after the grade, with a judge held fixed (Claude Code, Opus); the operator's 0 to 10 judgement; no retrospective for a run that fails before it (ruling R59) | the metrics only; a comparison view first; a retro node that always runs |
| Runs before typed boundaries (2026-10-24, ruling R49) | readable by every read-only command; `ygg resume` refuses them | migrate their state; read them only with the old binary |
| One set of instructions per run (2026-10-24, rulings R55, R56) | the sha256 of each prompt and skill recorded at run start, or at its first read for a realm's prompt or a skill loaded later (B-187); a session whose prompt changed since fails | hash the files when the record is written; allow a prompt fix mid-run |
| Grade without a grader (2026-10-25, the founder; rulings R63, R65) | the grade node is skipped and logged when `factory.yaml` has no `grader`, and the run goes on; the `software` graph's last nodes are the grade, then the retrospective | refuse a factory with no grader; grade in a separate `ygg grade` step |
| Inputs a prompt names (2026-10-25, the founder; rulings R66, R67) | a prompt backticks only its session's declared inputs, checked at run start, at `init` and in `ygg doctor` | check nothing, and learn of a missing input from a blocked session |
| A product's design system (2026-12-05, the founder) | a copy of the company's identity: `.factory/design/` in the project and `design/` in each UI leaf, hashed in the ledger; a versioned dependency is later work (B-224) | the leaf's copy only; a submodule of the company's repository in the leaf; only the generated theme committed |
| Which runs need a design input (2026-12-05, the founder) | the graph pack declares it, so the run is refused at start; a realm's pack marks its UI leaf | the realm only, refused after the spec names the leaves |
| The UI gate's page (2026-12-05, the founder) | a local server that saves the choices as a decisions file | static files and a downloaded file; a hosted private preview (B-202) |
| Frontend architecture (2026-12-05, the founder) | the default for every frontend a Midgard realm creates: the API behind the web app stays, decoupled from the UI code by a screen type, a hook and a view; only this pattern is built, in one `screen-model` folder of `midgard-react`; server-driven UI is out of scope | a choice of patterns now; server-driven UI |
| The rules for what the screen model's check cannot show (2026-12-05, the founder) | in the leaf's protected `screen-model.md`, which Voluspa's prompts only point at | the text in Voluspa's prompts |
| A view's packages (2026-12-05, the founder) | an allow list, which fails closed | a block list |
| The boundary check in a product's CI (2026-12-05, the founder) | the product's required check `test` runs it too, from a copy in the template | the factory's check ladder only |
| Earlier UI designs (2026-12-05, the founder) | `ui-design` reads all approved publications, merged, maybe not built; a changed recipe is shown at the UI gate and does not stop the run; the sight of `design`, `spec` and `plan` into an existing product is a change of its own, after the proof run (B-225) | each design repeats the whole product; only designs of runs that passed; stop on a changed recipe |
| Reviewer screenshots (2026-12-05, the founder) | built before the proof run UI-T10: the design records each screen's address, a step photographs it in both modes against fake data, and the spec-compliance and quality reviewers get the pictures, attached to the session's first message | after the proof run; the reviewer reads the files itself; reviewers compare from the code only |
| What is photographed (2026-12-05, the founder) | phone, tablet and desktop widths (390, 820 and 1280 pixels); the success state, and a failure state only where the specification names that failure as part of the product; a redirected screen is pictured where it led, said in the caption; how to photograph signed-in screens is worked out before UI-T10 and brought to the founder (RS-T17) | every failure, empty and loading state |
| A missing component (2026-12-05, the founder) | the implementer reports itself blocked, and the approved UI design does not change in the run | a route back to `ui-design`; the implementer adds a recipe to `ui.md` |
| The model of the screen reviewers (2026-12-05, the founder) | one that reads images, and the run is refused otherwise; the founder is open to newer models: `openrouter/qwen/qwen4-35b-a3b` for UI-T10 if it runs under the pinned OpenCode and names a planted difference (RS-T01), else `openrouter/qwen/qwen3.8-27b`, and the founder is told why; images for local models are later work (B-227) | a text-only reviewer; images for local models in the same change |
| The screen model's check and `package.json` (2026-12-06, the founder) | it also reads the `name` field, and only that, of the `package.json` files beside and above a script, and refuses a leaf that imports itself by its own package name; the delta had not foreseen it | read no `package.json` at all, and let an import by the leaf's own name, which `exports` can point at any file, pass the import table |
| The UI design per screen (2026-12-06, the founder) | an outline, the recipes and one `ui-screen` session for each screen, joined by Odin; two planning sessions; `parallel: 1` in the shipped graph; a rejection at the UI gate redoes everything from the outline; a `designer` role for the screens' reasoning cap; the proof run waits for the dry run of this stage | one session writing the file in pieces; one session for each screen with no outline; one planning session; a rejection that redoes only the named screens |
| Layout for the UI design (2026-12-07, the founder; Q1, Q2) | four layout classes in the design system's reference stylesheet, made of the company's spacing tokens, and the same classes in the web realm's template; one set for every company | layout in Odin's page only, which the built product would not have; layout as a choice in the playground |
| The design review (2026-12-07, the founder; Q3 to Q6, T3) | our own typed stage, `ui-review`, that borrows the ideas of an outside reviewer prompt, which the change's proposal credits; it is built after one run without it (UI-Q08), which the founder looks at; a new role, `design-reviewer`; a screen that still holds when its reviews are used up goes on to the UI gate with its open findings shown; the re-asked screen session gets words, not pictures; the review sees one picture in dark mode, and its prompt holds the rules that the trial's reviewers had to guess | the outside file as the reviewer's prompt; no review session; a stop of the run for a person at the last hold; the pictures of its last answer for the re-asked session (B-237); the existing `reviewer` role |
| The rendered check (2026-12-07, the founder; R1, R2, R3) | a fault that lives only in a shell goes back to the outline's session, and Odin draws each shell alone before any screen session; a screen that fails only the measured check on its last attempt is kept, and the UI gate shows its open findings; a shell that still fails only the measured check on the outline's second answer is kept the same way; the rules are Odin's and a realm offers only the command that draws (`leaf.renders`); a fanout switches the check off with `render: skip` | every fault of a page as a reason for its screen's session; a stop of the run at the last failed attempt; the rules in each realm; a silent skip when a realm names no command |
| The shell, the logo and the moments of a screen (2026-12-07, the founder; T1, T2) | Odin writes the shell, from the outline, and the logo of the mode; a page shows one moment, and another moment is a state with its own page | each screen session writes its own navigation and names one logo file for both modes; another moment as a section below the screen |
| The proof run and the baseline run (2026-12-07, the founder; Q7, Q8) | UI-T10 waits for UI-Q11: a paid dry run that reaches the UI gate, and the founder says the screens are worth reviewing one by one; run `20261207-000919-168588` stays stopped at the UI gate as the baseline, not approved and not rejected | the proof run after UI-D10, whose design was not worth a review screen by screen; a rejection of that run, which spends |
| A task against its leaf's rules (2026-12-08, the founder; Q1) | the leaf's `AGENTS.md` wins: the implementer follows it and names the disagreement, the spec-compliance reviewer judges by it and writes a note, not a finding; a person's ruling at a task's gate or at its loop that gave up reaches the reviewers too | a stop for a person at each disagreement; the task's words win |
| How the authors learn the realms' rules (2026-12-08, the founder; Q2) | the input `realm_rules`, which Odin fills from the realms' own files for `spec` and `plan` | a check after the plan only, which finds a contradiction and cannot prevent one; realm facts copied into the prompts by hand |
| An unattended run at a given-up task (2026-12-08, the founder; Q3) | it stops only when the config says `gates: { escalation: stop }`; the default blocks the task and goes on | a rule that stops by itself (the first task of a leaf, a share of the plan blocked) |
| Taking up a given-up task (2026-12-08, the founder; Q4, Q5) | a new verb, `ygg retry <run> <task>`, with a reason for the implementer and the reviewers; a new attempt from the leaf's `main`; a realm that changed is still refused, and such a run needs a new run (B-260) | `ygg reject` on a blocked task; going on with the given-up work as it is; a retry on a changed realm |
| The reviewers of an attempt (2026-12-08, the founder; review loop Q1) | every reviewer looks at each attempt that passes its checks, one after another | the round ends at the first reviewer that blocks; all three only at the first such attempt; attempts counted for each reviewer |
| A reviewer's later look (2026-12-08, the founder; review loop Q2, Q3) | Odin bounds it: a finding first raised on a later look blocks only as a blocker or within three lines of a line that changed since; dead code whose removal changes no behaviour is minor | only words in the prompts; no bound; every "should fix" of the simplicity review as major |
| A contract change in the approved spec (2026-12-08, the founder; review loop Q4) | the operations a move adds are those of the landed task's contract text, none is removed and oasdiff reports no breaking change: the `pointer-contract` gate then passes by itself, and its file lists them | a stop at each task that adds its own contract; a comparison with the spec, whose interfaces are prose |
| A check with no service (2026-12-08, the founder; review loop Q5) | a failure kind `service`; Odin runs the check once more, then the loop stops with `check-unavailable`, no attempt used, no approval offered | the failures as findings for the implementer |
| A person's reason in a loop (2026-12-08, the founder; review loop Q6, Q8) | it stays until the loop passes and says before which attempt it was given; a rejection may overrule a reviewer's finding by its id, never a check's | one attempt only; the reviewer closes the finding as fixed after it read the ruling |
| A task's texts (2026-12-08, the founder; review loop Q7) | the leaf's `AGENTS.md`, then the task's contract text, then its words; a disagreement is a note, not a finding | a stop for a person at each disagreement |
| A commit's checks run once (2026-12-11, the founder; checks-run-once Q1 to Q4; backlog B-380) | a node's `recheck: changed` keeps the loop's passed checks for the same commit, `main` and inputs, for 24 hours; otherwise it runs them all; the pointer move always runs the acceptance tests; `always` is the default; a new graph, `software-checks-once`, says `changed`, so it can be run beside `software`, which keeps `always`; the `node_finished` line's note says the checks were not run again; no engine switch | every gate runs every check again; Odin's rule for every graph; only the missing checks run; `changed` in the existing graphs; a new ledger event; an engine switch |
| A binding contract and scenarios (2026-12-11, the founder: every recommended answer of Q1 to Q9; backlog B-336) | a new graph, `software-scenarios`, a copy of `software` (Q1): the whole OpenAPI contract before any code, binding; Gherkin scenarios run by playwright-bdd against the whole product, each due from the loop of the last task that names it (Q5); one finding per scenario | the contract grows task by task; implementer-written journeys; Karate or Robot Framework; a gate before the grade only; a copy of `software-checks-once` |
| The scenarios gate and a disputed contract (2026-12-11, the founder; binding contract Q2, Q6) | a soft approval point `scenarios` before the plan, whose page shows the contract beside the scenarios; a task that finds the contract wrong stops for a person, whose ruling runs the contract and scenarios stages again; unattended, the task is given up as `contract-disputed` | no stop, the scenarios on the plan gate's page; a gate `contract` of its own; an agent that rules |
| A contract dispute and the scenarios point as a guardrail (2026-12-12, the founder) | `contract-disputed` is its own escalation reason, given by a `blocked` answer with `contract: true`; the override `gates: { escalation: stop }` applies to it as to any escalation; adding the `scenarios` point is a `guardrail-change`, approved with the change, and its pull request says so | the dispute as `implementer-blocked` told apart by its text; a contract dispute that never stops an unattended run; the new point exempt from `guardrail-change` because it only tightens |
| The scenarios' form and place (2026-12-11, the founder; binding contract Q3, Q4, Q7, Q8) | the scenarios step writes the setup in Gherkin with the factory's generic API steps; the scenarios live in the project's `docs/scenarios/`, never in a leaf; they run on `midgard-react`'s acceptance image; `@api` scenarios and setup lines call the API directly, browser steps go through the web port | TypeScript setup steps for each product; the web leaf's `e2e/`, protected by a list; a new image in `niflheim-local`; everything through the web port |
| Who builds the process library's parts of B-336 (2026-12-11, the founder; binding contract Q9) | this change's builders build the steps, the loop, the schemas and the graph; the process-library session reviews each pull request before it merges, and none is armed for auto-merge before that review | the process-library session builds them |
| How the change graph uses `implement` (2026-12-12, the founder) | a use may unbind an input (`bind: {ui-design: null}`); Odin says "None" | copies of the loop and two reviewers, with drift tests |
| The change graph's starting state (2026-12-12, the founder) | recorded in the task's `task.toml`, not enforced, no backlog item | Odin refuses another base; no record |
| The change graph plan's scope (2026-12-12, the founder) | design steps 2 to 8; the release, the paid run and the report wait for the founder's yes | steps 2 to 6 and the smoke only |
| Where the change graph's requirements live (2026-12-12, the founder) | its spec, beside the plan, in one pull request | the plan alone |
| `conformance` with a proposal (change graph design §14) | the existing `bind: {design: proposal}`; no `change-conformance` | a copy of the step |
| The publish layout's form (change graph design §6.5) | a field `layout: change` beside `to: docs` | `to: change`, which today means a folder |
| The project copy's size cap (change graph design §14) | 64 MiB and 10,000 files | none |
| `generated:` and `pointer-contract` in the change graph (change graph design §6.7) | neither, in this graph | the software graph's |
| A Go-only product's acceptance (2026-12-17, the founder; B-478) | `helheim-go` gets an `accept` check and an acceptance stack; the `software` graphs serve `nidavellir-go`; the refusal in `CheckAcceptance` stays; a product with an API and a web leaf repeats the contract probe | the graph accepts a project whose leaves have no `accept`; an `accept` that skips itself when a web leaf exists |

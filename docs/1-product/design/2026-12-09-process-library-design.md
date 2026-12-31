---
title: Process library design doc
status: proposed
date: 2026-12-09
related: [../roadmap.md, 2026-10-11-yggdrasil-v0-design.md, 2026-12-08-graph-editor-design.md, 2026-12-09-graph-editor-watch-design.md, ../../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md, ../../2-engineering/backlog.md]
style: direction
---

# Process library design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Opus 5.5), from a brainstorming session held 2026-12-09 |
| **Within** | the v0 design. A foundation laid before self-hosting stage 1 (roadmap step 4), which builds on it (§13) |
| **Engineering specs** | one spec, then a plan in slices (§11) |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

Each choice below is marked. **Decided** is the founder's, said in the session. **Proposed** is the author's call,
with its reason. A proposal marked "played back" was described to the founder in the session, who did not object;
it still stands for review with this document.

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** A graph may say which agent and model do a step. Where it says nothing, the operator's `roles` decide, as
> this design has it. The operator can change what a graph says with `replace.<graph>.<role>` in `factory.yaml`. A
> graph never says where a model is served.

## 1. Summary

A graph is a process for building software, and different kinds of software need different processes. An operator
should be able to mix and match the parts of a process, keep the ones that work, and compare one process with
another on the same kind of software.

This design makes four levels of parts, each a unit with a name and a version:

```text
skill  knowledge loaded into a prompt                                   Havamal
step   one agent session: prompt, inputs, output contract, role         Jormungandr
loop   an implementer step, the realm's checks, reviewer steps, attempts Jormungandr
graph  the process: steps, loops, gates, publishing, foreach;           Voluspa
       a graph can include another graph as a block
```

A part declares which of its values may be set from outside: its **parameters**. Everything else in it is fixed by
its author. A graph, a project and a run can set those parameters. A project pins **libraries**, each a git repo at
a commit, not one graph. Before a run starts, Gungnir **resolves** the graph: it reads every part from the pinned
libraries, expands the includes, applies the parameters, checks the rules, and hands Odin the flat graph it runs
today, with a **fingerprint** of the process the run follows.

The `software` graph is rewritten as parts, and its runs must not change.

## 2. Why

- **A graph is a process, and one process does not fit every kind of software (Decided).** The founder's example:
  the design and UI stages of `software` are not needed for command-line tooling. The self-hosting work of
  2026-12-09 needs a second process, a `change` graph for an existing Go tool, and today that means copying the
  task loop, the planner and the retro out of `software`.
- **The founder will experiment (Decided).** "I expect to experiment with different agents, models, harness,
  loops and roles over time, benchmarking and evaluating different processes to build similar software." The
  founder does not expect one best implement loop: "I don't think operators would agree on a best one … I also
  don't think there's a silver bullet." Modularity and reuse matter, and so does customisation.
- **A shared library of graphs will build up over time (Decided).** A realm has a default graph, but operators mix
  and match at each level: skills, loops and graphs.
- **Today only some levels can be reused.** Skills are shared by name from Havamal. Roles (agent and model) are
  swapped in `factory.yaml`. A graph is one file, a loop is written inline in it, and a variant is a copy of the
  whole folder (the graph editor's "new graph from one that exists"). A project pins one graph and refuses any
  other.
- **The rebuild of 2026-12-09 shows loops vary.** In the paid rebuild (run `20261209-014714-8f75c8`, notes in
  `~/ygg-it/ui-rebuild-20261209-014602-run/CONTEXT-problems-and-fixes.md`), the loop's behaviour changed twice in
  one night, each time for every run: one more attempt when the reviewers first look at the last one (B-310,
  jormungandr#19), and a new input carrying the API's contract into the web loop (change `contract-input`). The
  reviewers also pulled against each other (simplicity against quality at T016), and a reviewer model that won the
  local benchmark lost on a real review. Each is a process choice that could have been an experiment, compared by
  runs, instead of a global change.
- **The foundation comes first (Decided).** The founder chose to design this before self-hosting stage 1, over
  copying the loop now and designing the library after: "getting the foundation right is the best move at this
  point".

## 3. Goals, non-goals and anti-goals

### 3.1 Goals

1. Four levels of parts, skill, step, loop and graph, each with a name and a version, each level's first-party
   parts in its own component (§5).
2. A graph uses steps, loops and other graphs by reference. A loop uses steps. A step uses skills.
3. A part declares its parameters; everything else in it is fixed. A graph, a project and a run can set a declared
   parameter (§7).
4. A project pins libraries, and any graph in a pinned library can run on it. A library reaches a project only
   through an explicit pin move (§8).
5. Every run records the process it followed as one fingerprint, so two runs can be compared by process (§9.3).
6. A realm names its default graphs, and a graph names the realms it serves (§10).
7. The graph editor and the watch page draw an included part as a block that opens, and keep every feature they
   have today (§11).
8. `software` is rewritten as parts, with its UI design as an included graph, and its runs do not change (§12).

### 3.2 Non-goals

- **A community library.** Anyone publishing parts, and operators pulling them by name, is a later add-on with its
  own trust design (Decided). A part from a stranger carries prompts that become instructions inside the sandbox:
  the same risk the spec's rule on third-party skills guards against (spec §14).
- **Fetching libraries from a remote.** A library is a folder on this machine that holds a git repo. Getting it
  there is a `git clone`, as for realms today.
- **Composition inside the engine.** Odin keeps running a flat graph (approach A, §6). Real nesting in the ledger is
  a later choice (approach B), which this design does not rule out.
- **The `change` graph and the `nidavellir-go` realm.** They are self-hosting stage 1's, built on this (§13).
- **The benchmark kit (Mimir).** This design makes processes comparable; running the comparisons is Mimir's.
- **New node kinds,** and any change to what a gate, a loop or a foreach does when it runs.
- **Harness and contracts as parts an operator writes.** Gleipnir (harness) and Gungnir (contracts) are levels of
  the factory, but their parts are code, chosen through roles in `factory.yaml` and through output contracts, as
  today.

### 3.3 Anti-goals

The work has failed, even if it runs, when any of these is true:

- A guardrail can be changed through a parameter: an approval point, a check ladder, a sandbox setting or a hard
  stop. Or a parameter swaps in a part that holds fewer approval points than the one it replaces.
- Two runs that followed different processes have the same fingerprint, or two runs of the same process have
  different ones.
- The rewritten `software` gives any agent session a different instruction, or makes any gate, loop or check behave
  differently.
- A change to a library reaches a project, or a run in flight, without a pin move.
- Two libraries reference each other, so that a pin of one is only valid with some pins of the other.
- The graph editor or the watch page loses a feature it has today.
- The resolver's rules exist twice, so that the editor accepts what `ygg run` refuses, or the reverse.

## 4. Context and constraints

- **A graph today** is a pack: a folder with `pack.yaml`, `graph.yaml` and the `prompts/` it names
  (`voluspa/software/`). Nodes run in order; a `foreach` or a `fanout` holds a body, a `loop` holds reviewers. Seven
  kinds of reference join them (`back_to`, `reruns`, `reviews`, `from`, `deviation_from`, `over`, `input`).
- **Typed boundaries (schema 2).** Every agent, loop and reviewer declares the inputs its prompt is built from and
  the one contract it returns. This is the seam a reusable part plugs into.
- **Node ids** match `^[a-z][a-z0-9-]*$` (`gungnir/schema/graph.schema.json`). The ledger, the run state, the views
  and `odin/internal/runmap` key on them.
- **Where things are found.** `factory.yaml` names `graphs.dir` (graph packs), `realms.dir` (realm leaves) and
  `skills.private_dir` (an operator's own skills). Havamal's skills reach `ygg` through its Go module, with a
  `skills.lock` for the vendored ones.
- **Pins.** The first run of a project writes `graph:` and `graph_version:` into `umbrella.yaml`; a later run of
  another graph, or another version, is refused. Every leaf pins its realm and the realm's version. `run.json`
  records the pack's folder and hash, and a resume refuses a pack that changed. A pack inside a git work tree is
  read as its last commit (`odin/internal/realm/committed.go`).
- **What a run records.** `run.json` holds the sha256 of every prompt and skill the run loads (spec §4.1);
  `record.json` (`ygg.run-record/v1`) holds the setup, roles and hashes, so two runs can be compared (spec §10.2).
- **Realms** hold a leaf's recipe: the template, the implementer prompt and the check ladder. A loop takes them
  from the task's leaf (`realm: leaf`). A graph's agent node may run only when a UI realm is named
  (`when: ui-realm`), and a pack may demand a design input (`design_input: true`).
- **Hard approval points** cannot be overridden by config; a config that tries is rejected at startup (spec §7.2).
- **Odin's rule:** interfaces live in Gungnir, never in Odin.
- **The graph editor** writes `graph.yaml` back without touching lines the operator did not change, and holds no
  rule of its own: Gungnir's parser and Odin's `Prepare` judge every graph. **The watch page** places each ledger
  name on the map through `runmap`, including names the engine makes (a task's copy of a loop, a fanout's item).

## 5. The levels and their homes

**Decided 2026-12-09:** the levels are skill, step, loop and graph, and a graph may include another graph. The
founder: "I can see how some predefined design, spec or plan graphs might be reused on multiple graphs."

**Decided 2026-12-09:** each level's first-party parts live in the component that owns the level, as the founder had
first seen the components:

| Level | Home | Holds |
| --- | --- | --- |
| contracts | Gungnir | the schema of every part, the resolver, and the output contracts (`ygg.plan/v1`, …) |
| harness | Gleipnir | the agent adapters and the sandbox; `factory.yaml` roles bind to them |
| skills | Havamal | skills, as today |
| steps | Jormungandr | step definitions |
| loops | Jormungandr | loop definitions, beside the loop engine |
| graphs | Voluspa | graphs, including the ones other graphs include |

**Decided 2026-12-09:** steps live in Jormungandr, not Voluspa. The reason is the direction of references. A graph
uses loops and steps, and a loop uses steps. With steps in Voluspa, Voluspa's graphs would reference Jormungandr's
loops and Jormungandr's loops would reference Voluspa's reviewer steps: a cycle, in which a pin of one library is
only valid with some pins of the other. With steps in Jormungandr every reference points one way:

```text
Voluspa (graphs) → Jormungandr (loops, steps) → Havamal (skills) → Gungnir (contracts)
```

Splitting steps by use (reviewers with loops, stages with graphs) was set aside: a step written as a stage could not
serve as a reviewer, and `conformance` is already both. The cost is moving the prompts of `voluspa/software/prompts/`
and stretching the serpent's myth to single sessions.

**Proposed:** the levels are ordered, and a part may reference only its own level or a lower one: a graph references
graphs, loops, steps and skills; a loop references steps and skills; a step references skills. The resolver refuses
any other reference, and refuses a cycle of includes. Within one level an include must not cycle either. This keeps
the one-way direction for an operator's own libraries too, whatever levels they hold.

## 6. How it is built: the approaches

**Decided 2026-12-09:** approach A.

- **A. Resolve, then run.** Gungnir resolves a graph from the pinned libraries into today's flat schema-2 graph, with
  a source map and a fingerprint. Odin runs the flat graph as it does now. The engine, the ledger, resume and the run
  views barely change, and the proof that `software` is unchanged is direct: resolve the rewrite and compare.
  Against it: a running run sees a flat graph, nesting shows only in the node ids, and the editor and the watch page
  need the source map to place a resolved node in its block. The founder asked whether the editor or the viewer
  would lose anything; they do not. A graph with no references resolves to itself, and `runmap` already translates
  ledger names the engine makes; the source map is one more translation of the same kind.
- **B. Native composition in Odin.** The engine runs includes by reference, with a call stack, and the ledger
  records the nesting. The structure is real all the way through, but it reworks the engine, the ledger schema,
  resume and every view, risks a regression in every run, and is harder to prove unchanged.
- **C. A general templating tool** (CUE or Jsonnet). No new engine code, but "the author decides what may vary" and
  "a guardrail is never a parameter" would live in a tool Gungnir does not own, the editor could not edit through
  it, and operators would learn another language.

Earlier in the session three smaller ways were weighed for stage 1 alone: a graph per process with the loop copied,
one graph per kind of work with stages switched on by realm, and fragments. The founder chose to design the whole
library first (§2).

## 7. Parts and parameters

### 7.1 A part

**Proposed:** a part is a folder in a library, under the folder of its level, with a manifest and the files it names:

```text
jormungandr/steps/plan/step.yaml       + prompt.md
jormungandr/loops/implement/loop.yaml
voluspa/graphs/software/graph.yaml
voluspa/graphs/ui-design/graph.yaml
```

Every manifest has `name`, `version` and `params`. What else it holds is what the same thing holds inline today:

- **A step** is what an agent node or a reviewer is now: its prompt, role, inputs, output contract, skills and
  limits (`max_turns`, `max_tokens`, `timeout`), and `scratch`, `read_only` or `when` where they apply.
- **A loop** is what a `loop` node is now: its implementer (from the leaf's realm, `realm: leaf`, or a step), its
  reviewer steps in order, its attempts, and the inputs and output of its implementer. The check ladder is the
  realm's and is never part of the loop.
  **Proposed:** some of a loop's behaviour is engine code, not structure: B-310's extra attempt when the reviewers
  first look at the last attempt is a rule in Jormungandr's `loop.go`. A loop part can expose such a rule as a
  parameter only where the engine offers a switch for it, and Jormungandr lists the switches it offers. A new rule
  of that kind should arrive with its switch, so it can be compared by runs before it becomes a default.
- **A graph** is what `graph.yaml` is now, and a node may also be a reference: `step:`, `loop:` or `graph:` with a
  part's name, and `with:` for its parameters. A node written inline stays allowed, so today's graphs stay valid
  as they are.

An illustration (the syntax is the spec's to settle):

```yaml
# jormungandr/loops/implement/loop.yaml
name: implement
version: 1.0.0
params:
  attempts:  { type: count, default: 3, min: 1, max: 6 }
  reviewers: { type: steps, default: [jormungandr/reviewer-spec, jormungandr/reviewer-simplicity, jormungandr/reviewer-quality] }

# in voluspa/graphs/software/graph.yaml
  - id: tasks
    kind: foreach
    over: tasks
    nodes:
      - id: implement
        loop: jormungandr/implement
        with: { attempts: 5 }
```

### 7.2 An included graph

**Proposed:** an included graph declares its boundary: the **inputs** it reads from the graph around it (such as
`brief`, `decisions` or `spec`) and the **outputs** it gives back, each a node output exported under a name. A
reference that crosses the boundary goes through those names only. The other references (`back_to`, `reruns`,
`reviews`, `from`, `deviation_from`, `over`) stay inside the part that holds them. This is schema 2's typed
boundary, applied one level up: what a block needs and returns can be read without opening it.

If `software` cannot be written under this rule (a gate, say, whose `reruns` must reach a node in another block),
that is a finding for the founder, not a reason to loosen the rule quietly.

### 7.3 Parameters

**Decided 2026-12-09:** a part declares which of its values may be set from outside, and everything else in it is
fixed. Declared parameters were chosen over forking every variant and over overriding any field at the point of
use. The founder: "parameters can be defined statically if they aren't meant to be changed. whoever is creating the
loop and the graph will need to understand what defines it". A generic `implement` loop exposes its attempts and
its reviewers; an `opinionated-implementer` fixes its reviewers and exposes little or nothing.

**Decided 2026-12-09:** a graph, a project and a run can all set a declared parameter.

**Decided 2026-12-09 (after the builder check): a graph is an author too.** A graph's `with:` fixes the value it
sets on a part it includes. A graph keeps a value open only by declaring it as one of its own parameters, which
names the parameter of the part it feeds; the same holds for a graph included in another. So the parameters a run
or a project can set are the parameters of the graph it runs, and nothing deeper. A generic `software` exposes the
usual knobs (the implement loop's attempts and reviewers); an opinionated graph exposes few or none. Reaching any
parameter at any depth (`--set tasks.implement.attempts=2` over a graph's `with:`) was set aside: a graph would be
opinionated only until someone set a path.

**Decided 2026-12-09 (after the builder check): the project layer is `factory.yaml`, keyed by graph**, for example
`params: { voluspa/software: { attempts: 4 } }`. `factory.yaml` sits in the operator's folder and is shared by
every project run from it, so in practice it is the operator's layer. A per-project file written by the operator
was set aside: it would make an exception to Odin being the only writer of the project umbrella.

The order, for a parameter of the graph being run: the run (`ygg run --set …`), then `factory.yaml`, then the
graph's default. Inside the graph, each part's value is what its including graph fixed or passed down, else the
part's default. A value that sets an undeclared parameter, or sets one out of its bounds, is refused before any
session starts, with the part, the parameter and the layer named.

**Proposed:** the kinds of parameter are few: a count, a duration, a token limit, a role name, a part reference and
a list of part references. A graph's own parameter is addressed by its name (`attempts`), and a graph's declaration
names the part parameter it feeds by the path of node ids inside the graph (`tasks.implement.attempts`); the spec
settles the syntax.

### 7.4 Guardrails are never parameters

**Proposed (played back):** no part can declare a guardrail as a parameter, and the schema refuses a part that
tries. Out of reach of any parameter are: whether an approval point exists, its gate and its kind; a realm's check
ladder; sandbox settings; the hard stops. This is spec §7.2's rule (a config cannot override a hard approval point)
carried down to parts.

**Proposed:** a parameter that takes a part reference may name only a part whose approval points include every
approval point of the parameter's default. Swapping one included graph for another cannot then drop a gate. The
resolver checks it on the resolved graph, so it also holds through includes of includes.

## 8. Libraries and pins

**Decided 2026-12-09:** a library is a git repo the operator pins. Voluspa is one. An operator adds their own, or
ones they trust. A community library, if one is ever needed, comes later as support for add-ons.

**Proposed (played back):**

- A library has a manifest (`library.yaml`) with its name and the levels it holds. The first-party libraries hold
  one level each, as §5 places them. An operator's library may hold several levels; §5's ordering rule still holds
  between its parts.
- `factory.yaml` names where each library's folder is, as `graphs.dir` and `realms.dir` do now.
- A project pins each library it uses at a commit, in `umbrella.yaml`. This replaces the pin of one graph:
  any graph of a pinned library can run on the project, so one project can be built with `software` and later
  changed with another graph.
- A part names another as `<library>/<name>`. Its version is the commit its library is pinned at; the `version`
  line of a manifest is for people and goes into the fingerprint.
- A run reads each library at its pinned commit from the folder's git, not from the working tree, so the folder can
  move on while a project stays pinned. The first run of a project writes its pins, as it writes the graph pin now.
  Moving a pin is an explicit operator command, logged. A run in flight, or a resumed one, keeps the commits it
  started with, as for realms today.
- To compare two versions of a part, two projects pin two commits.

**Proposed:** Havamal joins the same model: skills are read from the Havamal library at the project's pin, and its
`skills.lock` keeps governing the vendored third-party skills. `skills.private_dir` becomes an operator's skill
library. The plan may keep today's embedded copy as the default for a first slice, if it says so.

**Proposed:** a project that still pins `graph:` and `graph_version:` is refused with the command that converts the
pin. Nothing is converted silently.

**Proposed (after the builder check): working on a library.** Today `--graph <path>` runs a working folder and pins
nothing. That stays, generalised: a run may name a library's working folder in place of its pin (the spec names
the flag). Such a run writes no pin, and its fingerprint is marked `local` with the folder's state, as `ygg`'s own
version says `local` or `+dirty` for a build that cannot be repeated. A benchmark refuses a `local` fingerprint.
Whether the editor may write a library is a line of the library's entry in `factory.yaml` (the operator's own:
writable; any other: read-only), not whether some project pins it. With no project in view, the editor reads each
library's working folder.

**Proposed (after the builder check): runs in flight when this ships.** Construction mode: a run started before the
change is finished or dropped before the upgrade, and is not resumed by the new `ygg`. The watch page keeps showing
old runs, since their graphs are flat already and need no resolution.

## 9. Resolution

### 9.1 What the resolver does

**Decided 2026-12-09 (approach A); proposed in its details:** the resolver lives in Gungnir. It takes a graph's
reference, the pinned libraries and the parameter layers. It returns:

- the **flat graph**, a schema-2 graph with no references, which Odin runs as it runs a graph today;
- the **source map**: for each resolved node, the chain of parts it came from;
- the **fingerprint** (§9.3).

It refuses, with the part and the rule named: a missing part, a reference against the level order, a cycle, an
undeclared or out-of-bounds parameter, a guardrail parameter, a part reference with fewer approval points, an input
nobody provides, and every check `schema.ParseGraph` makes today, which it runs on the flat graph.

`ygg run`, `ygg doctor`, the graph editor's verdict and the watch page all call this one resolver. No rule of it
exists anywhere else.

### 9.2 Ids

**Proposed:** a resolved node's id carries the ids of the include nodes above it, so it is unique and stable: the
same process always gives the same ids. Today's id pattern has no separator to spare; the spec chooses one the
ledger, the run state and the views accept. Ledger names may change only by that prefix.

**Proposed (after the builder check):** a session sees names in its own part's terms, never resolved ids. Today Odin
heads each input with the producing node's id (`## Input: <id>`, `odin/internal/engine/prompt.go`), the prompts
name their inputs that way ("Your input `ui-outline`"), and a reviewer is told its id (`jormungandr/prompt.go`).
So the flat graph keeps, for each input and each reviewer, the **local name** the part used, beside the resolved
id, and the prompt is built from the local name. This is one small change to the flat schema and to Odin's prompt
assembly, and it is what lets a part be included anywhere with its prompt unchanged: a step's prompt never knows
where it was included.

### 9.3 The fingerprint

**Proposed (played back):** a run's process is what it resolved, not its graph's name. `run.json` records, at run
start:

- each part used: its library, name, `version` line, the library's commit and the hash of its files;
- each parameter: its value and the layer that set it;
- the hash of the flat graph.

These make one fingerprint, which `record.json` carries, so metrics and benchmarks can group runs by process. The
graph's name stays the label people read. Roles, agents and models are the other axis, already in `record.json`'s
setup.

**Proposed (after the builder check): where the process ends.**

- The fingerprint's hash is built from **content**: the hash of each part's files, each parameter's value, and the
  flat graph. A library commit that changes no part the run uses does not change it. The commits, the `version`
  lines and the layer that set each parameter are **recorded beside** the hash, not hashed: `attempts: 5` from a
  graph and from `--set` is the same process.
- Skills are a level of the library, so the hashes of the skills a run loads are inside the fingerprint, whether
  Havamal is read from its pin or still embedded.
- Three things are outside it, each already recorded as its own axis: the realms (implementer prompt, check ladder,
  template; pinned by version per leaf), the roles (agent, model, reasoning), and the factory build, which carries
  the instruction text compiled into `ygg` (`jormungandr.ReviewRequest`, the input preambles of
  `odin/internal/engine/inputs.go`). Two runs are the same experiment when all four agree; the fingerprint answers
  only "same process?".

A resume refuses a run whose libraries, parameters or flat graph would resolve differently, with the difference
named, as it refuses a changed pack now.

## 10. Realms and graphs

**Decided 2026-12-09:** a realm has a default graph. The founder: "a default graph for a specific realm makes
sense", and a graph's process depends on the kind of software.

**Proposed (played back):**

- A realm's pack names its default graphs: one for a new product and one for a change. `ygg run` with no `--graph`
  uses the default of the project's realms when they all agree, and asks for `--graph` when they do not.
- **Proposed (after the builder check):** a project's realms are known only once it has leaves; a new product's are
  chosen by its spec. So the realm's default applies to a project that has leaves. A run on a project with none
  needs `--graph`, or a default graph named in `factory.yaml`. The realm's "new product" default is then what
  `ygg` suggests when it asks, not what it picks.
- A graph names the realms it serves. Odin refuses a run whose leaves belong to a realm the graph does not serve,
  with a message that names both. `software` serves `midgard-react` and `helheim-go`.
- **Proposed (after the builder check): where `serves` is enforced.** A new product's leaves are only known after
  its spec (`docs/leaves.yaml`, read at `ready`). So: when the project already has leaves, the check is at start;
  for a new product, the spec and plan authors are given the rules of the served realms only (`realm_rules`, today
  every realm in `realms.dir`; for `software`, which serves both build realms, nothing changes), and `ready` refuses
  a leaves file that names a realm the graph does not serve, sending it back to the plan as any refusal of `ready`
  does.
- **Proposed (after the builder check): names, not pins.** Realms stay outside the library model in this design:
  they are recipes, pinned per leaf by version. A realm's default graph and a graph's `serves` are **names only**
  (`voluspa/software`, `midgard-react`), never versions, so neither pins the other and no version of one is tied to
  a version of the other. The resolver checks the names at the project's pins: a realm's default graph missing at
  the pinned commit is refused with the realm, the graph and the pin named.
- `when: ui-realm` and `design_input` stay as they are. They are how `software` serves both a UI realm and an API
  realm; a graph for tools would simply not hold those stages.

## 11. The graph editor and the watch page

**Proposed (played back):**

- The editor works on the parts as people write them, and draws an included part (a step, a loop, a graph) as a
  block that opens to show the resolved nodes inside.
- A part's parameters show on its block, with the layer each value comes from, and can be set there.
- A part from a pinned library is read-only. To change one, the operator forks it into a library of their own: the
  editor's "new graph from one that exists" becomes "new part from one that exists", for every level. A fork records
  the part and commit it came from.
- The watch page places a resolved node in its block through the source map, beside what `runmap` already
  translates. A block's cost and time are the sums of its nodes.
- Every feature both have today stays (§3.3).

## 12. Moving `software`

**Proposed (played back):** `software` is rewritten as parts:

- its agent stages and reviewers become steps in Jormungandr (design, spec, conformance, plan, reuse-review, the
  three reviewers, the UI stages, retro);
- its task loop becomes the `implement` loop in Jormungandr, with today's attempts and reviewers as defaults;
- its UI design (outline, recipes, screens, the gate, its publication) becomes an included graph in Voluspa;
- the rest of the decomposition (whether `design`, `spec` and `plan` are blocks of their own) is the builder's, under
  §7.2's boundary rule.

**Proposed:** `software` is a moving target: the `contract-input` change (a new input into the web loop) and B-310
are landing as this is written. The rewrite starts from `software` at a named commit of Voluspa and of Jormungandr,
after those land, and the proof compares against that commit.

**Proposed (played back):** the proof that it is unchanged:

- every prompt file a session reads has the same bytes and hash as before;
- resolving the new `software` gives a flat graph equal to today's `graph.yaml`, apart from the id prefixes and the
  local names of §9.2;
- every session's assembled prompt is byte-identical to today's, input headings included (the local names make
  that possible);
- a scripted run (`gleipnir/scripted`) of the old and the new graph gives the same sessions, in the same order,
  with the same inputs, the same gates and the same outcomes.

## 13. What comes after: self-hosting stage 1

This design is laid first; stage 1 then builds on it, with its own design doc. What the session settled for stage 1
before the founder chose the foundation first, recorded here so it is not lost:

- **Decided:** L0 is `ouroboric-dev/ouroboric` (`products/yggdrasil`, `products/asgard`). `yggdrasil` is an L1
  umbrella whose layout is not yet Odin's L1 format: it has no `umbrella.yaml` and no `.factory/`.
- **Decided:** there are no releases yet. **Proposed (played back):** in construction mode the running factory is
  `ygg` built (with `ygg-build.sh`) from the `yggdrasil` commit L0 pins, and a release is a move of that pin. The
  pin is far behind today (5802a01, #82). The run works in a fresh clone, never in a working copy `ygg` was built
  from.
- **Decided:** `odin` is local tooling, not a backend service, so it does not belong in `helheim-go`, whose
  `contract`, `authz` and `integration` checks need an `openapi.yaml`. **Proposed (played back):** a new realm,
  `nidavellir-go` (Nidavellir is the realm of desktop apps and command-line tools), with `static`, `unit` (race),
  `tdd`, `deps`, `security` and `docs`, and no services.
- **Decided:** a run's work reaches a pull request through a tested script in `ouroboric/scripts` that pushes the
  landed work as the pr-bot: a pull request on the leaf and one on the umbrella. The `github` remote of spec §15.1
  waits.
- **Decided:** the `change` graph starts with a change proposal and its gate, mirroring `software`: the proposal is
  its design, the delta and its conformance review its spec, `tasks.md` its plan. It writes the tree's
  `docs/2-engineering/changes/<date>-<slug>/` folder.
- **Found:** `guardrail-change` is named in `gungnir/gate.go` and used nowhere in Odin; the hard stops it would join
  exist (`odin/internal/engine/land.go`). A change that needs a sibling's new code cannot flow inside a run, because
  `odin` takes `gungnir` from the module proxy at a pinned version.
- **Note for stage 1:** the libraries are leaves of `yggdrasil`. A stage 1 run that changes a step or a loop changes
  a library the factory itself runs on; the pins of §8, read at a commit, are what keep that from being building in
  place.

## 14. Success criteria

1. `ygg run --graph software` on the rewritten graph passes §12's proofs.
2. A graph that exposes `attempts` (default 5), a `factory.yaml` that sets it to 4 and `ygg run --set attempts=2`
   each give the run the nearest value; `run.json` records the layer, and the fingerprint's hash is the same
   whichever layer set a given value. A graph that fixes `attempts: 5` on `implement` without exposing it refuses
   `--set attempts=2`, naming the graph.
3. A part that declares a gate, a check ladder or a sandbox setting as a parameter is refused, and so is a part
   reference to a graph with fewer approval points than its default. Each refusal names the part and the rule.
4. Two runs with the same parts, parameters and graph have the same fingerprint; changing a used part's files, a
   parameter's value or the graph changes it; a library commit that touches no used part does not.
5. A library whose folder moved past its pin changes nothing for the project until the pin moves; a resume after a
   pin move is refused with the difference named.
6. A reference from a loop to a graph, or a cycle of includes, is refused.
7. The graph editor draws `software` with its UI design as a block that opens, shows a parameter's layer, refuses
   to edit a pinned part and forks it on request; for a set of broken graphs its verdict is the text `ygg run`
   gives.
8. The watch page places every ledger name of a run of the rewritten `software` on the map, as it does today.

## 15. Left to the builder

- The syntax of manifests, references, `with:`, `--set` and parameter paths, and the separator of resolved ids.
- How a library is read at a commit (a `git archive`, a worktree, an object read) and where resolved copies sit.
- The command that moves a pin, and the one that converts an old graph pin.
- How `software` is cut into blocks beyond its UI design, under §7.2.
- The slices of the plan. A likely order: the resolver with steps and loops in Jormungandr and `software` moved
  (proof first); parameters and the fingerprint; library pins; realm defaults and `serves`; the editor and the watch
  page.

## 16. Decisions on the roadmap

**Decided 2026-12-09:** this work comes before self-hosting stage 1 (§2). **Proposed:** the roadmap says so inside
step 4, as the first thing that step needs, rather than as a new numbered step: other documents cite the roadmap's
step numbers. The change is in the same pull request as this document.

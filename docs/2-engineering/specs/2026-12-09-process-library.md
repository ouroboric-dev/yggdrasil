---
title: Process library spec
status: accepted
date: 2026-12-09
related: [../../1-product/design/2026-12-09-process-library-design.md, 2026-10-11-yggdrasil-v0-spec.md, 2026-12-08-graph-editor.md, 2026-12-09-graph-editor-watch.md, ../plans/2026-12-09-process-library-run/plan.md]
style: spec
---

# Process library spec

**Corrections during slice 1 (2026-12-10).** Each is a ruling made while the slice was built, and sits in the
section named:

- P4, P21 (§3.3): the example loop no longer writes `attempts` and `reviewers`; each lives as its parameter's default.
- P9 (§3.8): the order of the fingerprint's lines is stated.
- P11 (§3.4): a `bind` key may not be a built-in source name.
- P14 (§3.4): an include's output is read by its resolved id; a gate without `reruns` re-runs the nearest earlier
  agent or loop of its own part; three bindings are refused.
- P17 (§3.5): a `sets` path passes through an include with no id; two parameters at one record path are refused.
- P18 (§3.9): a library's `dir` is the top of its git repository.

**Changes after slice 1.** Each is a change folder in `../changes/`, folded here:

- [2026-12-10-configurable-turns](../changes/2026-12-10-configurable-turns/proposal.md) (§3.2, §3.3, §3.5, §3.12): a
  step's turn cap is its parameter `turns`; a graph parameter's path may reach a parameter of a loop's reviewer.
- [2026-12-10-configurable-timeouts](../changes/2026-12-10-configurable-timeouts/proposal.md) (§3.2, §3.3, §3.12): a
  step's time limit is its parameter `timeout`; the reviewers' default is 15m.
- [2026-12-12-binding-contract-and-scenarios](../changes/2026-12-12-binding-contract-and-scenarios/proposal.md)
  (§3.12): the steps `contract`, `plan-bound` and `scenarios`, the loop `implement-scenarios` and the graph
  `software-scenarios`, beside `software`, which does not change.

Slice 1 is implemented, by the plan [2026-12-09-process-library-run](../plans/2026-12-09-process-library-run/plan.md); slices 2 and 3 are not.

The engineering spec of the [process library design doc](../../1-product/design/2026-12-09-process-library-design.md)
(the design, below). It specifies the whole work. Its plans come one slice at a time (§9); the first is
[2026-12-09-process-library-run](../plans/2026-12-09-process-library-run/plan.md).

## 1. Summary

A library is a git repo of parts: steps, loops and graphs (skills come in slice 4). A part declares its parameters.
A project pins each library it uses at a commit. Before a run, Gungnir's resolver reads the parts at those commits,
expands the references, applies the parameters and returns a flat schema-2 graph, a source map and the run's process
record. Odin writes them as a **process pack** in the run folder and runs that pack with the machinery it has today:
`Prepare`, the engine, resume and the watch page see an ordinary graph pack.

The legacy graph packs (`graphs.dir`, `voluspa/software/`) keep working until slice 3 retires them.

## 2. Components

| Part | Where | Depends on |
| --- | --- | --- |
| The part contracts | `gungnir/schema`: `library.go`, `step.go`, `loop.go`, `graph_part.go`, their `*.schema.json`; `process.go` and `process.schema.json` (`ygg.process/v1`) | nothing new |
| The input names | `gungnir/schema/graph.go` (`InputNames`), `graph.schema.json`, `graph_types.go` (`CheckPrompts`) | nothing new |
| The resolver | `gungnir/process` (new package) | `gungnir/schema`, the standard library, the YAML library |
| Reading a library at a commit | `odin/internal/library` (new package) | `internal/git` conventions: hooks off, `--no-optional-locks` |
| The process pack | `odin/internal/run/process.go` | the resolver, `internal/library`, `internal/realm` |
| The commands | `odin/internal/cli`: `run.go` (`--graph`, `--set`, `--library`), `pin.go` (`ygg pin`) | `internal/run` |
| The prompt's input headings | `odin/internal/engine/prompt.go`, `odin/internal/plan/expand.go` | `schema.Node.InputName` |
| Steps and loops | `jormungandr/library.yaml`, `jormungandr/steps/<name>/`, `jormungandr/loops/<name>/` | the part contracts |
| Graphs | `voluspa/library.yaml`, `voluspa/graphs/<name>/` | the part contracts |

`gungnir/process` imports nothing of Odin, and no file system: it reads a library through `fs.FS`. A test reads the
imports of its files and fails on any import outside `gungnir`, the standard library and `go.yaml.in/yaml/v3`.

No new Go dependency.

## 3. Interfaces and contracts

### 3.1 A library

A library is a folder that holds `library.yaml`:

```yaml
name: jormungandr          # gungnir.ValidRealm's pattern: ^[a-z][a-z0-9]*(-[a-z0-9]+)*$
levels: [steps, loops]     # one or more of: steps, loops, graphs (skills: slice 4)
```

- `schema.ParseLibrary(file string, data []byte) (*Library, error)`, strict, against `library.schema.json`.
  `Library{Name string; Levels []Level}`, `Level` one of `LevelStep = "steps"`, `LevelLoop = "loops"`,
  `LevelGraph = "graphs"`. A level listed twice is refused.
- A part of level L named N is the folder `<L>/<N>/` with its manifest: `step.yaml`, `loop.yaml` or `graph.yaml`.
  A part name matches `^[a-z][a-z0-9-]*$` and holds no `--` (§3.6). A folder of a level the library does not list
  is refused when a reference reaches it.
- A **reference** is `<library>/<part>`. The key that holds it says the level: `step:`, `loop:`, `graph:`, and a
  parameter's kind (§3.5).
- **The level order** (design §5): a graph may reference graphs, loops and steps; a loop, steps; a step, nothing
  (skills are names, as today). Any other reference is refused: "PART (LEVEL) references REF, a LEVEL:
  a LEVEL may reference only ALLOWED". An include cycle is refused with the chain of parts.

The first-party libraries: `jormungandr` (`steps`, `loops`) and `voluspa` (`graphs`). Havamal joins in slice 4.

### 3.2 A step

`steps/<name>/step.yaml`, parsed by `schema.ParseStep`, strict:

```yaml
name: plan
version: 1.0.0             # semver; for people and the process record
role: planner
prompt: prompt.md          # a regular file of the part's folder
scratch: true              # optional, as an agent node's
read_only: false           # optional, as an agent node's
when: ui-realm             # optional, as an agent node's
input: [spec, design, decisions, ui-design, realm_rules, rejection, refusal, date]
output: ygg.plan/v1
skills: [ponytail-review]  # optional
max_tokens: 0              # optional
params:                    # §3.5
  turns: { kind: count, default: 40, min: 1, max: 200, sets: max_turns }
  timeout: { kind: duration, default: 30m, sets: timeout }
```

`max_turns` and `timeout` MAY be written instead, but Jormungandr's steps set them through `turns` and `timeout`
(§3.12), so an operator can change them per run.

`input` holds **names**: a built-in source, or a name the use site binds to a node (§3.4). A step used as a loop's
reviewer must have output `ygg.review/v1` and no `scratch`, `read_only` or `when`.

### 3.3 A loop

`loops/<name>/loop.yaml`, parsed by `schema.ParseLoop`, strict:

```yaml
name: implement
version: 1.0.0
implementer: leaf          # "leaf" (the task leaf's realm gives the prompt and the checks), or a step reference
role: implementer
input: [task, ui-design, open_findings, check_results, rejection, refusal]
output: ygg.implement/v1
params:
  turns: { kind: count, default: 60, min: 1, max: 200, sets: max_turns }
  timeout: { kind: duration, default: 30m, sets: timeout }
  attempts: { kind: count, default: 3, min: 1, max: 10, sets: attempts }
  reviewers: { kind: steps, default: [jormungandr/spec-compliance, jormungandr/simplicity, jormungandr/quality], sets: reviewers }
```

- `max_turns`, `timeout`, `attempts` and `reviewers` are not written above: each is set by a parameter (§3.5), `turns`
  for `max_turns` and the parameter of the same name for the others, so it lives only as that parameter's default; a
  field is written or set by a parameter, never both.
- A loop's check ladder is never a field: with `implementer: leaf` it is the realm's, as today.
- When `reviewers` is set by a parameter of kind `steps`, each reviewer's id is the step's part name.
- **Switches.** A loop MAY hold `switches: {<name>: true|false}`, rules of Jormungandr's engine that it lets a run turn
  on or off. `jormungandr.Switches() []string` lists the names the engine offers; a name it does not offer is
  refused. This work adds the mechanism and no switch; the first is B-310's rule, in its own change (design §7.1).

### 3.4 A graph part

`graphs/<name>/graph.yaml` with `schema: 3`, parsed by `schema.ParseGraphPart`, strict:

```yaml
name: software
version: 1.0.0
schema: 3
serves: [midgard-react, helheim-go, nidavellir-go]   # slice 2 enforces it (§3.10); required from slice 1
design_input: true                    # as pack.yaml's today; a graph that includes one with it has it too
inputs: []                            # names an including graph must provide (an included graph only)
outputs: []                           # node ids of this graph that an including graph may read (an included graph only)
params: {}                            # §3.5
nodes:
  - id: plan
    step: jormungandr/plan
  - graph: voluspa/ui-design          # an include with no id: its nodes keep their ids (§3.6)
  - id: tasks
    kind: foreach
    over: tasks
    nodes:
      - id: implement
        loop: jormungandr/implement
        with: { attempts: 3 }
  - id: design-gate
    kind: gate
    gate: design
```

- A node is **inline** (today's schema-2 node, every key as today) or a **use**: `step:`, `loop:` or `graph:` with a
  reference. A use takes only these keys: `id` (required for a step or a loop, optional for a graph), `with` (§3.5),
  `bind` (below), and, for a step, `reviews` and `repo`; for a loop, `repo`. Any other key is refused: a use
  cannot change what its part fixes.
- `bind: {<name>: <node id>}` maps an input name of the part to a node of the graph. With no `bind` entry, a name
  that is not a built-in source binds to the node of that id in scope, by today's scope rules (an earlier node of the
  scope, or of an enclosing scope). A `bind` key may not be a built-in source name: Odin gives those, and a bind
  cannot change one.
- **An unbound input** (since 2026-12-12, change graph spec §3.4): a use of a step or a loop may bind an input name to
  nothing, `bind: {<name>: null}`. The resolver leaves the name out of the node's `input` and records it in the node
  field `unbound`, on the node and on each reviewer of a loop that reads it. Odin gives the session a section
  `## Input: <name>` that says "None: this graph gives no `<name>`." A built-in source name can't be unbound, and
  neither can a name the part does not read. This is not the refused "unbound input name" of §3.7, which is a name
  with no binding at all. A graph with no unbound input resolves byte for byte as before.
- A refused binding: an include input equal to one of the include's own node ids; two inputs of one use bound to the
  same node; two inputs of one session with the same name.
- The including graph reads an include's output by its resolved id (`X--ID` when the use has the id X, or `ID` when
  it has none, §3.6).
- A gate without `reruns` re-runs the nearest earlier agent or loop of its own part. A gate in an included graph with
  no such node before it in its part is refused; so is one in the top graph:
  by the resolver when a node of an include comes before it, and by `ParseGraph` when no node does.
- **An included graph's boundary.** A name in its `inputs` binds, at the use, as a step's input does. A node inside it
  may read only its own scope, its `inputs` and the built-in sources. An including graph may read only the nodes its
  `outputs` names: each is visible in the including scope under its own id, as if it were a node there. Every other
  reference (`back_to`, `reruns`, `reviews`, `deviation_from`, `from`, `over`) stays inside the part that holds it.
- A graph part used by `ygg run` (the top) has no `inputs` and no `outputs`.

### 3.5 Parameters

A part's `params` maps a parameter's name (`^[a-z][a-z0-9-]*$`) to a declaration:

```yaml
attempts: { kind: count, default: 3, min: 1, max: 10, sets: attempts }
```

- `kind` is one of: `count` (an integer; `min` and `max` required), `duration` (as `timeout`), `tokens` (an integer
  ≥ 0), `role` (a role name), `switch` (a boolean), `step`, `steps`, `loop`, `graph` (references of that level).
  `default` is required and must satisfy the kind.
- `sets` names what the parameter controls:
  - in a step or a loop: one of its own fields, of a kind that fits: `count`: `attempts`, `max_turns`; `tokens`:
    `max_tokens`; `duration`: `timeout`; `role`: `role`; `steps`: `reviewers`; `step`: `implementer`; `switch`:
    `switches.<name>`;
  - in a graph: a path of node ids, dots between them, through bodies and includes, then either a field of an inline
    node from the list `attempts`, `max_turns`, `max_tokens`, `timeout`, `role`, `returns`, `parallel`, `reviews`
    (a fanout's count), or a parameter of the part a use names (`tasks.implement.attempts`). A use's own reference
    is set with the path of the use and the key `step`, `loop` or `graph` (`tasks.implement.loop`), of the same kind.
    After the path of a use of a loop, it may also name the id of one of the loop's reviewers and a parameter of
    that reviewer's step (`tasks.implement.quality.turns`).
- **Never a parameter (design §7.4):** `kind`, `gate`, `reruns`, `deviation_from`, `back_to`, `checks`,
  `acceptance`, `generated`, `realm`, `repo`, `run`, `scratch`, `read_only`, `when`, `input`, `output`, `from`,
  `to`, `leaves`, `over`, `assemble`, `render`, `prompt`, `nodes`, a loop's `implementer: leaf`, and any field the
  lists above do not name. `sets` that names one is refused at parse: "parameter NAME of PART sets FIELD,
  which no parameter may set".
- A `sets` path passes through an include with no id, naming its nodes as if they were inline. Two parameters that
  resolve to one path in the process record are refused, and the message says to give one of the uses an id.
- A field that a parameter sets MUST NOT also be written in the part; a use whose `with` sets a parameter that its
  own graph exposes through `sets` is refused ("a value is either fixed or exposed").
- **Part references keep the gates.** A parameter of kind `graph` may take only a graph whose resolved gates, counted
  by approval point, include every gate of its default's. Checked on the resolved graphs: "`VALUE` holds fewer
  approval points than `DEFAULT`: it lacks `GATE`".
- **A path to a reviewer.** A path whose reviewer id names none of the loop's own reviewers (its written
  `reviewers`, or its `reviewers` parameter's default) is refused, whatever gave the value: "parameter P of graph G
  sets S: the loop L has no reviewer ID (its reviewers: IDS)". A path to one of the loop's own reviewers that the
  run's `reviewers` value removed is skipped when its value did not come from the operator, and refused when it came
  from `--set` or `factory.yaml`: "--set NAME: the loop L has no reviewer ID in this run (its reviewers: IDS)", or
  "factory.yaml params NAME: …" for that layer. A skipped reach records nothing under the reviewer's path; the graph
  parameter's own value is recorded as for any other. A `with` of a use names only a parameter of the used part. L
  is the loop use's path in the process record.

**Where a value comes from (design §7.3, decided).** For a parameter of the graph `ygg run` runs:

1. `ygg run --set <name>=<value>` (repeatable; `steps` values are comma-separated references);
2. `factory.yaml`: `params: {<graph ref>: {<name>: <value>}}`;
3. the graph's `default`.

Inside the graph, each use's parameter takes the value its `with` fixes, else the value of the graph parameter whose
`sets` reaches it, else the part's default. `--set` or `params` naming a parameter the top graph does not declare is
refused, naming the graph and its parameters. A value outside its kind or bounds is refused, naming the part, the
parameter and the layer. All before any session.

### 3.6 Resolved ids and input names

- A node of an included graph gets the id `<include id>--<node id>` when the use has an `id`, and its own id when
  it does not. Nested includes compose (`a--b--c`). Session keys, task copies, fanout items and shells are built from
  these ids by today's rules (`<loop>-<reviewer>`, `<slug>-<id>`, `<body>-<item>`, `<over>--shell-<name>`).
- `--` is reserved: an id or a part name of a part MUST NOT hold it. The ids of the flat graph still match
  `^[a-z][a-z0-9-]*$`, so the ledger, the run state and the views need no change.
- Two nodes that resolve to the same id are refused, naming both sources.
- **Input names (design §9.2).** `schema.Node` and `schema.Reviewer` gain
  a field `InputNames map[string]string` (YAML key `input_names`, omitted when empty): for an entry of `input` that is a resolved node
  id, the name the part's prompt uses for it. `func (n Node) InputName(id string) string` and the same on `Reviewer`
  give the map's value, or `id` when there is none. Only the resolver writes the key, and only for a name that
  differs from its id, so a graph with no prefixed include has none; `graph.schema.json` allows it on
  agent, loop and reviewer, in bodies too; every key and value matches the id pattern, and every key is an entry of
  `input` or the node's `reviews`.
- `promptFor` heads each input `## Input: <InputName(id)>`; an input over 96 KiB goes to `.ygg-inputs/<name>.md`
  (or `inputs/<name>.md`) under the same name. `CheckPrompts` checks a prompt's backticked inputs against the names.
  `plan.Expand` renames the keys of `InputNames` as it renames `input`, and keeps the values.

### 3.7 The resolver

```go
package process

type Library struct {
	Name   string
	FS     fs.FS  // the library's tree: at Commit, or its working folder when Local
	Commit string // 40 hex; empty when Local
	Local  bool
}

type Request struct {
	Graph     string                    // "<library>/<graph>"
	Libraries map[string]Library        // by name
	Run       map[string]string         // --set, raw
	Factory   map[string]any            // factory.yaml params for this graph, as decoded
	Switches  []string                  // jormungandr.Switches(): the engine switches a loop may name
}

type Resolved struct {
	Name, Version string                // the top graph's
	DesignInput   bool
	Serves        []string
	Flat          *schema.Graph         // schema 2, parsed back by schema.ParseGraph
	FlatYAML      []byte                // what Odin writes as the process pack's graph.yaml
	Files         map[string][]byte     // process pack path -> bytes: every prompt the flat graph names
	Record        schema.Process        // §3.8, without the skills hash and the fingerprint
}

func Resolve(req Request) (*Resolved, error)
```

- It reads every part through `Library.FS`, refuses a symbolic link or a non-regular file in a part's folder, and
  bounds each manifest at 1 MiB and each part's folder by the limits `realm.Load` uses (5000 files, 64 MiB).
- It expands uses, binds inputs, applies parameters (§3.5), names ids (§3.6) and writes each prompt under
  `parts/<library>/<level>/<part>/<file>`, which the flat node's `prompt` names.
- It encodes the flat graph, parses it back with `schema.ParseGraph` and runs `CheckPrompts` on `Files`; a refusal
  there is returned with the source of the node it names.
- It refuses, each with the part and the rule: a missing library, part or file; a reference against the level
  order; a cycle; a reserved `--`; a duplicate resolved id; an unbound input name; a reference across a boundary;
  an undeclared, ill-kinded or out-of-bounds value; a parameter that sets a field outside §3.5's lists; a part
  reference with fewer approval points; a field set twice.
- It is deterministic: the same request gives the same bytes.

### 3.8 The process record: `ygg.process/v1`

`schema.Process`, a contract in `contract.go` (`ContractProcess = "ygg.process/v1"`, `process.schema.json`):

```json
{
  "schema": "ygg.process/v1",
  "graph": "voluspa/software",
  "version": "1.0.0",
  "local": false,
  "parts": [
    {"ref": "voluspa/software", "level": "graphs", "version": "1.0.0",
     "commit": "<40 hex>", "sha256": "<64 hex>"}
  ],
  "params": [
    {"path": "tasks.implement.attempts", "value": 3, "layer": "part"}
  ],
  "sources": {"design-gate": ["voluspa/software"], "plan": ["voluspa/software", "jormungandr/plan"]},
  "flat_sha256": "<64 hex>",
  "skills_sha256": "<64 hex>",
  "fingerprint": "<64 hex>"
}
```

- `parts`: every part the resolution read, sorted by `ref`. `sha256` is the hash of the part's folder in the format
  of `odin/internal/realm` (`"<file|exec>\x00<path>\x00<size>\x00<bytes>"`, files sorted by path segments), which
  `schema.HashTree(fsys fs.FS, dir string) (string, error)` provides so Gungnir and Odin share it.
- `params`: every parameter of every use, by its full path, with the value used and the layer: `run`, `factory`,
  `graph` (a `with` or a graph parameter's default), `part` (the part's default). Sorted by `path`.
- `sources`: for each resolved node id, the chain of parts from the top graph to the part that wrote it. A reviewer
  is listed under its session key.
- `local`: true when any library was read from its working folder.
- `fingerprint` (design §9.3): the SHA-256 of the lines `part <level> <ref> <sha256>`, `param <path> <value as
  canonical JSON>` and `flat <flat_sha256>`, each sorted, then `skills <skills_sha256>`, joined with `\n` and a final
  `\n`. The lines come in this order: the part lines sorted, then the param lines sorted, then the `flat` line,
  then the `skills` line. `func ProcessFingerprint(p Process) string`. It holds no commit, version or layer.

### 3.9 Odin

**`factory.yaml`** gains:

```yaml
libraries:
  voluspa: { dir: /abs/voluspa }
  jormungandr: { dir: /abs/jormungandr }
  mine: { dir: /abs/my-parts, writable: true }   # writable: what the graph editor may write (slice 3)
params:
  voluspa/software: { attempts: 4 }
default_graph: voluspa/software                   # slice 2 (§3.10)
```

`dir` is a clean absolute path, not `/`, as `graphs.dir`. A library's `dir` is the top of its git repository: a
sub-folder of a repository is refused. The key under `libraries` is the library's name and MUST
equal its `library.yaml`'s.

**`umbrella.yaml`** gains `libraries: {<name>: <40 hex commit>}`. A project that pins `graph:` (a legacy pack) and a
library run, or the reverse, is refused, naming the pin (slice 3 adds the conversion).

**`ygg run --graph <ref|name|dir>`.** A value that matches `^[a-z][a-z0-9]*(-[a-z0-9]+)*/[a-z][a-z0-9-]*$` and whose
first half is a library of `factory.yaml` is a library graph. Anything else is resolved as today (`realm.Resolve`);
`./` before a path forces a path.

For a library graph, before `Prepare`, Odin:

1. reads each library the resolution reaches at the project's pin; a library with no pin is read at the commit of
   its folder's `HEAD`, and is pinned after the run starts, as the graph pin is today (one commit of `umbrella.yaml`,
   "Pin the libraries NAME COMMIT12, …"). A folder with tracked changes is read at `HEAD` all the same, and the
   run says so on one line. A library folder that is not a git work tree is refused, unless it is named by
   `--library`.
2. `--library <name>=<dir>` (repeatable) reads that library from the folder as it is: the run pins nothing for it,
   and the record says `local: true`.
3. calls `process.Resolve`, then writes the **process pack** in `<run>/process/`: `pack.yaml` (`name`, `version` of
   the graph, `graph: graph.yaml`, `design_input`), `graph.yaml` (`FlatYAML`), the `Files`, and `process.json`
   (§3.8, with `skills_sha256` and `fingerprint` set once `Prepare` has recorded the skills).
4. calls `Prepare` with `Graph` set to the process pack's folder, read as a plain folder (`realm.LoadPlain`): it is
   inside `.factory/`, which git ignores and no agent mounts.

A reading of a library at a commit (`library.Open(dir, commit string) (fs.FS, error)`) uses
`git --no-optional-locks -c core.hooksPath=/dev/null` `ls-tree -r -l -z` and `cat-file --batch`, accepts only modes
100644 and 100755, and keeps `realm.Load`'s limits. It never checks out.

**`run.json`** gains `process_sha256` (the hash of `process.json`) and `fingerprint`. `GraphDir` is the process
pack's folder, so a resume, the watch page and `ygg graph --run` read it as they read a pack today. A resume reads the
process pack, not the libraries: a pin move or a library change does not touch a run in flight (design §8). A resume
refuses a process pack whose hash differs from the one recorded.

**`record.json`** gains `process`: `graph`, `version`, `fingerprint`, `local`, and the `parts` and `params` of §3.8.

**`ygg pin [--project DIR] [--config FILE] <library> [<commit>]`** sets the project's pin of the library to the commit
(default: the folder's `HEAD`), refuses a commit the folder does not hold, and commits `umbrella.yaml` alone ("Pin the
library NAME at COMMIT12"), refusing an `umbrella.yaml` with changes, as the graph pin does. It prints the old and
the new commit.

### 3.10 Realms and graphs (slice 2)

- A realm's `pack.yaml` gains `graphs: {new: <ref>, change: <ref>}`, both optional.
- `ygg run` with no `--graph`: on a project with leaves, the `change` default of its leaves' realms when all name
  the same graph; on a project with none, `factory.yaml`'s `default_graph`. Otherwise it is refused, listing the
  realms' defaults and asking for `--graph`.
- **`serves`** (design §10): at start, a project's leaves' realms must all be in the graph's `serves`. The
  `realm_rules` of a session that reads no spec are the build realms in `serves` only. The `tasks` node refuses a
  leaves file that names a realm outside `serves`, as a refusal back to its `back_to`.
- **A realm's own inputs.** A build realm's `pack.yaml` MAY list in `leaf.inputs` the built-in sources its
  implementer prompt needs (`midgard-react`: `[api_contract]`, from change `contract-input`). When `plan.Expand`
  copies a `realm: leaf` loop for a task, Odin adds them to the implementer's `input`. A loop part then declares
  only what every realm's implementer reads, and a realm prompt is checked against the loop's inputs plus its own.
  Reason: today Odin refuses a realm prompt that names an input the loop does not declare, which ties a realm to
  every loop it is used with; and an API task gets an `api_contract: none` section it has no use for. Raised in the
  review of yggdrasil#210.
- A realm's default and a graph's `serves` are names only. A default graph missing at the project's pin is refused,
  naming the realm, the graph and the pin.

### 3.11 The graph editor and the watch page (slice 3)

- The store lists the graphs of every library of `factory.yaml`, beside the legacy packs, by reference.
- Opening a library graph resolves it from the libraries' working folders (`local`), and draws the flat graph. A
  `GraphViewNode` gains `source []string` (the chain of §3.8) and the view gains `blocks`: for each use of an included
  graph, its id, its reference and the ids of its nodes; for each use, its parameters with value and layer. The page
  draws a block as a frame that closes, as the stages do today.
- The watch page draws a library run from its process pack, with the same blocks from `process.json`'s `sources`.
- When the editor's write slice lands, it writes only into a library marked `writable: true`, and a fork of a part
  writes `forked_from: {ref, commit}` in the new manifest. This spec does not build the write.
- The legacy packs retire: the old pin converts with `ygg pin --from-graph`, which pins the libraries that hold the
  same graph, and `voluspa/software/` is removed once the proof of §3.12 has run against it.

### 3.12 `software` as parts (slice 1)

- Jormungandr holds the steps `design`, `spec`, `conformance`, `plan`, `reuse-review`, `ui-outline`, `ui-recipes`,
  `ui-screen`, `retro`, `spec-compliance`, `simplicity`, `quality`, each `prompt.md` byte for byte the prompt of
  `voluspa/software/prompts/` it comes from (`reviewer-spec.md` → `spec-compliance`, `reviewer-simplicity.md` →
  `simplicity`, `reviewer-quality.md` → `quality`), and the loop `implement` of §3.3.
- Voluspa holds the graphs `software` and `ui-design`. `ui-design` holds `ui-outline`, `ui-recipes`, the fanout
  `ui-design` with its `ui-screen`, `ui-gate` and `ui-docs`, with `inputs: [spec]` and `outputs: [ui-design]`.
  `software` includes it with no id, so every resolved id is today's.
- The rewrite starts from `voluspa/software` at the commit that holds the `contract-input` change and B-310, named in
  the task. `voluspa/software/` stays until slice 3.
- **Turn caps.** Each step of Jormungandr and its loop `implement` set `max_turns` through a parameter `turns` and
  write no `max_turns`. The defaults are the caps of the legacy pack: design 30, spec 40, conformance 15, plan 40,
  reuse-review 15, ui-outline 25, ui-recipes 25, ui-screen 30, retro 40, the loop 60, and 30 for `spec-compliance`,
  `simplicity` and `quality`. `voluspa/software` declares 13 graph parameters of kind `count` (`min: 1`,
  `max: 200`), each defaulting to its step's cap and setting its `turns`: `design-turns`, `spec-turns`,
  `conformance-turns`, `plan-turns`, `reuse-review-turns`, `ui-outline-turns`, `ui-recipes-turns`,
  `ui-screen-turns`, `retro-turns`, `implementer-turns` (the loop's own), `spec-compliance-turns`,
  `simplicity-turns` and `quality-turns` (through `tasks.implement.<reviewer>.turns`). The legacy pack writes the
  same caps.
- **Time limits.** Each step of Jormungandr and its loop `implement` set `timeout` through a parameter `timeout` and
  write no `timeout`. The defaults are the limits of the legacy pack: design 20m, spec 30m, conformance 20m, plan
  30m, reuse-review 10m, ui-outline 15m, ui-recipes 15m, ui-screen 15m, retro 30m, the loop 30m, and 15m for
  `spec-compliance`, `simplicity` and `quality`. `voluspa/software` declares 13 graph parameters of kind `duration`,
  each defaulting to its step's limit and on the path of its `<step>-turns` with `.timeout` in place of `.turns`:
  `design-timeout`, `spec-timeout`, `conformance-timeout`, `plan-timeout`, `reuse-review-timeout`,
  `ui-outline-timeout`, `ui-recipes-timeout`, `ui-screen-timeout`, `retro-timeout`, `implementer-timeout`,
  `spec-compliance-timeout`, `simplicity-timeout` and `quality-timeout`. The legacy pack writes the same limits.
- **Since 2026-12-11 (change 2026-12-12-binding-contract-and-scenarios):** Jormungandr also holds the steps
  `contract`, `plan-bound` and `scenarios`, and the loop `implement-scenarios`, a copy of `implement` that runs the
  scenarios that are due as its last rung and declares the input `scenarios`. Voluspa holds the graph
  `software-scenarios`, a copy of `software` that uses them. `plan`, `implement` and `software` do not change, so
  `software`'s fingerprint stays (§3.8). `plan-bound` is a copy of `plan`, and `implement-scenarios` of
  `implement`: each MUST have a test that fails when it differs from its source outside its named sections. The
  change's builders build these parts, and the process-library session reviews each pull request before it merges
  (the founder, Q9).
- **Since 2026-12-12 (change graph, stage 1 of self-hosting):** Jormungandr also holds the steps `proposal`,
  `change-spec` and `change-plan`, and Voluspa holds the graph `change` (version 0.1.0, `serves: [nidavellir-go]`). The
  graph runs on a project that exists: `proposal` (`ygg.proposal/v1`), `change-spec` (a delta, `ygg.delta/v1`) and
  `change-plan` (`ygg.plan/v1`) read a copy of the project's committed files. It reuses `conformance`
  (`bind: {design: proposal}`), `reuse-review`, the loop `implement` (with `bind: {ui-design: null}`, §3.4) and
  `retro` without change, and its publish nodes say `layout: change`. `change-plan` is a copy of `plan` with four
  marked sections and a drift test, as `plan-bound` is. `plan`, `conformance`, `reuse-review`, `implement`, `retro`
  and `software`'s fingerprint do not change. Specified in
  [the change graph spec](2026-12-12-change-graph.md).

## 4. Acceptance criteria

1. `process.Resolve` of `voluspa/software` (libraries read from their folders) gives a flat graph whose nodes,
   reviewers and fields equal those of the legacy `voluspa/software/graph.yaml`, except each `prompt`, which names
   a file with the same bytes. A test compares them field by field.
2. The scripted end-to-end run (`TestTheRealRealmsBuildAProductFromABriefWithScriptedAgents`) run on the legacy pack
   and on `voluspa/software` from libraries gives the same ledger names in the same order, the same gate stops and
   outcomes, and every session the same assembled prompt, byte for byte.
3. A graph that includes `voluspa/ui-design` with the id `ui` gives ids `ui--ui-outline` and so on, and the prompts
   of those sessions are byte for byte those of the include with no id.
4. For each refusal of §3.1, §3.4, §3.5 and §3.7, a fixture gives that refusal and names the part and the rule.
   Among them: a parameter that sets `gate`, `checks` or `realm`; a `graph` parameter whose value lacks a gate; a
   loop that references a graph; an include cycle; `--` in a part's id.
5. A graph that exposes `attempts` (default 5), `factory.yaml` `params` with 4, and `--set attempts=2` give the run
   2, 4 and 5; `process.json` names the layer; the `fingerprint` is the same for 4 set from `factory.yaml` and 4 set
   with `--set`. `--set attempts=2` on a graph that fixes `attempts` with `with:` is refused, naming the graph.
6. Two resolutions of the same request have the same bytes and fingerprint. Changing one file of a used part, one
   value or the graph changes the fingerprint; a commit of the library that touches no used part does not.
7. The first library run of a project pins every library it read, in one commit. After the folder moves on, the next
   run reads the pinned commit. `ygg pin` moves a pin; a run in flight resumes on its process pack after the move.
   A resume whose process pack changed is refused.
8. `--library voluspa=<dir>` runs the folder's uncommitted change, pins nothing for it, and the record says
   `local: true`.
9. `ygg graph --run <id>` and the watch page show a library run, as they show a legacy run today.
10. (Slice 2) A project whose leaf's realm is not in `serves` is refused at start; a leaves file naming such a realm
    is refused at `tasks`; `realm_rules` hold the served realms only. With `api_contract` in `midgard-react`'s
    `leaf.inputs` and not in the `implement` loop, a web task's implementer gets the section and an API task's does
    not.
11. (Slice 3) The editor draws `voluspa/software` with `ui-design` as a block that closes, and each use's parameters
    with their layers; a library run on the watch page shows the same blocks.

## 5. Security considerations

- A library's text is data: prompts are instructions only to the sessions their graph gives them to, as today.
  Libraries are folders the operator names; nothing is fetched (design §3.2).
- Reading at a commit runs git with hooks off and no optional locks, never checks out, and refuses links and other
  modes, so a library cannot plant a file outside its tree or run code on the host.
- The process pack lives under `.factory/`, which no agent mounts (spec §3.3). Its hash is in `run.json`; a resume
  refuses a changed pack.
- §3.5's list keeps every guardrail out of a parameter's reach, and part references keep their gates. The legacy
  rule stays: no config overrides a hard approval point.
- `--set` values are parsed by kind; a value is never a path or a command.

## 6. Testing approach

Go tests, each written first. `gungnir/process` is tested on `fstest.MapFS` libraries. `odin/internal/library` on
git repos made in a test's temporary folder. The proofs (criteria 1 to 3) are Odin tests that copy `voluspa` and
`jormungandr` from beside Odin, as the real-realms test does, and skip without them; they run in the umbrella.

## 7. Decisions

- **Decided (design):** the levels, their homes and their order; declared parameters, settable by a graph, a project
  and a run, with a graph as an author; the project layer in `factory.yaml`, keyed by graph; resolve then run;
  libraries are git repos the operator pins; realms have defaults; a graph names what it serves.
- **Proposed: the process pack.** The resolver's output is written as an ordinary graph pack in the run folder, and
  Odin runs it by path. `Prepare`, the engine, resume, `runmap` and the watch page then change only where this spec
  says. It also gives each run its own copy of its prompts, so a pin move never reaches a run in flight.
- **Proposed: an include with no id keeps its nodes' ids.** The design says a resolved id carries its include's id.
  Here it does when the use has an id, and does not when it has none, with a refused clash. `software` then keeps
  every id, ledger name, gate name and script key it has: `ygg approve <run> ui-gate` keeps working, and the proof
  compares like with like. A graph that includes the same part twice gives each use an id.
- **Proposed: `--` as the separator.** It fits today's id pattern, so no contract of the ledger or the views changes.
- **Proposed: `serves` is required from slice 1**, though enforced from slice 2, so no graph is written without it.
- **Proposed: the editor's write, and skills from a library, are later.** The editor writes nothing today (graph
  editor slice 1); §3.11 states what its write slice must respect. Skills stay embedded until slice 4.

## 8. Deviations from the design doc

- Design §9.2 (ids carry the include's id): only for a use with an id (§7).
- Design §11 (read-only parts, forks): specified for the editor's write slice, not built here.
- Design §8 (Havamal joins): slice 4, as the design allowed.
- Added: a realm's own inputs (§3.10), so a loop part need not know the realms it serves.

## 9. Slices

1. **Resolve and run** (plan `2026-12-09-process-library-run`): §3.1 to §3.9, §3.12; criteria 1 to 9.
2. **Realms:** §3.10; criterion 10.
3. **Editor, watch and the retirement of the legacy packs:** §3.11; criterion 11.
4. **Skills from a library:** Havamal gains `library.yaml` with `levels: [skills]`, its skills read at the project's
   pin and still governed by `skills.lock`; `skills.private_dir` becomes a library. Specified in an amendment before
   its plan.

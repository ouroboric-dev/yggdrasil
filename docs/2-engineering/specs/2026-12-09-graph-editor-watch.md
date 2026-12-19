---
title: Graph editor spec, a run on the map
status: implemented
date: 2026-12-09
related: [../../1-product/design/2026-12-09-graph-editor-watch-design.md, 2026-12-08-graph-editor.md,
../plans/2026-12-09-graph-editor-watch/plan.md, ../../3-using/how-to/see-a-graph.md]
style: spec
---

# Graph editor spec, a run on the map

The engineering spec of the design doc
[a run on the map](../../1-product/design/2026-12-09-graph-editor-watch-design.md), slice 4 of the graph editor,
**watch**. It adds to the [graph editor spec](2026-12-08-graph-editor.md) of slice 1
(here "the slice-1 spec") and changes nothing of it but the refusal of its §3.1 that §3.1 below names. Every
**Proposed** call of the design is accepted. What this spec decides that the design left to the builder is in §7;
where it differs from the design, §8 says so.

## 1. Summary

`ygg graph`, started in a project, lists the project's runs. A picked run shows on the map of the pack it pinned:
the state and time of each node, each loop's attempt, each gate's rejections, the tasks and items, and the sessions
that run now. Odin builds two typed documents from what the run wrote: the **run list** and the **run view**. The
server serves them on read routes. The page draws them, and asks again while the run is live. Two routes start a
decision at a gate (§3.8); nothing else writes to the run, and the page holds no rule of a run.

## 2. Components

| Part | Where | Depends on |
| --- | --- | --- |
| The documents | `gungnir/schema`: `run_view.go`, `run-view.schema.json`, `run-list.schema.json` | `gungnir` (`Usage`) |
| The session tool's table | `gleipnir/sandbox/assets/ygg-submit.mjs` | the documents |
| The place of a name | `odin/internal/runmap` | `gungnir/schema`, `internal/run` (`State`) |
| The run's model | `odin/internal/runview` | `runmap`, `run`, `metrics`, `lock`, `graphmap` |
| The fixture runs | `odin/internal/runview/runviewtest` | `run`, `engine`, `tree/treetest`; imported by tests only |
| The server | `odin/internal/graphserve`: `runs.go` | `runview`, `graphmap` |
| The page | `odin/internal/graphserve/page/watch.js` and the page files of slice 1 | the server's routes only |
| The command | `odin/internal/cli/graph.go` | the server |

Odin also gains two small exported functions, each with no change of behaviour: `metrics.Clock` (§3.4) and
`lock.HeldOrUnknown` (§3.6). No new Go dependency. No build step for the page.

## 3. Interfaces and contracts

### 3.1 The command

```text
ygg graph [--config factory.yaml] [--port N] [--project DIR] [--run ID] [<name|dir>]
```

- `--project` names the project. It defaults to `.`, as for `ygg status`. The command makes it absolute. The runs
  are the folders of `<project>/.factory/runs/`.
- `--run` names a run of the project. The value MUST be a run id (`run.ValidID`), else the command is refused with
  the words of `ygg status`: `"ID" is not a run id`. The folder `<project>/.factory/runs/<id>` MUST exist, else the
  command is refused with `no run ID in DIR`. The address the command prints then ends with `#run=<id>`, and the
  page opens on that run.
- With no argument and no `graphs` section, slice 1 refuses the command. Now the command is refused only when the
  project also has no folder `.factory/runs`. The words become: "ygg graph needs a graph or a run: name a pack
  folder, add a graphs section to FILE, or start it in a project with runs". A test of slice 1 that holds the old
  words changes with them.
- Everything else of the slice-1 spec §3.1 stays.

### 3.2 The names of the ledger

Each line of `ledger.jsonl` is a `gungnir.Event`. Its `ygg.node.id` names what the line is about. Read from the
code of `odin` at `d5dceb9` (`internal/engine`, `internal/run`):

| Lines | `ygg.node.id` | `ygg.task.id` |
| --- | --- | --- |
| `run_started`, `run_resumed`, `run_finished`, `mode_changed`, `config_changed`, `realm_loaded`, `sandbox_up`, `sandbox_down`, `repo_created` of a remote, `grade_*`, `judged`, `deps_*`, `retro_written` | none | none, but `grade_*` and `judged`, whose task is a graded task, not a task of the plan |
| `run_failed` | the node the run failed at (`engine.fail`), or none (`run.Start`) | none |
| `run_paused` | the node that was running | none |
| `node_started`, `node_finished`, `node_failed` of a node Odin runs (`exec`, `init`, `publish`, `merge`, `pointer`, `grade`, `tasks`) | the node's id; in a task, the id of the task's copy | the task's slug, on `merge` and `pointer` lines |
| `node_started`, `node_finished`, `node_failed`, `retry`, `output_refused`, `output_repaired`, `budget_warning` of a session (`engine.session`) | the session key: an agent node's id; a loop's id for its implementer; `<loop>-<reviewer>` for a reviewer (`schema.Node.SessionKey`); in a task, `<slug>-<body node>` and `<slug>-<loop>-<reviewer>` (`plan.Expand`); for an item of a `fanout`, `<body node>-<item>` (`engine.sessionKey`) | none |
| `node_finished` of a node skipped for its `when` (`engine.skip`) | the node's id; the line has no `ygg.attempt`, and its `ygg.result` starts with `skipped:` | none |
| `docs_published` of a `publish` node, `tasks_ready` of a `tasks` node | the node's id | none |
| `node_finished` at the end of a `fanout` | the fanout's id; a fanout has no `node_started` line | none |
| `check_result` | a loop's id (its ladder); a node's id (a measured check); a fanout's id; an item's session key; a shell drawn alone, `<outline>--shell-<name>` (`engine.shellKey`) | none |
| `loop_attempt`, `escalation`, `finding_raised`, `finding_closed`, `finding_reopened`, `finding_overruled`, `dispute_ignored` | the loop's id | none |
| `gate_pending`, `gate_auto_passed`, `gate_approved`, `gate_rejected` | the gate's id; for the stop of a loop that gave up (`engine/escalation.go`), the loop's id | none |
| `conformance_checked` | the node the gate's `deviation_from` names | none |
| `node_returned`, `pointer_moved`, `pointer_contract_checked`, `routing_index_built` | the node's id | the task's slug |
| `docs_published`, `tasks_ready`, `repo_created` of an `init` node | the node's id | none |
| `task_started`, `task_done`, `task_blocked`, `task_retried` | none | the task's slug |

`ygg.task.id` holds the task's slug (`schema.Feature.Slug()`), not the plan's id of the task. `task_started` and
`task_done` carry the plan's id in `ygg.note`. A **name** in this spec is a value of `ygg.node.id`.

### 3.3 The place of a name

Package `odin/internal/runmap`:

```go
// New gives the places of a run's names, from the pinned graph and the run's state. It reads no file.
func New(g *schema.Graph, st *run.State) *Map

// Place says what the name of a ledger line is on the graph.
func (m *Map) Place(name string) Place

// Walk gives the nodes the run walks, in order, as Setup.NodesFor gives them: run.json's position indexes it.
func (m *Map) Walk() []Step

type Kind string

const (
	KindNode     Kind = "node"     // a node of the graph, at any depth
	KindReviewer Kind = "reviewer" // a reviewer of a loop, or of a task's copy of a loop
	KindCopy     Kind = "copy"     // a task's copy of a body node of a foreach
	KindItem     Kind = "item"     // the session of one item of a fanout
	KindShell    Kind = "shell"    // a shell of a fanout's outline, drawn alone
	KindNone     Kind = "none"     // not placed
)

type Place struct {
	Kind     Kind
	Node     string // the graph's id: the node; a reviewer's loop; a copy's body node; an item's or a shell's fanout
	Reviewer string // the reviewer's id, for KindReviewer
	Task     string // the task's slug, for a copy and for a reviewer of a copy
	Item     string // the item's id, for KindItem
	Shell    string // the shell's name, for KindShell
}

// Box is the id the graph view gives the place: Node, or for a reviewer the loop's SessionKey of the reviewer.
func (p Place) Box() string

type Step struct {
	ID   string // the walked node's id: a node of the graph, or a task's copy
	Top  string // the top-level node of the graph that holds it
	Body string // for a copy, the body node's id
	Task string // for a copy, the task's slug
}
```

`Place` applies these rules in order. The first rule that matches gives the place.

1. The name is the id of a node of the graph, at any depth. The place is `KindNode`.
2. The name is `SessionKey` of a reviewer of a loop of the graph, at any depth. The place is `KindReviewer`.
3. For a task of `st.Features` with slug `s` and a body node `b` of a `foreach` node of the graph, the name is
   `s-b`. The place is `KindCopy`. When `b` is a loop, the name `s-b-r` of its reviewer `r` is `KindReviewer` with
   `Task` set. The copies are made for every task of `st.Features`, also where `st.Expanded` no longer holds the
   foreach. So a line of an earlier expansion with the same tasks keeps its place.
4. The name is a key of `st.Attempts`, `st.Outputs` or `st.Summaries`, or an item of `st.Fanouts`, that is
   `<b>-<x>` with `b` the first body node of a `fanout` node `n` and `x` not empty. The place is `KindItem`, on `n`,
   with the item `x`. When two fanouts match, the one with the longer `b` wins.
5. The name is `<o>--shell-<x>` with `o` the `over` of a `fanout` node `n` and `x` not empty. The place is
   `KindShell`, on `n`, with the shell `x`.
6. Else the place is `KindNone`.

The rules read the run's own state and the graph. They do not guess a task from a prefix alone, as
`metrics.taskOf` does. `ygg metrics` and `ygg board` keep their own guesses in this slice (§7).

`Walk` makes the ids that `run.Setup.NodesFor` makes, without the realms: for a foreach node that `st.Expanded`
holds, the body once for each task of `st.Features`, each body node named `s-b`. A test holds `Walk` equal to
`NodesFor` on the fixture runs.

### 3.4 What the run view counts

**The order of reading.** The model reads `run.json` first, then the ledger. The engine writes the two at
different moments, so the ledger can hold a line that `run.json` does not show yet. The view takes the ledger's
lines as they are. It is then one event ahead of `run.json` at most, and it shows no state that never was.

**A run that counts on.** The run counts on when its state (§3.5, `run.state`) is `running`, `stopped`, `paused`
or `unknown`. A time of a run that counts on is still running: it has a `since`. A time of a run that does not
count on ends at the run's last line.

**The runs of a name.** The model splits the lines of each placed name into runs. A run has a start, an end or
none, an attempt and a result.

| Name | A run starts at | It ends at, with the result |
| --- | --- | --- |
| A session, or a node Odin runs | its `node_started` (attempt `a`) | its `node_finished` with attempt `a`: `finished`. For a `publish` node its `docs_published`, and for a `tasks` node its `tasks_ready`, with attempt `a`: `finished`, with their `ygg.result` as the note. Its `node_failed` with attempt `a`: `failed`. Its next `node_started`: `retried`. A later `run_failed`, `run_paused`, `run_resumed` or `run_started`: `stopped`. No end and the run's state is `running` or `unknown`: `running`. No end and any other state: `interrupted`, at the run's last line (a stopped run can hold a session with no end, for example after the spend journal could not be written) |
| A node skipped for its `when` | its `node_finished` with no `ygg.attempt`, whose `ygg.result` starts with `skipped:` | the same line: `skipped` |
| A gate, or a loop that gave up and waits | its `gate_pending` | `gate_approved`: `approved`. `gate_rejected`: `rejected`. No end: `waiting`. A `gate_auto_passed` is a run of no time with the result `passed` |
| A loop | the first `loop_attempt` line of attempt `a`; with no open run, a line of the loop or of its sessions, with the attempt of the last `loop_attempt` line before it (a resume in the ladder writes no `loop_attempt`) | the loop's `loop_attempt` with the result `passed`: `passed`. Its `escalation`: `gave-up`. The first line of attempt `a+1`: `sent-back`. A stop line, or no end, as for a session |
| A fanout | the first line placed on the fanout or its items after the end of its last run; a shell's line opens no run, since the engine draws the shells inside the outline's node, before the fanout starts | its `node_finished`: `finished`. A `run_failed` that names it: `failed`. A stop line, or no end, as for a session |
| A foreach | the first `task_started` of a task of the run | the last `task_done` or `task_blocked` of the run's tasks, when no task is `todo` or `doing`: `finished`. Else no end, as for a session |

The note of a run is the `ygg.result` of its end line, or its `ygg.note` for a gate; when that note is a
`ygg.decisions/v1` document, the note is the decision's own words. The model passes a note
through `metrics.Clean` and cuts it at 2,000 bytes.

**A node's state.** Each node has one state. The model gives it from `run.json`'s `position`, the walk of
`runmap.Walk`, the node's last run and the run's state. A node's walk range is the steps whose `ID`, `Top` or `Body`
is the node. A reviewer has the range of its loop. The first rule that matches gives the state.

1. The run waits at the node (`run.json`'s `pending` names it) and the status is `stopped`: `waiting`.
2. The run is paused at the node (`paused.node` names it): `paused`.
3. The node's last run is `running`: `running`. It ended `interrupted`: `interrupted`.
4. The node's range holds `position`. The run's status is `failed`: `failed`. The node is a reviewer that ran in
   the loop's attempt under way: `done`. Else `todo`.
5. The node's whole range is before `position`, or the run is `done`. The node's last run ended `skipped`:
   `skipped`. It ended `failed` or `gave-up`: `failed`. The node has no run: `skipped`. Else `done`.
6. The node's range is after `position`: `todo`. Its earlier runs stay in `runs`.

A frame (a loop, a `fanout`, a `foreach`) is `waiting`, `paused`, `failed`, `interrupted` or `running` when it, or a
node, a reviewer, an item or a task inside it, has that state, in that order. Else it takes its own state by the
rules above. A run of a frame with no end is `running` while the run counts on, and `interrupted` when it does not;
the rule of a session's run with no end (§3.4) is for sessions and nodes Odin runs only. A body node of a `fanout`
takes its fanout's state. The states of the copies of a task are in that task
(§3.5, `tasks`). An item of a fanout is `waiting` when `fanouts.<id>.blocked` names it. Else it is `running`,
`interrupted`, `failed` or `done` by its last run, and `todo` with no run.

**What a time counts.** A time is `{ms, since}` (§3.5). `ms` is what is counted up to the run's last line. A time
that still runs has `since`, and its total is `ms` plus the time from `since` to now. The page adds that part.

- A node's time is the sum of its runs: each from its start to its end. A gate's runs are its waits.
- A loop's time is the sum of its attempts, each from its start to its end.
- A task's time is from its first `task_started` to its last `task_done` or `task_blocked`. It still runs while the
  task is `doing` and the run counts on.
- The run's time is `metrics.Clock`'s `elapsed`: from the first line to the last `run_finished`, else to the last
  line. While the run counts on, it still runs from the last line.
- The time waiting for a person is `metrics.Clock`'s `approval_wait`. While the run waits at a gate, the open wait
  is added from its `gate_pending` to the last line, and it still runs from there.
- The time stopped is `metrics.Clock`'s `stopped`. While the run is paused, the open stop is added from its
  `run_paused` to the last line, and it still runs from there.
- Each node gives `first`, the start of its first run, and `last`, the end of its last run when it has ended. The
  page takes a stage's time from them: from the earliest `first` of the stage's nodes to the latest `last`, or to
  now while a node of the stage runs. The part of it that was a wait is the sum of the wait runs (`approved`,
  `rejected`, `waiting`) of the stage's nodes, the copies in its tasks included, whatever level the gate is at (a gate
  in a task of `tasks` counts for the stage of `tasks`); its rejections count the same nodes. When no stage holds
  `current`, its node stands for the stage and the top
  line says `Stage: <node id>`.

`metrics.Clock(events []gungnir.Event) metrics.Time` is the code of today's unexported `(*metrics.Run).clock`,
exported. `ygg metrics` calls it, and gives what it gives today. The run view calls it only with one line or more;
with no line, each of its times is `{ms: 0}`.

**What "sent back" counts.** A gate, or a loop that gave up, has `rejections`: its `gate_rejected` lines. A node has
`returns`: its `node_returned` lines. The two are never added.

**What runs now.** A session runs now when the run counts on, its state is `running`, and its last run is
`running`. There may be several: a `fanout` with `parallel` runs items side by side. A session under a loop also
gives the loop's attempt, its limit and the start of the attempt.

**What has no place.** Each name that `runmap` places nowhere is listed under `unplaced` with its lines. Lines with
no name and no task (run lines) are not names, and are not listed.

**The figures `ygg status` and `ygg metrics` already give.**

| Figure | Where it is worked out today | The run view |
| --- | --- | --- |
| The status, and `interrupted` when no process holds the lock | `printStatus` (`internal/cli/cli.go`), `run.Locked` | calls `lock.HeldOrUnknown` on the same file; a test holds the two equal |
| The node under way, its attempt, its role, its start | `metrics.Current` | its own reading of the same lines; a test holds them equal when one session runs |
| The usage and the spend | `printStatus`, from `State.Usage` | copies `State.Usage` |
| The count of tasks done, doing, to do and blocked | `printStatus`, from `State.Features` | counts `State.Features`; a test holds them equal |
| A loop's attempt, limit, phase, open findings, pass and escalation | `printStatus`, from `State.Loops` | reads `State.Loops` as `printStatus` does; a test holds them equal |
| The run's time, the time waiting for a person, the time stopped | `metrics.Collect`, `(*Run).clock` | calls `metrics.Clock`; a test holds the counted parts equal |
| The rejections | `metrics` `Interventions`, an item of kind `rejection` for each `gate_rejected` | a test holds each gate's count equal to the items that name it |

The tests compare on the fixture runs of §6. A test of `internal/cli` runs `ygg status` and `ygg metrics --json`
and builds the view of the same run.

### 3.5 `ygg.run-view/v1`

One run, as the page shows it. Go type `schema.RunView`. Every object of the schema sets
`additionalProperties: false`. A field the table marks *optional* is left out when it has no value.

| Field | Type | Meaning |
| --- | --- | --- |
| `run` | run | the top line |
| `pack` | pack | the pack the run pinned, and whether it is still the same |
| `nodes` | list of node | one for each node of the pinned graph that is not in the body of a `foreach`, and one for each reviewer of a loop among them, in the graph's order; empty when `pack.state` is `missing` or `refused` |
| `tasks` | list of task | the run's tasks, in `State.Features` order |
| `task_counts` | counts | `total`, `todo`, `doing`, `done`, `blocked`: integers |
| `sessions` | list of session | what runs now |
| `waiting` | waiting, *optional* | the gate the run waits at |
| `answers` | list of answer, *optional* | what the processes started by `api/approve` and `api/reject` printed (§3.8); left out when the run holds no answer log |
| `unplaced` | list of unplaced | the names with no place |
| `ledger` | ledger | what the model read of the ledger |

**run:** `id`; `graph` and `graph_version` (the pack's name and version); `mode`; `status`, an enum of `run.json`'s
statuses: `running`, `stopped`, `failed`, `paused`, `done`; `state`, an enum: `running`, `interrupted` (the status
is `running` and no process holds the lock), `unknown` (the status is `running` and the system cannot tell),
`stopped`, `failed`, `paused`, `done`; `lock`, an enum: `held`, `free`, `unknown`; `created` and `updated` (from
`run.json`); `started` and `last_event` (the times of the first and the last line), *optional* when the ledger has
no line; `time`, `waiting_for_person` and `stopped_time`, each a time (§3.4); `usage`, the fields of `gungnir.Usage`
(`in_tok`, `out_tok`, `cache_tok`, `turns`, `compactions` *optional*, `cost_usd`, `cost_estimated`, `billed_usd` *optional*); `paused`
*optional*: `node`, `reason` (cleaned), `since`; `error` *optional*: `run.json`'s `error`, cleaned; `position`, an
integer; `current` *optional*: the step of `runmap.Walk` at `position` as `{id, top, body, task}`, absent when
`position` is past the last step.

**pack:** `name`, `version`, `dir` (from `run.json`: `graph`, `graph_version`, `graph_dir`); `state`, an enum:
`same` (the pack loads, its version is `graph_version` and the SHA-256 of its graph file is `graph_sha256`),
`changed` (the pack loads and gives a map, and its version or graph file differ), `missing` (no folder, or no
`pack.yaml`), `refused` (the folder is there and gives no map: a link, a pack the contract refuses, a layout the
model does not map); `error` *optional*: the words of the reader for `missing` and `refused`, and for `changed` what
changed.

**time:** `ms`, an integer of 0 or more; `since` *optional*, a date-time.

**usage (of a run of a node, a node, an item, a task):** the fields of the head's `usage` (`in_tok`, `out_tok`,
`cache_tok`, `turns`, `compactions` *optional*, `cost_usd`, `cost_estimated`, `billed_usd` *optional*) and `sessions`,
the sessions it sums, and `local_sessions` *optional*, those a local model ran. Every figure is 0 or more. It is
*optional* on each of those four objects, and left out where no session is placed. The sessions are the lines that
`ygg metrics` counts, so the rows add up to it (the run's `run_finished`, `run_paused` and `run_failed` repeat the
run's totals and are not counted). A run of a node holds its own session's; a node's is the sum of its runs'; an
item's the same; a task's is the sum of its nodes' and items'. A loop, a `fanout` and a loop's `<loop>-checks`
carry none: the usage sits on `<loop>-implementer`, on each reviewer and on each item. `cost_estimated` is true when
any session summed is. A local session keeps the cost its line gives, which is 0 for a model with no bill. A line
whose `seq` was already counted is counted once. A session the view places nowhere is in no object: the placed usage
plus the usage of the `unplaced` names equals the ledger's total, and the view has no field for the second part.

**node:** `id`, the id the graph view gives it (a reviewer's is the loop's `SessionKey` of it); `state`, an enum:
`todo`, `running`, `done`, `failed`, `paused`, `waiting`, `skipped`, `interrupted`; `time`; `first` *optional* and
`last` *optional*, date-times; `runs`, a list of run; `rejections` and `returns`, integers; `loop` *optional*, for a
loop: `attempt` (`min(attempt, limit)`, as `ygg status`), `limit`, `phase` (`implement` or `ladder`), `open` (the
open findings), `passed` (boolean), `gave_up` *optional* (the escalation's reason); `items` *optional*, for a
`fanout`: a list of item; `shells` *optional*, for a `fanout`: a list of `{name, note}`, the note of the shell's
last `check_result`.

A loop also has two nodes of its own, `<loop>-implementer` and `<loop>-checks`, which follow the loop and come
before its reviewers, with the ids of a reviewer's form and no task prefix inside a task. The implementer's runs are the
loop's own session lines; its state is `done` when it finished in the attempt under way or the loop passed, `failed`
after a failed session, and `running` or `interrupted` from its last run. The checks' runs are the loop's
`check_result` lines, one each, finished when the result ends in `: exit 0` and failed otherwise; their state is
read from them and never from the loop's phase: `failed` when a check of the attempt under way failed, `done` when a
reviewer has begun in it or the loop passed, `running` when the implementer is done and the run is live, and
`interrupted` when it is not. A ladder that fails before a reviewer begins, with no failed check line, therefore reads
`interrupted`.

**run (of a node):** `attempt`, an integer, 0 when the line has none; `start`, a date-time; `time`; `result`, an
enum: `finished`, `failed`, `retried`, `stopped`, `interrupted`, `running`, `skipped`, `approved`, `rejected`,
`passed`, `waiting`, `gave-up`, `sent-back`; `note` *optional*.

**item:** `id`; `state`, an enum of the node's states; `attempt`, the item's `State.Attempts`; `time`; `runs`; `note`
*optional*, the note of its last run.

**task:** `id` (the plan's id), `slug`, `title`, `leaf` (the task's layer); `status`, an enum of
`schema.TaskStatus`: `todo`, `doing`, `done`, `blocked`; `why` *optional*, cleaned; `time`; `step` *optional*, the
body node of the step at `position` when that step is this task's; `nodes`, a list of node for the task's copies of
the body nodes, by the body node's id, and their reviewers, each by the loop's `SessionKey` of the reviewer in the
graph.

**session:** `name` (the ledger's name, cleaned); `box`, the graph view's id of its place; `task` *optional*, the
slug; `item` *optional*; `role`; `attempt` (the line's `ygg.attempt`); `since` (its `node_started`); `loop`
*optional*: `attempt`, `limit` and `since`, the start of the loop's attempt under way.

**waiting:** `node` (the gate's or the loop's id, a copy's in a task); `box`; `task` *optional*; `gate`, the kind of
approval point from `run.json`'s `pending_gate`; `since`, the time of the `gate_pending`; `file`, its
`ygg.ref.gate_file`; `text` *optional*, the file's bytes as UTF-8 text; `error` *optional*, why there is no text.

**answer:** `gate`; `verb`, `approve` or `reject`; `state`, `running` or `ended`; `since` *optional*, the time on the
separator line of the log; `text` *optional*, the last 8 non-empty lines the process printed, joined by line breaks,
each passed through `metrics.Clean`, with the project's path written `.` and the home folder `~`, at most 2000 bytes.
There is one answer for each gate, the last of its log, in the order of `since`. `state` is `running` only for the
newest, and only while the run's lock is held.

**unplaced:** `name` (cleaned); `count`, the number of its lines; `lines`, the first 50 of them, each
`{seq, event, time}`.

**ledger:** `lines`, the lines read; `unreadable`, the lines that do not parse, but a last line still being
written; `first_unreadable` *optional*, the line number of the first of them.

`RunView.Check()`, which `Decode` calls, refuses: a `state` of `stopped` with no `waiting`, and a `waiting` with
another state; a `pack.state` of `missing` or `refused` with nodes; and a node whose `state` is `running` while the
run's state is neither `running` nor `unknown`.

The schema file's `description` says what the document is and that it holds no pixel and no word of the page.
`schema.AboutContract` gives it, so the store's words hold it (slice-1 spec §3.8).

### 3.6 `ygg.run-list/v1` and the lock

The runs of one project. Go type `schema.RunList`.

| Field | Type | Meaning |
| --- | --- | --- |
| `project` | string | the project's folder, absolute |
| `runs` | list of entry | each folder of `.factory/runs` |

An **entry** is `id`, and then either `graph`, `graph_version`, `status`, `state` (the enums of §3.5), `created`,
`updated` and `live` (boolean: a process holds the run's lock); or `error`, for a folder the list cannot read: a name
that is not a run id, a `run.json` that is missing or does not parse, or a run of schema `ygg.run/v2`. The list
reads `run.json` loosely, as `metrics.loadRecord` does, so a run of a newer build is listed. The run view reads it
with `run.LoadState`, and refuses what `ygg status` refuses.

**Order.** First the entries whose state is `running`. Then `stopped` and `paused`, which wait for a person or for
the provider. Then `unknown` and `interrupted`. Then `failed` and `done`. In each group the newest `updated` comes
first. The entries with an `error` come last, by name.

**The lock.** `lock.HeldOrUnknown(path string) (held, known bool)` is `lock.Held`'s code with a second result:
`known` is false when `/proc/locks` cannot be opened. `lock.Held` gives `held`, as today. The run view and the list
call it on `<run>/lock`. They stat the file and never open it.

### 3.7 Reading a run folder

- **The allowlist.** In a run folder, the model opens `run.json`, `ledger.jsonl` and the one file of `gates/` that the
  last `gate_pending` of the waiting node names, when the run waits, and each `answer-<gate>.log` of the run's own
  folder (the last 64 KiB of it; a link, a folder, a larger file or one with no separator line is skipped). It stats
  `lock`. It opens no other file and
  lists no other folder but the run's own, to find the answer logs. The list reads the folder `.factory/runs` and each run's `run.json`, and stats each `lock`.
- **The pinned pack.** The model reads `graph_dir` only through slice 1's reader: `graphmap.GraphText` and
  `schema.ParseGraph` for the graph, and `graphmap.Build` for the map. It reads no other path that a file of the run
  names. `graph_dir` MUST be absolute and MUST NOT be a symbolic link, else the pack is `refused`.
- **Links.** The model looks at each part of a path with `Lstat`, from the project down, through an `os.Root`, before
  it opens the file, as `graphmap.ReadFile` does. A symbolic link at any part is an error, and nothing behind it is
  read. A gate file named by a path that is not local to `gates/` is not read.
- **Limits.** `run.json`: 16 MiB. The ledger: 64 MiB in all, and 1 MiB for one line; a longer line counts as
  unreadable. A gate file: 1 MiB; a larger one gives `waiting.error` and no `text`.
- **The incremental read.** A `runview.Reader` keeps, for each run it read, the ledger's device and inode, the offset
  after the last whole line, the parsed events and the count of unreadable lines. A new request reads from that
  offset to the end. A last line with no line break is not read until it is whole. When the file is shorter than the
  offset, or is another file, the reader reads it again from the start. It keeps at most 16 runs and drops the one
  read longest ago. The view is built again from the kept events for each request.
- **What does not parse.** The live view does not verify the ledger's hash chain, as `ygg status` does not. A line
  that does not parse as an event is skipped and counted in `ledger.unreadable`. The page says that `ygg metrics`
  verifies the ledger.

| What the request finds | The answer |
| --- | --- |
| An id that is not a run id, or no such run folder | `404` with `{"error": text}` |
| No `run.json` | `404` |
| A `run.json` over the limit, that does not parse, of another schema, or of `ygg.run/v2` | `422`, with the words of `run.LoadState` |
| A link at any part of the run's path, or of `run.json` or `ledger.jsonl` | `422` |
| No `ledger.jsonl` | `200`, a view with no lines |
| A ledger over 64 MiB | `422` |
| A last line still being written | `200`; the line is read on a later request |
| A line that does not parse | `200`; counted in `ledger.unreadable` |
| A pinned pack that changed | `200`; `pack.state` is `changed`, and names with no place are in `unplaced` |
| A pinned pack that is gone, or gives no map | `200`; `pack.state` is `missing` or `refused`, and `nodes` is empty |
| A view that does not validate | `500` with `{"error": text}` |

### 3.8 The server's routes

New routes, under `/g/<key>/`, with the guards of the slice-1 spec §3.5: the host, the key, the
headers, and `GET` only, but for the two routes that write below.

| Route | Answer |
| --- | --- |
| `/g/<key>/api/runs` | `ygg.run-list/v1` of the project the command names |
| `/g/<key>/api/run?id=<run id>` | `ygg.run-view/v1` of that run |
| `/g/<key>/api/view?run=<run id>` | `ygg.graph-view/v1` of the pack the run pinned |
| `POST /g/<key>/api/approve?run=<run id>` | `202 {"run","gate","started"}`; body `{"gate","note"?}` |
| `POST /g/<key>/api/reject?run=<run id>` | `202`, as above; body `{"gate","reason"}` |

- `id` and `run` are run ids, compared with `run.ValidID` and never joined to a path before that. A missing or
  repeated value is `404`. `api/view` takes `pack` or `run`, not both.
- `api/view?run=` gives `graphmap.Build` of `graph_dir`: the contract part of the verdict only, with no `machine`
  part, since a run's pack was judged when the run started. A pack that is gone is `404`. One that gives no map is
  `422`, as for a pack of the store.
- Every answer of `api/runs` and `api/run` validates against its schema before it is sent, as `api/view` does.
- `Options` gains `Project string`, the absolute project folder. The server has one `runview.Reader`.
- **The two routes that write.** `api/approve` and `api/reject` start `ygg approve` or `ygg reject` as a detached
  process, in its own process group, with the project, the run and the gate, and answer `202` at once: the engine
  never runs in the request, and the process outlives the server. The body is JSON of at most 64 KiB with no unknown
  field. The refusals, in this order: `403` for an `Origin` that is not the server's, a `Sec-Fetch-Site` of
  `cross-site` or a content type other than `application/json`; `404` for an unknown run; `400` for a body that does
  not parse; `422` for an empty gate, a reject with a blank reason, or a note or reason with a control character or a
  line break (the command's rule: one line); `409` when no gate waits, when the gate is not the pending one, when
  another process holds the run's lock, or when an answer for the run is already under way (so two answers to one gate
  start one process). A refusal answers `{"error": text}` and starts nothing; `405` answers any other method.
- **What the process printed** goes to `answer-<gate>.log` in the run's folder, appended after a line
  `--- <verb> <time>`, with mode `0600`, never through a link, at most 32 KiB of each answer, and cut to 64 KiB
  when a new answer starts. The view reads it as `answers`.
- The `202` body is built in code and has no schema in gungnir, so the rule that every answer validates does not hold
  for these two routes.

### 3.9 The live refresh

- The page asks `api/run` again every 3 s while `run.state` is `running`.
- It asks every 15 s while the state is `stopped`, `paused`, `interrupted`, `failed` or `unknown` (`ygg resume` can
start a failed run again).
- It stops asking when the state is `done`, and says so in the top line.
- It asks `api/runs` again every 15 s while the list of runs is shown.
- An answer that fails does not stop the asking. The page shows the error and keeps the last view.
- Between two answers, the page counts each time that has a `since` once a second, from its own clock.

### 3.10 The page

The page of slice 1, as the slice-1 spec §3.6 gives it with **Stages**, **Two levels**, **Fit is a toggle** and
**The legend**, gains a run mode. `watch.js` holds what the page shows of a run, as `pick.js` holds what a pick
says: a plain script with nothing of the browser, which sets `globalThis.YggWatch` and is tested in Node.

| Function | Gives |
| --- | --- |
| `YggWatch.total(time, now)` | the milliseconds of a time at `now` |
| `YggWatch.every(view)` | the milliseconds to the next request, or 0 to stop (§3.9) |
| `YggWatch.top(view, layout, now)` | the top line: the run, its graph, its state, its time with the wait, the spend, the time since the last event, the stage of `current`, the task counts |
| `YggWatch.marks(view, layout, task, now, open)` (`open`: the layout with nothing closed, for the kinds) | for each box of the layout: its state, its time, and its words, such as `attempt 2 of 3`, `sent back 1×` or `5 of 11` |
| `YggWatch.rows(view, what, now, id, task)` (`id`: the picked node or fanout; `task`: the picked task) | the rows of a table: `tasks`, `items` of a fanout, `runs` of a picked node, `sessions`, `unplaced` |

- **The list of runs.** With a project, the page lists its runs beside the list of packs, in the order of §3.6. An
  entry with an `error` shows it. A pick opens the run. A button leaves the run mode.
- **The map of a run** is the map of `api/view?run=`. The realm preview is hidden in the run mode. A notice under
  the top bar says when `pack.state` is `changed`. For `missing` and `refused` there is no map, and the notice gives
  `pack.error`.
- **The marks.** Each box shows its state as a mark and a word, never by colour alone. A closed frame and a closed
  stage show the state of what they hold, with the order of §3.4. A stage's time is worked out from `first` and
  `last` (§3.4). The legend has an entry for each state. A mark's words go in this order: the state, `sent back N×`
  when a gate rejected, the time, the wait. When the room is short, the wait goes first, then the time; the state and
  the rejections are never cut. A stage or frame with done and to-do nodes and nothing under way says `to do` and adds
  `N of M done`.
- **A task.** The tasks table lists each task with its status, step, attempt and time. A picked task shows its own
  states on the body of the `foreach` frame. With no task picked, the body shows the task that is `doing`, or no
  states when none is.
- **The items** of a fanout are a table of the same kind, with each item's state, attempt, time and note.
- **A pick** shows the fields of slice 1, and under them the node's runs: attempt, start, time, result and note.
- **A gate that waits** shows `waiting.text` in the side panel, as text, with `waiting.file` as its name.
- **Running now** lists each session: the task or item, the node, the role, the attempt and the times.
- **What has no place** is a table under the map, with each name and its lines.
- **Unreadable lines.** When `ledger.unreadable` is more than 0, a notice gives the count and says that
  `ygg metrics` verifies the ledger.
- **Text from a run is never markup.** The page writes every name, note, reason and gate text with `textContent`.

## 4. Acceptance criteria

1. `Validate(ContractRunView, …)` accepts the view of each fixture run. It refuses an unknown key, a node state
   outside the enum, and a time with a negative `ms`. `RunView.Check()` refuses each case §3.5 names.
2. `Validate(ContractRunList, …)` accepts the list of a project with each fixture run and a folder that is not a
   run. It refuses an entry with `error` and `status` together.
3. On each fixture run, every name of the ledger is placed by `runmap` or is in `unplaced`. A test counts the lines
   of both and finds the ledger's count of named lines (design §8, criterion 3).
4. On each fixture run, `runmap.Walk` gives the ids of `run.Setup.NodesFor`, in order.
5. For each id the engine makes in a fixture run (`plan.Expand`'s ids and reviewer keys, the items' session keys,
   the shells' keys), `Place` gives back the node, the task, the reviewer, the item or the shell it was made from.
6. On the fixture runs, each figure of the table in §3.4 is equal to what `ygg status` and `ygg metrics` give for
   the same run (design §8, criterion 2).
7. The run stopped at a gate shows the gate `waiting`, and `waiting.text` is the bytes of the gate file. The finished
   run shows every node's last state, and `YggWatch.every` gives 0 (design §8, criterion 4).
8. Building the view and the list of every fixture run, and serving them, changes no byte and no name of the run's
   folder. A test hashes the folder before and after (design §8, criterion 5).
9. The model opens no file of a run folder but `run.json`, `ledger.jsonl` and the waiting gate's file, and stats
   only `lock`. A test records every path the package opens (design §8, criterion 6).
10. A second request after `n` new lines reads only the bytes of those lines. A last line written in two parts is
    read once, when it is whole, and is never counted unreadable.
11. A line that does not parse is counted in `ledger.unreadable`, and the lines after it are read.
12. A link at the run folder, at `run.json`, at `ledger.jsonl` or at the gate file is refused, and nothing behind it
    is read. A `graph_dir` that is a link gives `pack.state` `refused`.
13. On the parallel fanout run cut after two `node_started` lines of items, with the lock held, `sessions` holds
    both items.
14. A second client, a Go test that uses only `api/runs`, `api/run` and `api/view?run=`, lists the runs, opens each,
    and validates each answer. Another host, another key and another method are refused.
15. `YggWatch.marks` gives a mark to every box of the layout of each fixture run's pack, with its stages closed and
    open. The legend has an entry for every state.
16. On a live run of `voluspa/software`, the founder says with no terminal open: the run's status and stage; how
    many tasks are done, running and to do; which sessions run now and at which step; each loop's attempt and each
    gate's count of rejections; and the time of the run, of each stage, of a task and of the attempt under way
    (design §8, criterion 1). The founder then reads the same run when it is finished.

## 5. Security considerations

- The server keeps slice 1's guards: `127.0.0.1` only, its own host names, the key in the address, `GET` only but for the two
  routes of §3.8, the headers and the content security policy of the slice-1 spec §3.5. The page asks no other host.
- The server reads, and it writes only through the two routes of §3.8: each starts a command, and the command takes
  the run's lock, never the server. The server itself writes one file, the answer log in the run's folder. A request
  from another origin cannot approve or reject: the origin, the fetch site and the content type are checked, and the
  page is served on this machine only.
- In a run folder it opens only the files of §3.7. It never reads a `grade` folder, `grade.log`, `score.json`,
  `judgements.json`, `record.json`, `report.md`, `outputs/`, `transcripts/`, `logs/`, `renders/`, `scratch/`,
  `snapshot/`, `sandbox/`, `home/`, `release/` or `grader/`. It never reads `factory.env` or the spend journal, and
  it reads no file that `run.json` names but the pinned pack, through slice 1's reader.
- A request names a run by its id, never by a path. The id is checked with `run.ValidID` before it is joined to a
  path. A gate file is found from the ledger's line, inside `gates/`, and a link is not followed.
- Every limit of §3.7 holds before a byte is parsed.
- A gate's text, a note, a reason and a summary are text an agent or a person wrote. The page writes them as text,
  and the model cleans each one-line text with `metrics.Clean`.
- The ledger is not verified by the live view (§3.7). The view is not evidence: `ygg metrics` is.

## 6. Testing approach

- **The fixture runs.** `runviewtest` makes each run at test time with the real engine (`run.Start`,
  `engine.Advance`, `engine.Approve`, `engine.Reject`) and Odin's scripted agent, on the `toy` packs of
  `odin/testdata` and on packs the helper writes in a temporary folder. It uses no real agent, no network, and no
  name of a real company. Each helper returns the project, the run's id and folder, and the ids of `NodesFor`:
  - `Gate`: `toy`, step by step, stopped at `design-gate`.
  - `Done`: `toy`, with `spec-gate` rejected once and every gate approved, to the end.
  - `Loop`: `toy-loop`, whose reviewer raises a blocker in attempt 1, so the loop passes in attempt 2; stopped at
    `feature-gate`.
  - `Tasks`: `realms/midgard-toy` with `realms-scripts/gallery.yaml`, step by step, stopped at the `feature-gate`
    of the second task, so one task is done, one is doing, and the others are to do.
  - `Fanout`: a pack of `spec`, `ui-outline`, `ui-recipes` and a `ui-design` fanout of three screens with
    `parallel: 2` and `render: skip`, then a `ui` gate, with a UI realm and a design input. The documents its
    script answers are files of `runviewtest/testdata`.
  - `Resumed`: `toy` with `script-hang.yaml`, whose process is stopped in the first session of `build`, then
    opened again and advanced.
  - `Cut`: a copy of a fixture run whose ledger is cut after a given line and whose `run.json` status is set to
    `running` with `State.Save`: a process killed in a session.
- Go tests for `runmap`, `runview`, the server and the command, each test first. The fixtures import the engine,
  so the tests of `runmap`, which the engine may import later, use them from the external test package
  `runmap_test`.
- `watch.js` is tested by a Go test that runs it in Node on the views and layouts of the fixture runs, built at test
  time, and skips where Node is not installed, as the layout tests of slice 1 do.
- The drawing and the live refresh are checked by hand on a real run (criterion 16).

## 7. Decisions

- **Decided 2026-12-09:** the place of a name is the package `internal/runmap`, with `New(g, st)`, `Place(name)` and
  `Walk()`. It takes `*run.State`, so `metrics` and `tracker` can call it later without a cycle. The key builders
  (`plan.Expand`, `engine.sessionKey`, `engine.shellKey`) stay where they are, and criterion 5 holds the two
  directions together. If this is wrong, the cost is a fourth copy of the naming rules until the backlog line that
  moves `ygg metrics` and `ygg board` to `runmap` also moves the builders.
- **Decided 2026-12-09:** the pack check compares the version and the SHA-256 of the graph file, not the hash of the
  whole pack (design §5.1). The whole pack's hash, `realm.Hash`, reads every file of the pack and asks git, which
  §6.6 of the design forbids the server. The map depends on the graph file only. If this is wrong, a run whose
  prompts changed and whose graph file did not shows `same`.
- **Decided 2026-12-09:** stages stay the page's, as the slice-1 spec decided. The run view gives each node's
  `first`, `last` and time, and `watch.js` works out a stage's state and time from the layout's stages. If this is
  wrong, a stage figure is computed in the page, and its test is in Node.
- **Decided 2026-12-09:** a time is `{ms, since}`. The view does not depend on the moment it is built, so a test
  compares it whole, and the page counts a running time from its own clock. The server and the page run on the same
  machine. If this is wrong, the page shows a time off by the difference of two clocks.
- **Decided 2026-12-09:** a waiting gate's text is in the run view, not on a route of its own. Only one gate waits
  at a time, and the file is at most 1 MiB. If this is wrong, the view is larger while a run waits.
- **Decided 2026-12-09:** the map of a run comes from `api/view?run=`, a value of the route slice 1 has. The page
  draws a run's map with the code that draws a pack's. The verdict has no machine part there.
- **Decided 2026-12-09:** a node has eight states: the six of the design, `skipped` (a node skipped for its `when`,
  or passed over when a task was given up) and `interrupted` (the node a killed process left). Showing either as
  `done` or `running` would say what did not happen.
- **Decided 2026-12-09:** `lock.HeldOrUnknown` gives a third answer, since `lock.Held` says "not held" when it cannot
  read `/proc/locks`. The design asks the page to say it cannot tell.
- **Decided 2026-12-09:** the page asks every 3 s while a run runs and every 15 s while it waits, as `ygg status
  --watch` asks every 2 s by default. If this is wrong, a long ledger costs one read of its new bytes each time.
- **Decided 2026-12-09:** a run is `live` in the list when a process holds its lock. The list puts the running runs
  first, then the ones that wait for a person or the provider.
- **Decided 2026-12-09:** the fixture helpers are an exported package, `internal/runview/runviewtest`, as
  `tree/treetest` and `task/tasktest` are, because a test helper of another package cannot be imported. Only tests
  import it.
- **Decided 2026-12-09:** `ygg graph` with no argument and no `graphs` section serves the page when the project has
  runs. A person who watches runs needs no pack store.
- **Decided 2026-12-09:** `metrics.Clock` is exported, and the run view calls it. The time waiting and the time
  stopped are then the code of `ygg metrics`, not a copy.
- **Decided 2026-12-09:** a run that does not count on, failed or interrupted, ends its open times at its last line.
  A run that failed last night does not grow in time.
- **Decided 2026-12-09:** the marks of the states keep the identity rules of the slice-1 spec §3.7. Each state is a
  glyph and a word. `accent` with `on-accent` marks `waiting`, an approval point. `crit` marks `failed` and
  `interrupted`, which a person acts on, as a notice. `muted` marks `todo` and `skipped`. `text` marks `running` and
  `done`. `ok` and `warn` stay the verdict's.

## 8. Where this spec differs from the design doc

- The pack check is on the graph file, not on the whole pack (§7). The design's §5.1 and §6.6 ask for both, and the
  code allows only one without reading more of the pack than slice 1's reader reads.
- A node has two more states than the design lists (§7).
- `ygg graph` with no argument starts in a project with runs and no `graphs` section (§3.1). The design does not
  say, and slice 1 refused it.
- `ygg.task.id` carries a task's slug, not the plan's id of the task. The design's §4 reads as if it carried the id.
  `runmap` matches the slug.
- A `fanout` writes no `node_started` line. Its run starts at the first line of the fanout or of its items (§3.4).

## 9. The check by hand

On 2026-12-09 the founder used the page of this slice on a live run of `voluspa/software`, from the run list and
with `--run`, and counted criterion 16 as passed. Slice 4 is done. What the founder asked for while using it was
about the map's controls, not the run: it is in the slice-1 spec (§3.6, criteria 19 and 20, tasks GE-T25 to
GE-T27). What this slice leaves out is backlog B-311 to B-313.

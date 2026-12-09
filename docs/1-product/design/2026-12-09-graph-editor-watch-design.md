---
title: Graph editor, a run on the map, design doc
status: implemented
date: 2026-12-09
related: [2026-12-08-graph-editor-design.md, ../../2-engineering/specs/2026-12-08-graph-editor.md, ../../2-engineering/specs/2026-12-09-graph-editor-watch.md, ../../2-engineering/plans/2026-12-09-graph-editor-watch/plan.md, ../../2-engineering/backlog.md, ../../3-using/how-to/see-a-graph.md]
style: direction
---

# Graph editor, a run on the map, design doc

| | |
| --- | --- |
| **Status** | Draft, for the founder to accept |
| **Author** | the founder, with Claude Code (Opus 5.5), from a brainstorming session held 2026-12-09 |
| **Within** | the [graph editor design](2026-12-08-graph-editor-design.md), §8 "A run on the map". This is its fourth slice, **watch**. It does not wait for slices 2 and 3 |
| **Replaces** | the sketch in backlog item [B-242](../../2-engineering/backlog.md#b-242-a-person-cannot-see-where-a-run-is-on-its-graph), which this document takes over |
| **Engineering specs** | one spec, then one plan |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

Each choice below is marked. **Decided** is the founder's, said in the session. **Proposed** is the author's
call, with its reason, for the founder to accept or change with this document.

## 1. Summary

An operator sees a run on the map of its graph. `ygg graph`, started in a project, lists the project's runs. A
picked run shows on the map which nodes are done, which run now and which wait, with the attempt of each loop,
the times each gate sent the work back, and the time spent in the run, in each stage, in each task and in the
attempt under way. A list beside the map names the sessions that run now. The page asks again every few seconds
while the run is live.

The page changes nothing: it does not approve, reject, resume or stop a run. Odin builds one typed document from
what the run already wrote, and the page draws it.

## 2. Why

- **A run's progress is text only.** `ygg status <run> --watch`, `ygg board` and `ygg metrics <run>` each give a
  part. None shows where the run is on its graph.
- **The founder has a run under way and cannot see it** (2026-12-09). On 2026-12-07 the founder followed a run of
  40 minutes and had to ask a session for its state, which the session read from the ledger with a script.
- **The map exists now.** Slice 1 draws a graph with its stages, loops, gates and ways back. A run is the same
  picture with a state on each part.

## 3. Goals, non-goals and anti-goals

### 3.1 Goals

What the founder asked to see (**Decided**, 2026-12-09):

1. The state the run is in: its status, the stage it is in, and the state of each node.
2. The number of tasks so far: done, running, blocked and still to do, out of the tasks the plan made.
3. The tasks and sessions that run now, each with the step it is in.
4. The retries: the attempt of each loop against its limit, and the times each gate sent the work back.
5. The elapsed time at each level: the run, a stage, a node, a task, and the attempt under way.

What the author adds (**Proposed**):

1. A finished run shows the same way as a live one. Both come from the same records, and a run that failed last
   night is the one a person most wants to read.
2. The gate a run waits at shows the text a person reads there, and the commands to decide, as text.
3. The spend so far, from `run.json`, and the time since the run's last event, in the page's top line.

### 3.2 Non-goals

- **Another device.** The page serves on this machine only (**Decided**, 2026-12-09: "this machine is enough for
  the first version"). A phone needs a server that other machines reach, which is a security decision of its own.
- **Acting on a run.** No approval, rejection, resume, stop or retry from the page. The page shows the command.
- **Transcripts and logs.** The page does not show what a session said or a check printed. They can hold what a
  person pasted or a tool printed, and serving them is a decision of its own.
- **The kept pictures of a measured check, and a quiet stretch judged against a role's `inactivity`.** B-242
  named both. They are later work, each a backlog line when this is accepted.
- **The spend against the cap of `budget.per_run`.** `ygg status` works it out from `factory.yaml` and the spend
  journal, which are outside the run's folder. The page shows the spend alone.
- **Comparing runs, and figures over many runs.** `ygg metrics` does that.

### 3.3 Anti-goals

- The page shows a figure that `ygg status` or `ygg metrics` gives differently for the same run.
- The page works a run's state out by itself: it reads a session's key, counts events or applies a rule of the
  engine.
- Watching a run slows it, blocks it or changes a file of it.
- The server reads a `grade` folder, a `grade.log`, a score's scenarios or `factory.env`.
- A session or a task the page has no place for is dropped without a word.

## 4. Context: what a run leaves on disk

Read in `odin` at `d5dceb9`. A run is the folder `<project>/.factory/runs/<run id>/`.

- **`run.json`** (Odin's `run.State`, `ygg.run/v3`) is the run's state now: its status (`running`, `stopped`,
  `failed`, `paused`, `done`), the pack it pinned (name, version, folder and hashes), the gate it waits at, the
  attempts of each node, each loop's record (attempt, limit, phase, open findings, escalation), the tasks the plan
  made with each one's status, each fanout under way, and the usage so far.
- **`ledger.jsonl`** (Gungnir's `Event`, `ygg.ledger/v1`) is what happened, one line for each event, each with its
  time: a node started, finished or failed; a loop's attempt; a check's result; a gate that waits, is approved,
  rejected or passed by itself; a task started, done or blocked. Every time on the page comes from here.
- **`gates/<node id>-<attempt>.md`** is the text a person reads at a gate.
- **A line of the ledger does not always name a node of the graph.** A plain node is named by its id. A loop's
  reviewer is `<loop id>-<reviewer id>`. A task's node, after the plan expands a `foreach`, is
  `<task slug>-<body node id>`. A `fanout` item is `<body node id>-<item id>`. A shell drawn alone is
  `<outline id>--shell-<name>`. Odin builds each of these keys in its own place, and no function of Odin gives the
  node of the graph back from a key. `ygg metrics` and `ygg board` each guess a part of it by prefix. Some lines
  also carry the task's id (`ygg.task.id`): a merge, a pointer move, a return. A session's lines do not.
- **Nothing typed gives a run's state.** `ygg status` prints text. `ygg metrics --json` gives `ygg.run-record/v1`,
  which is figures for the whole run and for each task, with no time for a node and no list of a loop's attempts.
- **Tasks run one after the other; a `fanout` can run several sessions side by side** (`parallel`). So "what runs
  now" is one or several sessions.

## 5. The tool, as the operator meets it

### 5.1 Starting it

- `ygg graph`, in a project, serves the page as today and adds a list of the project's runs, the live ones first.
  (**Proposed**: the founder said "visualize the odin runs", so the page offers the runs.)
- `ygg graph --run <run id>` opens the page on that run. `--project <folder>` names the project, as it does for
  `ygg status`.
- A run shows on **the pack it pinned**, from the folder `run.json` names, not on the pack picked in the store.
  When the pack on disk no longer matches the hash of the whole pack that the run recorded, the page says so at
  the top and still draws the map. When the folder is gone or holds no pack that loads, the page says so and
  shows the run's top line and tables with no map. (**Proposed.**)

### 5.2 What the page shows

```text
Run 20261209-014602 · software 3 · running · 1h 52m (9m waiting for a person) · 4.10 USD · last event 12 s ago
Stage: tasks, for 47m        Tasks: 5 done · 1 running · 0 blocked · 5 to do (of 11)

[design ✓ 6m] → [spec ✓ 14m · sent back 1×] → [ui ✓ 21m] → [plan ✓ 9m] → [tasks ● 47m · 5 of 11] → grade → retro

Running now
  T06 checkout form    implement · attempt 2 of 3 · 8m in this attempt · 19m in the task
```

- **The top line** gives the run, its graph, its status, the time since it started, the spend and the time since
  its last event. A run whose status is `running` with nobody holding its lock says `interrupted`, as `ygg status`
  does. A paused run says why and since when.
- **The map.** Each node is in one state: to do, running, done, failed, paused or waiting for a person. Paused is
  the node a paused run names. The state is a mark and a word, not a colour alone. A node that ran shows its
  time. A loop shows its attempt and limit and its open findings. A closed stage or frame shows the state of what
  is inside it: running when a node inside runs, done when all are done.
- **What "sent back" counts.** A gate shows how many times a person rejected at it: the `gate_rejected` events of
  that gate. A node that sent the work back by itself (`node_returned`, as a merge that fails does) shows that
  count under its own word. The two are never added. (**Proposed.**)
- **What a time counts** (**Proposed**; `ygg metrics` has no time for a node, a stage or an attempt, so these are
  new figures):
  - A node's time is the time it worked: each start to its finish, added up over its runs.
  - A gate's time is the time it waited for a person.
  - An attempt's time is from the attempt's start to its end, or to now.
  - A task's time is from the task's start to its end, or to now.
  - A stage's time is the clock's: from the first start of a node in it to the last finish, or to now. It
    includes the wait at its gate, and the page says how much of it was that wait.
  - The run's time is the clock's, from its first start. Beside it the page gives the time waiting for a person
    and the time stopped, which are the figures of `ygg metrics`.
- **The tasks of a `foreach`.** The graph draws the body of `tasks` once, and a run makes one copy for each task.
  The frame shows the counts. A table in the side panel lists the tasks, each with its status, the step it is in,
  its attempt and its time. A picked task shows its own states on the body of the frame. With no task picked,
  the body shows the task that runs now. (**Proposed.**)
- **The items of a `fanout`** are a table of the same kind: each item with its attempt and its result.
- **A pick.** A picked node shows the fields it shows today, and under them what the run did there: each time it
  ran, with its attempt, its start, its time and its result.
- **A gate that waits** shows its text in the side panel. The text is the gate's file that the ledger's last
  `gate_pending` line names. That file already ends with the commands to decide, so the page works none out.
- **Running now** lists each session under way: the task or item, the node, the role, the attempt and the time.
- **What has no place.** A name of the ledger that Odin maps to no node is listed under the map with its events.

### 5.3 A live run

The page asks the server again every few seconds while the run's status is `running`, and less often while it
waits for a person. It stops when the run is done or failed. A time that runs is counted by the page between two
answers, from the start the document gives. A last line of the ledger that is half written is not an error.

## 6. How it is built

### 6.1 Approaches

1. **Odin builds a typed run view and the page draws it on the map. Picked** (**Decided**, 2026-12-09). The rules
   stay in Go, where a test holds them to `ygg status` and `ygg metrics`. It costs the mapping of §4 and a new
   contract.
2. **A dashboard of tables with no map.** About half the work, since it skips the mapping onto nodes. It gives the
   figures and not the picture, and most of it is redone when the map comes.
3. **The page reads `run.json` and the ledger and works the state out.** Dropped: it puts the engine's rules in the
   browser's script, which slice 1 keeps free of any rule.

### 6.2 The seam stays

The three parts of the first design (§7.2 there) keep their places.

1. **The run's model** (Go, in Odin). It reads a run's folder and gives the *run view*: one document with the
   run's top line, a state for each node of the pinned graph, each loop's attempts, each gate's decisions, the
   tasks and items, the sessions under way, and what it could place nowhere. It carries no pixel and no word of
   the page. Its schema lives in Gungnir, as the map's does (**Proposed**).
2. **The server** gains two read routes: the list of the project's runs, and one run's view. It has no route that
   changes a run.
3. **The page** draws the run view on the map it already lays out, and holds no rule of a run.

### 6.3 One place maps a key to its node

Odin gains one function that gives, for a name of the ledger, the node of the graph and what it is there: the
node itself, a reviewer of a loop, a task's copy of a body node, an item of a `fanout`, or a shell. It is built
from the run's own state (the tasks, the expanded nodes, the fanouts) and from the task's id where a line
carries one, not by a guess on the name alone. The spec says, from the engine's code and with a test on the
fixture runs, which name each kind of line carries. The run view uses it. (**Proposed**: `ygg metrics` and `ygg board` keep their own guesses for now; moving them to this
function is a backlog line, so this slice changes no figure they print.)

### 6.4 The same figures as the terminal

Where `ygg status` or `ygg metrics` already works a figure out (the node under way and the time in it, the
usage, the task counts, a loop's attempt and phase, the time waiting for a person and the time stopped), the run
view calls the same code or a test holds the two equal on the fixture runs. `ygg status` names one node under
way. The run view names every session under way, so a parallel `fanout` shows them all; with one session the
two agree.

### 6.5 Reading a run that is being written

- The server only reads. It takes no lock of the run and writes nothing in its folder.
- It reads `run.json`, `ledger.jsonl` and the gate files the ledger names, and nothing else of the folder. It
  refuses a link at any part of a path and reads up to a fixed size, as the prompt route of slice 1 does.
- It asks whether the run's `lock` is held, as `ygg status` does, and does not read the file. Where the system
  cannot tell, the page says that it cannot tell, not that the run is interrupted.
- An answer must not read the whole ledger again each time the page asks.
- The live view does not verify the ledger's chain, as `ygg status` does not. `ygg metrics` stays the command that
  verifies. (**Proposed.**)
- `run.json` and the ledger are written at different moments. The view may be one event behind; it must not fail
  or show a state that never was.

### 6.6 Safety

The page keeps what slice 1 has: `127.0.0.1` only, the key in the address, no request to another host, text from
a run written as text and never as markup. A gate's text, a summary and a finding are text an agent wrote.

`run.json` names the pinned pack's folder, and `run.json` is a file a run wrote. The server reads that folder with
the reader of slice 1 and its limits: it parses a pack and nothing else, and refuses a link. It reads no other
path that a run's file names. (**Proposed.**)

## 7. Order of the work

1. **Gungnir:** the run view's contract and its schema.
2. **Odin, the model:** the function of §6.3, the run view, and the fixture runs.
3. **Odin, the server:** the two routes.
4. **Odin, the page:** the list of runs, the states on the map, the top line, the tables, the live refresh.
5. **The founder checks by hand** on a real run, live and finished.

Parts 1 to 3 touch no file of the page, so they can start while the stages of slice 1 (tasks GE-T22 to GE-T24)
are still being built. Part 4 starts after the stages are merged, since a stage's state and time are drawn on
them.

## 8. Success criteria

1. On a live run of `voluspa/software`, the founder says with no terminal open: the run's status and stage; how
   many tasks are done, running and to do; which sessions run now and at which step; each loop's attempt and each
   gate's count of rejections; and the time of the run, of each stage, of a task and of the attempt under way.
2. On the fixture runs, each figure the run view shares with `ygg status` and `ygg metrics` is equal to theirs. A
   test compares them.
3. Every name of a fixture run's ledger is placed on a node or listed as not placed. A test counts them.
4. A run that stops at a gate shows the gate as waiting, with its text. A run that finished shows every node's
   last state and stops asking.
5. Watching changes no byte of the run's folder. A test hashes the folder before and after.
6. The server opens no file of a run outside `run.json`, `ledger.jsonl` and `gates/`, and asks only whether the
   `lock` is held. A test holds it.

## 9. Left to the builder

- The names of the package, the routes and the document, and the document's exact shape.
- How often the page asks, and how the server keeps an answer cheap for a long ledger.
- The marks of the states, within the design system and its contrast pairs in both modes.
- How the fixture runs are made. The scripted agent and the `toy` packs of Odin's tests already give a run that
  stops at a gate, with no real agent and no brand of a real company.

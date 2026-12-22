---
title: Build a process from parts
status: draft
date: 2026-12-10
style: procedure
related: [../../2-engineering/specs/2026-12-09-process-library.md, ../../1-product/design/2026-12-09-process-library-design.md, ../operations/README.md, see-a-graph.md]
---

# Build a process from parts

A graph pack is one folder that holds the whole process. A process library splits it into parts: a step is one
stage, a loop is an implementer with its reviewers, and a graph joins steps, loops and other graphs. A library is a
git repository of such parts. `ygg run` reads the libraries, builds the graph from the parts, and runs it as it runs
a pack.

The first-party libraries are `jormungandr` (steps and loops) and `voluspa` (graphs). `voluspa/software` is the
`software` graph, built from the steps and the loop of `jormungandr`. A run of it reads like a run of the `software`
pack.

This page takes you from `factory.yaml` to a run of `voluspa/software`, then to a parameter, a library read from a
working folder, and a move of a pin. It needs a project that `ygg init` made, a `factory.yaml` that a run of the
`software` pack already accepts (roles, budget, sandbox and realms), and a clone of each library.

## 1. Name the libraries

1. Clone each library. Each folder must be the top of its own git repository. A sub-folder of a repository is
   refused (see "What to know", below).
2. Add a `libraries` section to `factory.yaml`. The key is the name of the library, and it must equal the `name` in
   the library's `library.yaml`. `dir` is a clean absolute path:

   ```yaml
   libraries:
     voluspa: { dir: /srv/libraries/voluspa }
     jormungandr: { dir: /srv/libraries/jormungandr }
     mine: { dir: /srv/libraries/mine }       # only for section 3: a library of your own
   ```

3. Optional: give a value to a parameter of a graph in a `params` section. The key is the graph:

   ```yaml
   params:
     mine/software-fast: { attempts: 4 }
   ```

   Section 3 says which parameters a graph has. A `params` entry for a graph that exposes no parameter, or for a
   parameter it does not declare, is refused when a run starts.

## 2. Run `voluspa/software`

> **Caution:** `ygg run` starts sessions with the roles of `factory.yaml`. Real agents call paid models and start
> containers. Scripted roles cost nothing. A run with `--set` or `--library` does the same. Check your roles and
> your budget before you run it.

Give `--graph` the name of the library, a slash and the name of the graph:

```zsh
ygg run --project ~/my-app --graph voluspa/software --brief brief.md --design ~/my-design
```

A value of `--graph` that has this form, and whose first half is a library of `factory.yaml`, is a library graph. A
bare name or a path is a graph pack, as before. To force a path that looks like a library graph, write `./` before
it.

Before any session starts, Odin reads the libraries the graph reaches, resolves the parts into one graph, and checks
it. A refusal at this point costs nothing: no session ran. If all is well, the run starts as any run does:

```text
Run 20261210-101500-3fa9c1 started in <mode> mode.
```

The run id, the mode and the stop at a gate are the same as for a pack. To watch the run, see
[See a graph](see-a-graph.md) (section 10): `ygg graph --run <run id>`.

### What is pinned, and when

The first run of a project that reads a library with no pin writes the pin:

1. Odin reads the library at the commit of its folder's `HEAD`.
2. When the run starts, before its first session, Odin commits `umbrella.yaml` alone, with a `libraries:` section that gives each
   library the run read, by its full commit. The message of the commit reads
   `Pin the libraries jormungandr e24f2b8bc413, voluspa 14d5b0403ccd`.
3. Every later run of the project reads the libraries at those commits, whatever the folders hold now. A new commit
   in a library folder changes no run until you move the pin (section 5).

Say you edited a file of a library, and did not commit it. The run reads the library at its `HEAD`, without your
edit, and pins that. It says so on one line after the first line of the run, naming up to five of the changed
files:

```text
The library voluspa (/srv/libraries/voluspa) has changes that are not committed (graphs/software/graph.yaml): the run reads its HEAD, 14d5b0403ccd, and pins it.
```

To run with your edit, read the folder as it is (section 4).

### A run in flight never reads the libraries again

Odin writes the graph of the run into the run folder, in `.factory/runs/<run id>/process/`: the `graph.yaml`, the
prompts, and `process.json`, which names each part, its commit and its hash. `ygg run resume`, the watch page and
`ygg graph --run` read that folder. A resume reads the parts it started with, not the libraries. A move of a pin, or
a new commit in a library, does not touch a run that is in flight. If someone changed the folder `process/` since the
run started, `ygg run resume` refuses, and says that the pack changed and that you must start a new run.

The record of the run (`record.json`) has a `process` section with the graph, its version, its fingerprint, the
parts and the value of each parameter, with the layer it came from.

## 3. Set a parameter

A parameter is a value that a graph lets the operator change: a number of attempts, a turn cap, a time limit, a role,
or a list of reviewers. It is never an approval point, a gate, a check or a sandbox setting: no parameter can change
those.

A value comes from the first of these that gives one:

1. `--set <name>=<value>` on `ygg run`, which you can repeat. A value of a list of steps is a comma-separated list of
   references.
2. The `params` section of `factory.yaml`.
3. The default that the graph declares.

### The turn caps of `voluspa/software`

`voluspa/software` declares one parameter for the turn cap of each step: the most turns a session of that step may
take before Odin stops it. A session that reaches its cap without handing back its output is refused and asked
again, and the ledger says so: "reached its turn cap (30 turns) before handing back its output".

| Parameter | Default | Step |
| --- | --- | --- |
| `design-turns` | 30 | design |
| `spec-turns` | 40 | spec |
| `conformance-turns` | 15 | conformance |
| `plan-turns` | 40 | plan |
| `reuse-review-turns` | 15 | reuse review |
| `ui-outline-turns` | 25 | UI outline |
| `ui-recipes-turns` | 25 | UI recipes |
| `ui-screen-turns` | 30 | UI screen, one session for each screen |
| `retro-turns` | 40 | retro |
| `implementer-turns` | 60 | the implementer of each task |
| `spec-compliance-turns` | 30 | the spec-compliance reviewer of each task |
| `simplicity-turns` | 30 | the simplicity reviewer of each task |
| `quality-turns` | 30 | the quality reviewer of each task |

Each takes a whole number from 1 to 200. A higher cap costs nothing until a session uses the turns. To give the
quality reviewer more turns for one run:

```zsh
ygg run --project ~/my-app --graph voluspa/software --set quality-turns=50 --brief brief.md --design ~/my-design
```

To give it more turns in every run of the project, write it in `factory.yaml`:

```yaml
params:
  voluspa/software: { quality-turns: 50, simplicity-turns: 40 }
```

The run's record lists the cap under the reviewer's path, `tasks.implement.quality.turns`, with the layer that gave
it. If a run's list of reviewers leaves out a reviewer whose cap you set with `--set` or `factory.yaml`, the run is
refused before any session: "--set quality-turns: the loop tasks.implement has no reviewer quality in this run (its
reviewers: simplicity, spec-compliance)".

### The time limits of `voluspa/software`

`voluspa/software` also declares one parameter for the time limit of each step. The time limit is the longest a
session of that step may run before Odin stops it. Separately, an inactivity guard stops a session that goes
silent, whatever its time limit is.

| Parameter | Default | Step |
| --- | --- | --- |
| `design-timeout` | 20m | design |
| `spec-timeout` | 30m | spec |
| `conformance-timeout` | 20m | conformance |
| `plan-timeout` | 30m | plan |
| `reuse-review-timeout` | 10m | reuse review |
| `ui-outline-timeout` | 15m | UI outline |
| `ui-recipes-timeout` | 15m | UI recipes |
| `ui-screen-timeout` | 15m | UI screen, one session for each screen |
| `retro-timeout` | 30m | retro |
| `implementer-timeout` | 30m | the implementer of each task |
| `spec-compliance-timeout` | 15m | the spec-compliance reviewer of each task |
| `simplicity-timeout` | 15m | the simplicity reviewer of each task |
| `quality-timeout` | 15m | the quality reviewer of each task |

Each takes a whole number above zero and one unit, `s`, `m` or `h`: `45s`, `20m` or `2h`. Write 90 minutes as `90m`, not `1h30m`. To give the quality reviewer more time for one run, together
with more turns:

```zsh
ygg run --project ~/my-app --graph voluspa/software --set quality-timeout=20m --set quality-turns=50 --brief brief.md --design ~/my-design
```

In `factory.yaml`, the time limits go in the same entry as the turn caps:

```yaml
params:
  voluspa/software: { quality-turns: 50, quality-timeout: 20m }
```

The record lists the limit under `tasks.implement.quality.timeout`. A time limit you set for a reviewer that the run
leaves out is refused, as for a turn cap.

### A parameter of your own graph

A graph of your own can expose other parameters. To make `mine/software-fast`, a graph that includes `voluspa/software` and exposes the attempts of
its task loop:

1. Make a folder `/srv/libraries/mine` and run `git init` in it, so that it is the top of a repository.
2. Write `library.yaml` in it:

   ```yaml
   name: mine
   levels: [graphs]
   ```

3. Write `graphs/software-fast/graph.yaml`:

   ```yaml
   name: software-fast
   version: 0.1.0
   schema: 3
   serves: [midgard-react, helheim-go]
   design_input: true
   params:
     attempts: { kind: count, default: 3, min: 1, max: 10, sets: tasks.implement.attempts }
   nodes:
     - graph: voluspa/software
   ```

4. Commit both files. The `mine` entry in `libraries` is in section 1.

```zsh
ygg run --project ~/my-app --graph mine/software-fast --set attempts=5 --brief brief.md --design ~/my-design
```

The run then records `attempts` as 5, with the layer `run`. The refusals name the graph, the parameter and the
layer, and come before any session:

```text
ygg: parameter attempts of graph mine/software-fast, its value from the run: 99 is outside 1 to 10
ygg: parameter attempts of graph mine/software-fast, its value from the run: x is not a whole number
ygg: --set tries: graph mine/software-fast declares no parameter tries (its parameters: attempts)
ygg: factory.yaml params attempts: graph voluspa/software declares no parameter attempts (its parameters: conformance-timeout, conformance-turns, design-timeout, design-turns, implementer-timeout, implementer-turns, plan-timeout, plan-turns, quality-timeout, quality-turns, retro-timeout, retro-turns, reuse-review-timeout, reuse-review-turns, simplicity-timeout, simplicity-turns, spec-compliance-timeout, spec-compliance-turns, spec-timeout, spec-turns, ui-outline-timeout, ui-outline-turns, ui-recipes-timeout, ui-recipes-turns, ui-screen-timeout, ui-screen-turns)
```

`--set` applies to a library graph only. With a graph pack it is refused:

```text
ygg: --set applies to a library graph (<library>/<graph>, a library of factory.yaml), and --graph software is not one
```

## 4. Try a library as it is: `--library`

To run with the working folder of a library, with the edits that you have not committed, give the library and the
folder:

```zsh
ygg run --project ~/my-app --graph voluspa/software --library voluspa=/srv/libraries/voluspa --brief brief.md
```

`--library <name>=<dir>` can be repeated, one time for each library. It changes three things:

- Odin reads that library from the folder as it is, not at a commit. The folder need not be a git repository.
- The run pins nothing for it. The libraries that you did not name are read, and pinned, as in section 2.
- The record of the run says `local: true`, so a run built from files that no commit holds cannot be taken for one
  that a commit holds.

The library must be one of `factory.yaml`. If it is not, the run is refused before any session:

```text
ygg: --library nope: factory.yaml has no library nope (its libraries: jormungandr, voluspa); --library reads one of them from another folder
```

`--library` applies to a library graph only, as `--set` does.

## 5. Move a pin

To move to the new commits of a library, move its pin. `ygg library pin` takes the library and, if you want one, a commit.
With no commit, it takes the `HEAD` of the library's folder:

```zsh
ygg library pin --project ~/my-app voluspa
```

```text
Pinned the library voluspa.
  old: f1daab550ced9b2abc697114353e150a87854e74
  new: 14d5b0403ccd84e0fa5bf67ced33fa9c632264a6
```

To move to an older commit, name it, with its 40 digits:

```zsh
ygg library pin --project ~/my-app voluspa f1daab550ced9b2abc697114353e150a87854e74
```

The command commits `umbrella.yaml` alone, with the message `Pin the library voluspa at 14d5b0403ccd`. It reads the
folder and fetches nothing. If the library has no pin yet, `old` says `none (not pinned before)`. If the pin is
already at the commit, nothing is committed:

```text
The library voluspa is already pinned at 14d5b0403ccd84e0fa5bf67ced33fa9c632264a6; nothing to commit.
```

The command refuses in these cases, and changes nothing:

```text
ygg: the library voluspa (/srv/libraries/voluspa) holds no commit 0123456789012345678901234567890123456789; ygg library pin moves a pin to a commit the folder has
ygg: factory.yaml has no library nope (its libraries: jormungandr, voluspa); ygg library pin moves the pin of one of them
```

It also refuses when `umbrella.yaml` has changes that are not committed. Commit them or put them away first, and
run `ygg library pin` again. The next run of the project reads the library at the new commit.

## What to know

- **A library's `dir` is the top of its git repository.** A folder inside a larger repository is refused, and the
  message names the top:

  ```text
  ygg: library voluspa: library /srv/work/parts/lib is not the top of a git work tree (the repo's top is /srv/work/parts); a library is a repo's own folder
  ```

  A folder that is not a git work tree at all is refused, unless `--library` names it.
- **A project pins a graph pack or libraries, not both.** A project whose `umbrella.yaml` has `graph:` is built with
  that pack. A library run in it is refused, and so is `ygg library pin`. The message names the pin and the command that
  suits it, such as `run --graph software`. Slice 3 adds the conversion from one to the other.
- **A pin is per project.** Two projects that read the same library folder can pin different commits.
- **Nothing is fetched.** Odin reads the folder with `git` and never runs a checkout, a fetch or a pull. To get new
  commits into the folder, use `git` yourself, then `ygg library pin`.
- **The pack that the run built is plain.** Anyone can read `.factory/runs/<run id>/process/graph.yaml` and the
  prompts to see the exact graph the run followed.

The names of the keys and the rules are in the [process library spec](../../2-engineering/specs/2026-12-09-process-library.md)
(sections 3.5 and 3.9). The other ways to name a graph are in [Operations](../operations/README.md#name-a-graph).

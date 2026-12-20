---
title: Run dashboard, workspaces and cleanup, design doc
status: draft
date: 2026-12-20
related: [2026-12-09-graph-editor-watch-design.md, ../../3-using/how-to/see-a-graph.md]
style: direction
---

# Run dashboard, workspaces and cleanup, design doc

| | |
| --- | --- |
| **Status** | Draft, for the founder to accept |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a brainstorming session held 2026-12-20 |
| **Within** | the [watch design](2026-12-09-graph-editor-watch-design.md), which put one project's runs on `ygg graph`. This design takes the run list out of the project |
| **Engineering specs** | one spec for each slice in §7, then one plan each |

**Decided** is the founder's, said in the session. **Proposed** is the author's call, with its reason.

## 1. Summary

One dashboard serves a machine. It is started once, at an address that does not change, and it lists the runs of
every workspace the operator defined. A workspace is a named scope that the operator chooses: one for an org, for a
repo or for everything. A run is the unit the page shows, wherever its folder is. Each `ygg run` writes itself into
an index, so the page does not look for runs on disk. Old runs are cleaned by one engine that the command line uses
first and the page uses later.

## 2. Why

- **Every launch of `ygg graph` makes a new key and serves one project** (**Decided**). A backlog run makes a
  fresh clone as its project (`scripts/ygg-backlog-run.sh`), so each run has its own server, its own key and its
  own page. The operator copies a key for every run, and the page that was made to watch many runs at once watches
  one.
- **Runs pile up.** `~/ygg-it` holds about 150 folders, most of them a full clone of yggdrasil with its submodules
  for one run. Nothing lists them or removes them as a group.
- **More than one org.** The operator will run the factory on `ouroboric-dev` (umbrella `ouroboric`) and on
  another org, with a config, caps and providers of its own for each.

## 3. Goals, non-goals and anti-goals

### 3.1 Goals (**Decided**)

1. One address for all runs. No key to copy for a new run.
2. A landing page that lists the workspaces; a workspace opens on its runs at `/<workspace>/runs`.
3. The operator defines the workspaces and chooses their size.
4. Cleaning old runs in any state, to shorten the list and to free disk.

### 3.2 Non-goals

- **Where a run is rooted.** Today a run is rooted at a clone of yggdrasil, a workaround for the sandbox (Gleipnir
  wants each leaf's git dir in `<project>/.git/modules`). Whether a run should be rooted at the umbrella is a
  design of its own. This design records the chain of each run and does not depend on the answer.
- **Another device.** The dashboard serves this machine only, as the watch design does.
- **Stopping or resuming a run from the page.** The page shows the command.
- **A run's transcripts and logs.** As in the watch design.

### 3.3 Anti-goals

- A page that reads a path the browser names. The server finds a folder only from an entry it holds.
- A cleanup that deletes work that no pull request holds, without the operator saying so.
- A cleanup that deletes a folder the operator made by hand.
- A cleanup that deletes a run that is running.

## 4. Context

Read in `odin` at the current `main`.

- **A project** is a tree whose `umbrella.yaml` sets `root: true`. A run is the folder
  `<project>/.factory/runs/<run id>/`. `ygg graph --project DIR` reads the runs of that one project.
- **The chain.** The org (`ouroboric-dev`) owns an umbrella (`ouroboric`), which holds the products (`yggdrasil`,
  `asgard`), which hold the leaves (`odin`, `gungnir`). A change of the change graph lands in one leaf.
- **`ygg board --all --projects FILE`** already lists the projects of a file the operator keeps by hand. The
  dashboard's index replaces that file for runs.
- **`scripts/ygg-clean.sh`** cleans the pods and containers of ended runs, and tells a live run by its lock.
  `ygg doctor` repairs the sandbox of a run that stopped.
- **`scripts/ygg-run-prs.sh`** pushes a run's landed commit from the clone and opens the pull request. Until it has,
  the clone holds the only copy of the change.
- **The server's rules** (`graphserve`): loopback only, a key in the address, a check of the Host header, a content
  security policy, and no route that writes.

## 5. The tool, as the operator meets it

### 5.1 Pages

```text
/                          Workspaces
                             example-studio   2 running · 14 total
                             ouroboric        1 running · 120 total
                             unassigned       0 running · 9 total
/<workspace>/runs          Runs of the workspace, running first
                             B-127  change  odin       running  41m   1.20 USD
                             B-151  change  gungnir    done     2h    3.90 USD
                           filters: product · leaf · state
/<workspace>/runs/<id>     The run on its graph (the page of the watch design)
```

A row names the backlog item or the brief, the graph, the leaf, the state, the time and the spend. The state words
are those of the watch design. A run whose folder is gone shows as `missing`, with the way to forget it.

### 5.2 Workspaces

- `ygg workspace add NAME DIR` makes the workspace: it writes `DIR/factory.yaml` from an example with placeholder
  roles and caps and no credentials, writes `workspace: NAME` in it, and adds `NAME` to the list. It never
  overwrites a config that is there. `ygg workspace list` and `ygg workspace remove NAME` (which forgets the
  workspace and its index lines and deletes nothing) complete it.
- The list is a file in `${XDG_CONFIG_HOME:-~/.config}/ygg/`, as `models.yaml` is. A browser keeps nothing of it:
  the server reads folders from its own list, never from a request. The page may keep its own preferences, such as
  the last workspace, in local storage.
- **A run takes its workspace from the `workspace:` name in its config**; `ygg run --workspace NAME` overrides
  it for one run. A run whose config has no name goes to `unassigned`. A name the list does not have is refused
  before the run starts, so a typo makes no ghost workspace.

### 5.3 The index

Each `ygg run` appends one line to the index when it starts and one when it ends: run id, workspace, the folder,
the chain (org, umbrella, product, leaf), the graph, the brief, and whether the folder is a disposable clone. The
index is in the same folder as the list. `ygg workspace reindex NAME` rebuilds a workspace's lines by scanning
folders under the one the operator names, once, which also covers the runs that exist before this design. The
dashboard reads the index and each run's own `run.json`, so the index never holds a state.

### 5.4 The address

`ygg dashboard` starts the server. It listens on a fixed port (default 8787, `--port`), and its key is kept in a file
only the operator can read, so the address is the same after a restart. `ygg dashboard url` prints it. The key
exists for the reason it does now: another web page in the browser must not read the runs.

### 5.5 Cleaning

`ygg runs rm RUN... | --older-than DURATION | --state STATE [--workspace NAME] [--dry-run] [--yes]`.

A run is cleaned at the level the operator asks for, and each one is a step of the next:

1. **Forget**: the index lines go. The folder stays.
2. **Delete the run**: `.factory/runs/<id>` goes, and the run's containers, through the `ygg doctor` and
   `ygg-clean.sh` rules.
3. **Delete the clone**: the whole disposable clone goes. It frees the disk.

The rules, each a refusal with its reason:

- A run that is running (its lock is held) is refused, with the command that stops it.
- A run that landed a commit that no pull request holds (`prs.txt` has no line for it) is refused, unless
  `--discard-unpushed` names it.
- A clone goes only when every run in it is going, and only when the index marks it as a disposable clone made by
  `ygg-backlog-run.sh`. A project the operator made is never deleted; its runs can be.
- Every run is named by its id from the index. No path comes from the command's arguments to a delete.
- `--dry-run` prints what would go, with sizes.

### 5.6 The page's buttons (slice 3)

A row has a delete that asks for the level, shows the same refusals and the dry run, and asks to confirm. It calls
the same engine. It is the first route of the server that writes, so it takes the key, a check of the origin and a
body that names a run id, and nothing else.

## 6. How it is built

### 6.1 Approaches

- **A. The command line only**: the page stays read-only and shows the command. Smallest, safest, one paste more
  for the operator.
- **B. The page only**: buttons with new write routes first. Smoothest, and the riskiest logic first, behind a form.
- **C. One engine, two doors** (**Decided**): the cleaning logic lives once in Odin. The command line uses it in
  slice 2 and the page in slice 3. The order puts the destructive part after the read-only part has proven itself.

Where the runs are found was decided the same way. **Scan** folders under a root: it needs no change when a run
starts, and it is slow and finds leftovers of smoke runs. **Index** (**Decided**): fast and exact, with a one-time
reindex for old runs.

### 6.2 What stays

The watch design's run view, its contracts and its reading rules stay. The dashboard is a new list in front of
them. `ygg graph` keeps its pack editor and its run view for one project. (**Proposed**: a separate `ygg dashboard`
command, not a new mode of `ygg graph`, because its lifetime is the machine's and the editor's is one session's.)

### 6.3 Safety

The rules of `graphserve` hold. In addition: a workspace's folder, a run's folder and a delete all come from the
server's own list and index. Slice 3's write routes refuse a request without the key, with another origin or with a
body larger than a run id and a level.

## 7. Order of the work

1. **Slice 1, the read-only dashboard**: workspaces, the config that `workspace add` writes, the index and its
   reindex, `ygg dashboard`, the landing page and `/<workspace>/runs`. It removes the key friction.
2. **Slice 2, cleaning on the command line**: `ygg runs rm`, with every rule of §5.5.
3. **Slice 3, the page's buttons** on the same engine.

Each slice is useful alone. Slice 1 can be accepted and built before the other two are specified.

## 8. Success criteria

1. A new run shows on the page of its workspace without the operator copying a key or starting a server.
2. Two runs of two workspaces show on two workspaces' pages and in none other.
3. After a restart of `ygg dashboard`, the address is the same.
4. A reindex of the existing `~/ygg-it` lists its runs, and a run that cannot be read shows as `missing` or
   `unreadable`, never as a wrong state.
5. `ygg runs rm` refuses a running run, a run with an unpushed commit and a clone that holds another run, each with
   its reason, and its dry run changes nothing.

## 9. Left to the builder

- The exact schema of the index lines and of the workspace list.
- The example config that `workspace add` writes, from what `factory.yaml` needs.
- How a run's lock is read for a run started by another process.
- How a run that started before this design is marked as a disposable clone or not.
- The default port, if 8787 is in use on the machine.

## 10. Calls made at the builder check (**Proposed**)

Each is the author's, with its reason, for the founder to change.

1. **A run's state is read where `ygg status` reads it.** `run.json` for the status and Odin's `lock` package for
   whether a process holds the run. A run that says `running` and has no holder is `interrupted`. The lock is an
   operating-system lock, which a crash releases, so a stale lock does not occur. The landing page's counts, the
   sort, the `--state` filter and the `rm` refusal all call the one reader.
2. **The index is append-only and last line wins for a run id.** It is a hint that finds runs; `run.json` and the
   lock are the truth. A start line names the run. An end line is written when the run ends, and a stop at a gate
   is not an end. A resume or an approval keeps the id and writes no new start line. A run killed without an end
   line is still read from its folder.
3. **The run view is opened by folder.** `runview.Reader.View(dir)` takes a run's folder, so the dashboard opens a
   run from its index line. The handlers of `graphserve` that join a launch-time project to a run id change to take
   the folder the index gives. They do not change what they read.
4. **The key is in the address, as now.** It is made once, kept in a file only the operator can read beside the
   workspace list, and survives a restart. `ygg dashboard rotate-key` makes a new one. Slice 3's write routes
   check the key and the origin.
5. **Reindex gives each run found the workspace it names.** `workspace reindex NAME` reads the folder the operator
   names and gives every run in it to NAME. The chain comes from the project's `umbrella.yaml` and its git origin;
   a field that cannot be read is left empty, and the filter shows it as blank.
6. **An old run is not a disposable clone unless a marker says so.** `ygg-backlog-run.sh` passes the marker to
   `ygg run`, which writes it into the index line. Reindex never writes it (§11).
7. **"Held by a pull request" is read from `prs.txt`,** which `ygg-run-prs.sh` writes in the work folder that holds
   `project/`, beside the clone. A commit that is on the leaf's `origin/main` is held too. A run that no script
   started has no `prs.txt`: a landed commit that is on no `origin/main` makes `rm` refuse the clone and the run.
   A squash merge changes the commit, so the check follows `prs.txt`, not the commit's hash.
8. **`workspace:` is a new key of `factory.yaml`.** It changes the config's schema, its tests and its docs, which
   are part of slice 1. `workspace add DIR` is the folder `~/ygg-it` is today (the config, the models and the
   clones), and is never a project root.

## 11. Decided after the builder check

- **No folder is deleted on a guess** (**Decided**, 2026-12-20). Reindex never marks a run as a disposable clone,
  whatever its folder is called. The existing folders in `~/ygg-it` are the operator's to delete by hand, once. For
  them, the tool offers only *forget* and *delete the run* (§5.5, levels 1 and 2).
- **Only a clone that `ygg-backlog-run.sh` makes after this design can be deleted by the tool** (level 3), because
  only it writes the marker (§10.6). So the disk freed by slice 2 is that of the future clones.

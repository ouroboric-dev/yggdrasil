---
title: Run dashboard spec, slice 1: workspaces, the index and the dashboard
status: draft
date: 2026-12-20
related: [../../1-product/design/2026-12-20-run-dashboard-design.md, ../plans/2026-12-20-run-dashboard-workspaces/plan.md]
style: spec
---

# Run dashboard spec, slice 1: workspaces, the index and the dashboard

The engineering spec of slice 1 of the [run dashboard design](../../1-product/design/2026-12-20-run-dashboard-design.md).
Slices 2 (cleaning on the command line) and 3 (the page's buttons) are specified after this one is built. Every
**Proposed** call of the design is accepted. §7 says where this spec differs from the design.

## 1. Summary

`ygg dashboard` serves one page for the machine: the workspaces the operator defined, and for each the runs of the
index. A workspace is made by `ygg workspace add`, which also writes its config. `ygg run` writes its run into an
index. The workspace's run page is the run page of `ygg graph` (`runpage`), fed from the index and not from one
project.

## 2. Components

| Part | Where | Depends on |
| --- | --- | --- |
| The `workspace:` key of `factory.yaml` | gungnir `schema` | |
| Optional fields of a run list entry, and the workspace list document | gungnir `schema` | |
| The workspace list, the key file, the config writer | odin `internal/workspace` | the key |
| The run index | odin `internal/runindex` | |
| The `ygg run` hooks and `ygg workspace` | odin `internal/cli` | the two above |
| A run list from index entries | odin `internal/runview` | the entry fields |
| The dashboard server and its pages | odin `internal/graphserve`, `internal/cli` | all above |

## 3. Behaviour

### 3.1 The config key

`workspace:` is an optional top-level string of `factory.yaml`: lowercase letters, digits and `-`, starting with a
letter, at most 32 characters, and never `a` or `api` (they are routes). Odin also refuses `unassigned`, the route of the runs of no workspace, for
`workspace add`, `--workspace` and the config's `workspace:`. `schema.ValidWorkspace(name string) bool`
holds the rule and the JSON schema repeats it. An absent key is `""`.

### 3.2 The workspace list

- The folder is `$XDG_CONFIG_HOME/ygg` when that is an absolute path, else `$HOME/.config/ygg`. A `HOME` that is not
  absolute is an error. Files: `workspaces.yaml`, `dashboard.key`,
  `index.jsonl`.
- `workspaces.yaml` is `workspaces: [{name, dir}]`, strict, names valid and unique, dirs absolute. It is written
  atomically (a temporary file in the folder, synced, renamed).
- `ygg workspace add NAME DIR` creates `DIR` if missing, adds the entry, and writes `DIR/factory.yaml` from the
  embedded example with `workspace: NAME` when `DIR` holds none. When `DIR` already holds a `factory.yaml`, the file
  is never touched: the entry is added, and the command prints the line `workspace: NAME` for the operator to add to
  it (exit 0). It refuses (exit 2, nothing written) a name that is invalid or taken and a relative `DIR`.
  `ygg workspace list` prints `NAME<TAB>DIR` per line. `ygg workspace remove NAME` removes the entry and the
  workspace's index lines; it deletes no folder.
- The example config has placeholder roles and caps and no credential. It passes `schema.ParseFactory`.

### 3.3 The index

`index.jsonl` holds one JSON object per line, `runindex.Line`:
`event` (`start` or `end`), `run`, `workspace` (`""` for unassigned), `dir` (the absolute run folder), `time`,
`graph`, `brief` (the brief's first line, at most 120 characters), `org`, `umbrella`, `product`, `leaf`.
A line is written with one `write` on a file opened `O_APPEND|O_CREATE`, mode 0600. The reader folds the lines by run
id, the last line of a run winning, and skips a line it cannot read. An end line carries the `leaf` the run changed
(the one key of `State.Leaves` when there is one, else `""`).

- `ygg run` appends a `start` line after `run.Start` returns a run, and on a `*run.Failed` too (the folder exists);
  never for a refusal. `advance` appends an `end` line when the run is done, failed or paused by quota, and never
  when it stops at a gate. A write that fails prints a warning to standard error and changes no exit code.
- The workspace of a run is `--workspace NAME` when given, else the config's `workspace:`, else `""`. A name the
  list does not hold is refused before `run.Start`: exit 2, and the message names `ygg workspace list`.
- `org` is the `owner` of the project's `umbrella.yaml`. `product` is the base name, without `.git`, of the
  project's git `origin` URL, and `umbrella` is the same for the parent umbrella when the project sits in one; each is
  `""` when it cannot be read.
- `ygg workspace reindex NAME [--root DIR]` scans `DIR` (default the workspace's folder) to a depth of 4 for
  `.factory/runs/<valid id>/run.json`, and appends a `start` line, with `workspace` NAME, for each run the index does
  not hold. It marks nothing as disposable and deletes nothing. It prints how many it added.

### 3.4 The run list from the index

`runview.Reader.ListRuns(workspaceDir string, refs []RunRef) *schema.RunList` builds a `ygg.run-list/v1` document from
index entries (`RunRef{Dir, Product, Leaf, Brief string}`), with the same ranking, locks and states as `List`.
A folder that is gone gives the entry `{id, error: "the run's folder is gone"}`, which the page groups with the
failed. Each entry also carries `product`, `leaf`, `brief` and `cost_usd` (from the run's `usage`), when known.

### 3.5 The dashboard

`ygg dashboard [--port N]` listens on 127.0.0.1, default port 8787, and serves until interrupted. The key is read from
`dashboard.key` (32 hex characters, mode 0600, made when missing); the address is the same after a restart.
`ygg dashboard url` prints it; `ygg dashboard rotate-key` writes a new key. The server keeps the rules of
`graphserve`: only its own Host names, the key in the path, `Cache-Control: no-store`, a content security policy
for the page it serves, and no route outside the table below.

| Route (under `/g/<key>/`) | Gives |
| --- | --- |
| `` | the landing page: the workspaces, each with its running and total counts |
| `a/...` | the landing page's files |
| `api/workspaces` | `ygg.workspace-list/v1` |
| `<ws>/runs/` | the run page of `runpage`, for workspace `<ws>` |
| `<ws>/runs/a/...` | the run page's files |
| `<ws>/runs/api/runs` | `ygg.run-list/v1` of the workspace's index entries |
| `<ws>/runs/api/run?id=` | `ygg.run-view/v1` of one run, by the folder the index holds |
| `<ws>/runs/api/view?run=` | the map of the pack the run pinned |
| `<ws>/runs/api/approve`, `.../api/reject` (POST) | as in `write.go`, started in the project of the run |

`<ws>` is `unassigned` for the runs of no workspace. A name that is not a workspace, or an id that the index does not
hold for it, is a 404. A request names a workspace and a run id; the server finds the folder in its own list and
index and never from the request. The project of a run is the folder three levels above its run folder
(`<project>/.factory/runs/<id>`).

## 4. Safety

The rules of §3.5, and: the index and the list are read for each request (a write by `ygg run` shows at the next
request); a run id is checked with `run.ValidID` before it is looked up; `answering` (one answer at a time for a
run) is shared by all workspaces; no route of the table reads a path from the request.

## 5. Acceptance criteria

1. `ygg workspace add example-studio DIR` writes a config that loads, and `list` shows it; a second `add` of the
   name is refused and changes nothing; `add` of a `DIR` that holds a config registers it and leaves the file as it
   was.
2. A `ygg run` of that config, in a project, appends a `start` line, and an `end` line when it ends; a run stopped at a
   gate has no `end` line; a refused run has no line; `--workspace nope` is refused before the run folder exists.
3. After `ygg workspace reindex example-studio`, an old run folder is listed by the workspace's page; a folder that was
   deleted is listed as failed with its reason; nothing was deleted or marked.
4. `ygg dashboard url` prints the same address before and after a restart; `rotate-key` changes it.
5. The landing page lists the workspaces with counts; `<ws>/runs/` shows the runs of two projects together; a run
   opens on its map; approve and reject start `ygg` in the right project.
6. A Host that is not the server's, a wrong key, a method the route does not take and an unknown workspace are each
   refused, and no request changes a file but an answer's output.

## 6. Out of scope

Cleaning (slices 2 and 3), the disposable-clone marker, the stop of a run, and where a run is rooted.

## 7. Where this differs from the design

1. **Paths.** The pages keep the key prefix: `/g/<key>/` and `/g/<key>/<ws>/runs/`, not `/` and `/<ws>/runs`. The page's
   files and policy are built for it, and a workspace name cannot collide with `a` or `api`.
2. **The server already writes.** Since the dashboard-data work, `write.go` serves `api/approve` and `api/reject` by
   starting a `ygg` process. The design's "the first route of the server that writes" (§5.6) is not true. Slice 3's
   delete follows the same pattern: the server starts `ygg runs rm`.
3. **The run page is `runpage`,** not the page of the watch design: it already groups runs by what they need.
4. **A new contract, `ygg.workspace-list/v1`,** and optional fields on the run list entry, in gungnir.

---
title: Run dashboard spec, slices 2 and 3: cleaning runs
status: draft
date: 2026-12-20
related: [../../1-product/design/2026-12-20-run-dashboard-design.md, 2026-12-20-run-dashboard-workspaces.md, ../plans/2026-12-20-run-cleaning/plan.md, ../backlog.md]
style: spec
---

# Run dashboard spec, slices 2 and 3: cleaning runs

The engineering spec of slices 2 and 3 of the [run dashboard design](../../1-product/design/2026-12-20-run-dashboard-design.md)
(backlog items B-489 and B-490). It builds on the [slice 1 spec](2026-12-20-run-dashboard-workspaces.md): the index,
the workspaces and the dashboard exist. Where this spec differs from the design, §7 says so.

## 1. Summary

`ygg runs rm` cleans old runs at three levels, with refusals that protect a running run, a change that no pull
request holds, and a folder the operator made. One engine, `internal/runclean`, makes the plan and applies it. The
command line is slice 2. The dashboard's delete is slice 3: it asks the same engine for a plan, and starts `ygg runs
rm` the way `write.go` starts `ygg approve`.

## 2. Components

| Part | Where | Slice |
| --- | --- | --- |
| The marker of a disposable clone: `ygg run --disposable-clone`, and `disposable` in the index | odin `internal/cli`, `internal/runindex` | 2 |
| The marker passed by the backlog script | umbrella `scripts/ygg-backlog-run.sh` and its test | 2 |
| The plan and the apply | odin `internal/runclean` | 2 |
| `ygg runs rm` | odin `internal/cli` | 2 |
| The plan route and the delete route | odin `internal/graphserve` | 3 |
| The delete on the run page | odin `internal/graphserve/runpage` | 3 |

## 3. Behaviour

### 3.1 The marker

`ygg run --disposable-clone` says the run's project is a clone made for this run alone. The index `start` line holds
`disposable: true`; a fold keeps it for the run's later lines. `scripts/ygg-backlog-run.sh` passes the flag.
`workspace reindex` never writes it, and no other command does. A run with no marker is not disposable.

### 3.2 The three levels

| Level | Name | What goes |
| --- | --- | --- |
| 1 | `forget` | the run's lines of the index |
| 2 | `run` | level 1, the folder `<project>/.factory/runs/<id>`, and the containers of its sandbox (as `ygg doctor` removes them) |
| 3 | `clone` | level 2, and the whole project folder, and the work folder around it when the project is its only content besides `brief.md`, `run.txt`, `prs.txt`, `pr-*.md` and `umbrella-pr.txt` |

`ygg runs rm` takes `--level forget|run|clone`; the default is `run`.

Each level holds the lock of each run it cleans while it does. Levels `forget` and `run` take no other lock: another
run of the same project may be advancing, as it walks the shared leaves and never a stopped run's folder. Level
`clone` also takes the project's runs lock, since the whole project goes.

### 3.3 The refusals

The plan gives each named run one decision: `ok`, or `refused` with a reason. Nothing is applied while any run of the
request is refused, unless `--skip-refused` says the rest may go.

1. **Running.** The run's lock is held (`run.Locked`), or `run.json` says `running` and the lock cannot be read. The
   reason names `ygg status RUN` and says to wait for the run to end or stop its process: ygg has no stop command.
   Levels `run` and `clone` also refuse a run whose lock cannot be read, with `--no-containers` too.
2. **Unpushed work.** The run landed a commit (a leaf record of `run.json` with a landed commit) that no pull request
   holds: `prs.txt` of the work folder (the parent of the project folder) does not name the commit, and the commit is
   not an ancestor of the leaf's `origin/main`. `prs.txt` is read only for a run the index marks as a disposable
   clone; for any other project the commit must be on `origin/main`. Levels `run` and `clone` refuse it; `forget` does not. `--discard-unpushed`
   lets it go.
3. **Not a disposable clone.** Level `clone` refuses a run whose index line has no marker; the reason says the level
   `run` is open to it.
4. **A clone that another run needs.** Level `clone` refuses when the project holds a run that is not in the request,
   or is running.
5. **Not in the index, or not under the shape** `<project>/.factory/runs/<valid id>`: refused as unknown.
6. **An id of more than one run.** The index holds runs by their folder, and two projects can hold a run of one id.
   An id that names runs of more than one folder is refused, and the reason names their projects.
7. **A clone whose umbrella pull request waits.** Level `clone` refuses a clone whose `prs.txt` is not empty while
   `umbrella-pr.txt` is missing or empty. `--discard-unpushed` lets it go.
8. **A twin run id.** The doctor's sweep finds containers by run id alone. Levels `run` and `clone` refuse a project
   that holds a run whose id another run folder of the index holds. `--no-containers` lets it go.
9. **Another engine.** Levels `run` and `clone` refuse a run whose recorded config is not known, does not load, or
   names another sandbox engine than `--config`. `--no-containers` lets it go.

A run is named by its id; the id is looked up in the index. No path reaches a delete. The engine's request also
takes run folders (`Request.Dirs`), for a caller that already picked a run of the index, such as the dashboard's row:
each one must be a folder the index holds, and a folder it does not hold is refused as unknown.

### 3.4 The command

`ygg runs rm RUN... [--level L] [--older-than DURATION] [--state STATE] [--workspace NAME] [--project DIR] [--config FILE | --no-containers] [--dry-run] [--yes] [--skip-refused] [--discard-unpushed]`

- Runs are named by id, or selected by `--older-than` (the run's last update), `--state` (the state words of the run
  list) and `--workspace`. Selecting nothing is an error. `--older-than`, `--state` and `--workspace` together are
  an intersection.
- `--project DIR` picks, of the run folders the index holds, those of that project: it tells apart an id that more
  than one project holds, and with no id selects the project's runs. It never names a folder the index does not hold.
- `--config FILE` is the factory config whose sandbox engine holds the runs' containers; the default is
  `factory.yaml`, as for `ygg doctor`.
- `--no-containers` removes the run folders and leaves their containers: the operator accepts that no doctor can tie
  them to a run afterwards. It does not go with `--config`.
- At levels `run` and `clone` a run's folder is the one thing that ties its containers to it, so the command removes
  no folder before the engine of a config has stopped them. A config that is not there, does not load or has no
  `sandbox:` section is refused (exit 2), and the message names the ways out: `--config FILE`, `--no-containers`,
  and `--level forget`, which needs neither.
- `--dry-run` prints the plan (run, level, decision, size) and changes nothing. Without `--yes` the command prints the
  plan and exits 3 asking for `--yes`; it never prompts.
- Exit codes: 0 done, 2 refused (any run refused and no `--skip-refused`, a dry run too) or usage, 3 needs `--yes`, 1 a
  delete failed or the apply refused a run that changed after the plan (a lock another process took, a run that
  moved): nothing of that run's project is removed.
- Sizes are the bytes under the folders that would go.
- Each id and path the command prints that holds a control or format character is printed quoted, so it cannot forge
  a line of the plan.

### 3.5 The dashboard (slice 3)

Three routes under `<ws>/runs/`, under the key and the checks of the answer routes (Host, Origin and a cross-site
fetch; the POST also its content type). A run is named by its id, looked up in the index of that workspace alone.

- `GET api/clean-plan?id=ID&level=L[&discard_unpushed=true]` answers the plan of that one run: `{decision, reason,
  bytes, level}`. It runs the plan in the server, with every run of the index (refusal 8), and changes nothing.
  `discard_unpushed` (default false) asks the plan of a delete that lets unpushed work go, so the page can show its
  size.
- `POST api/clean` takes exactly `{id, level, discard_unpushed}` (another field, a field twice or missing: 422), asks
  the engine again, and starts `ygg runs rm ID --level L --yes [--discard-unpushed] --project P [--config C]` in a
  process of its own, as `write.go` starts an answer, and answers 202; a refusal is a 409 and starts nothing. `P` is the
  project of the index's run folder, `C` the config below; no path comes from the request. One process of the
  dashboard's (a clean or an answer) at a time for a run, and one clean at a time for a run id.
- `GET api/clean-log?id=ID` answers the last 16 KiB of the run's clean log, `{log}`, when that clean was started from
  this workspace.

At levels `run` and `clone` the process must stop the run's containers with the engine of the config the run ran
with. The dashboard gives it `--config <workspace folder>/factory.yaml` only when the run's `run.json` records that
path as its `config_path` (both cleaned) and the file loads with a `sandbox:` section. Otherwise (another config, none
recorded, a run of no workspace) the plan says refused, with the command that cleans the run in a shell and the
recorded config, quoted when it holds a control character. Level `forget` needs no config.

What the process prints goes to `<config folder>/clean-logs/<id>.log` (folder 0700, file 0600, made by the dashboard,
no link followed), outside anything a clean removes, so a delete that fails half way keeps its words. Each clean of the
id begins the log again; it starts with a line naming the run, the level and the workspace, and ends with how the
process ended: `exit 0`, `exit N`, or `start failed: ...`. The run's page reads the result from the index (the run is
gone) and from the log.

The run page shows a delete on the run's row (the list) with the level choice, the plan's refusal in words, the size,
and a confirm. A run that is running shows the refusal and no confirm.

## 4. Safety

The rules of slice 1 hold. In addition: the engine never takes a path from a request or a command argument; a
request names a run id the index holds; the folders it removes are the run folder and, at level 3, a project folder
the index marked disposable and that still has the shape `<work>/project`, and the work folder when it holds nothing
else but `brief.md`, `run.txt`, `prs.txt`, `pr-*.md` and `umbrella-pr.txt`; it refuses a symlink anywhere in what it
would remove; it removes nothing when the plan has a refusal.

The apply (`runclean.Apply`) takes only a plan the engine made, and looks at every run again before it removes
anything. For each project it first calls the doctor it is given (`Apply`'s `doctor` parameter: the command passes
the code of `ygg doctor`), while the run folders are there and no lock is held, since the doctor finds a run's
containers through its folder and leaves those of a run whose lock is held. It then takes the lock of each run, and
at level `clone` the project's runs lock, without waiting, looks again at each run, unpushed work too, and removes
it. A lock another process holds refuses the project, with nothing of it removed. A lock is taken as a run takes it
(flock), but no folder is made for it and no symlink is followed: a run folder another clean removed is not brought
back, and a project with no runs lock file has nothing to lock. A run whose `run.json` or ledger changed between the
doctor and the locks moved while ygg cleaned it (a resume that started and was killed may have left containers the
doctor did not see): its project is refused, with nothing of it removed, and the reason says to run the clean again.
Each run's lines leave the index once its folder is gone. A folder that cannot be removed for a permission error
names `podman unshare rm -rf '<folder>'`, since a container's user may own files in it.

## 5. Acceptance criteria

1. A running run is refused at every level. The reason says to wait for the run to end or stop its process.
2. A run with a landed commit no pull request holds is refused at levels `run` and `clone`; `--discard-unpushed` lets
   it go; a commit named in `prs.txt` does not refuse.
3. A clone that holds two runs goes only when both are in the request.
4. A folder with no marker is never deleted by level `clone`.
5. `--dry-run` changes nothing, and prints sizes.
6. The dashboard's delete asks the engine: a request from another origin, a body with more than the three fields,
   an id the index does not hold and a method the route does not take are each refused.
7. After a clean, the run is gone from the dashboard's list without a restart.

## 6. Out of scope

Stopping a run, cleaning sandbox images, deleting a workspace's `factory.yaml`, and a bulk "clean all" button.

## 7. Where this differs from the design

1. The design's levels were named forget, delete the run and delete the clone; the command's are `forget`, `run`
   and `clone`.
2. The design said the marker is "in the index line" written by `ygg run`; this spec adds the flag `--disposable-clone`
   that carries it.
3. The design said the server "holds no deletion logic": the plan route does run the engine's read-only plan, since
   the page needs the refusal before it asks to confirm; the deleting is only in `ygg runs rm`.

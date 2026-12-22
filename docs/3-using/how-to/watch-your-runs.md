---
title: Watch your runs
status: draft
date: 2026-12-20
style: procedure
related: [see-a-graph.md, ../../1-product/design/2026-12-20-run-dashboard-design.md, ../../2-engineering/specs/2026-12-20-run-dashboard-workspaces.md, ../../2-engineering/specs/2026-12-20-run-cleaning.md]
---

# Watch your runs

The dashboard shows all your runs in one page, at an address that does not change. A run belongs to a workspace: a
name you choose, for an org, a repo or everything. You open the dashboard once, and a new run shows in it without a new
address to copy.

The dashboard shows runs, answers a gate (approve or reject) and deletes a run you choose.

## 1. Make a workspace

1. Run `ygg dashboard workspace add example-studio ~/work/example-studio`. It adds the workspace to the list and, when the
   folder has no `factory.yaml`, writes one with placeholder roles and caps and the line `workspace: example-studio`.
   Fill in the roles and caps before you start a run.
2. If the folder already holds a `factory.yaml`, the command leaves it as it is and prints the line
   `workspace: example-studio`. Add that line to the file.
3. `ygg dashboard workspace list` shows your workspaces. `ygg dashboard workspace remove NAME` forgets one and its index lines; it deletes
   no folder.

The name is lowercase letters, digits and `-`, starts with a letter and has at most 32 characters. `a`, `api` and
`unassigned` are reserved. If the folder's `factory.yaml` already names another workspace, `add` still registers the
folder, and runs of that config keep going to the name the file holds.

## 2. Start a run in the workspace

Run `ygg run` with the workspace's config, as before:

```zsh
ygg run --config ~/work/example-studio/factory.yaml --graph software --brief brief.md
```

The run takes its workspace from the config's `workspace:` line. `--workspace NAME` names another for one run. A name
that is not in `ygg dashboard workspace list` is refused before the run starts. A run whose config has no `workspace:` line
goes to `unassigned`. A run whose config names a workspace cannot be sent to `unassigned` with a flag; use a config
without the line.

## 3. Open the dashboard

1. Run `ygg dashboard`. It serves on `127.0.0.1`, port 8787 unless `--port` says otherwise, and prints the address.
2. Open the address in a browser on the same machine. `ygg dashboard url` prints it again.
3. Pick a workspace. Its page lists the runs, grouped by what each needs: waiting for you, failed, running, paused,
   done. Open a run to see it on its graph, and approve or reject at a gate.
4. Press Ctrl-C to stop the dashboard.
5. Approve and reject start `ygg run approve` and `ygg run reject` as processes of the dashboard, with the environment of the
   shell that started it. A run that needs provider credentials or the engine settings of its own folder (for example
   `scripts/ygg-engine.sh env --folder DIR`) continues with the environment of the dashboard, not of the run's workspace.
   Start `ygg dashboard` from a shell that has what your runs need, or approve from that workspace's folder with
   `ygg run approve`.

The address holds a key. It is kept in `dashboard.key` beside the workspace list, so it is the same after a restart.
`ygg dashboard rotate-key` makes a new one; a running dashboard keeps the old key until it restarts.

## 4. Runs from before the dashboard

Runs that started before you made the workspace are not in the index. Add them once:

```zsh
ygg dashboard workspace reindex example-studio --root ~/work/example-studio
```

It scans the folder for runs and adds the ones the index does not hold. It deletes nothing and marks nothing. A run
whose folder you deleted by hand shows on the page as failed, with the reason.

## 5. Delete a run

A delete has three levels:

| Level | What goes |
| --- | --- |
| Forget it (`forget`) | The run leaves the dashboard. Its folder stays. |
| The run (`run`) | The run leaves the dashboard. The containers that its sandbox left are stopped, and `.factory/runs/<id>` is deleted. |
| The whole clone (`clone`) | The run, its containers and the whole project. Only for a project that a script made for the run, and only when every run in it goes. |

1. Pick the run in the list.
2. Press the delete button on its row.
3. Choose a level. The dialog reads the plan of that level.
4. Read the plan. It shows the size that goes, or why the delete is refused.
5. If the plan says that the run landed work that no pull request holds, and you do not need that work, tick
   **Discard work no pull request holds**. The dialog reads the plan again.

   CAUTION: The discarded work is deleted for good.

6. Press **Delete**. Nothing is deleted before you press it. The dashboard never deletes a run on its own.
7. Wait until the run leaves the list.
8. If the delete fails, read the log in the dialog. It tells what to do.

The plan refuses a delete when:

- The run is running. Wait for it to end, or stop its process.
- The run landed a commit that no pull request holds. Open its pull request, or tick the box in step 5.
- At The whole clone, the project is one that you made yourself. Use The run.
- At The whole clone, the umbrella's pull request is not open yet. Run `scripts/ygg-run-prs.sh --after-merge` first,
  or tick the box in step 5.
- At The run or The whole clone, the run did not run with the `factory.yaml` of the workspace's folder. Delete it
  from a shell, as below.
- At The run or The whole clone, another run folder has the same run id, for example an experiment cell. Stopping
  that run does not lift the refusal. Delete this run from a shell with `--no-containers`, or first forget the other
  folder with `ygg run rm RUN --project <its project> --level forget`.

To delete a run from a shell:

1. Run `ygg run rm RUN --level run --config <the run's factory.yaml> --dry-run`. It prints the plan and changes
   nothing.
2. Read the plan.
3. Run the same command with `--yes` in place of `--dry-run`.

## Files

The list, the key and the index are in `~/.ygg/` (`$YGG_HOME`): `workspaces.yaml`, `dashboard.key` and
`index.jsonl`.

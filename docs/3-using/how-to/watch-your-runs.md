---
title: Watch your runs
status: draft
date: 2026-12-20
style: procedure
related: [see-a-graph.md, ../../1-product/design/2026-12-20-run-dashboard-design.md, ../../2-engineering/specs/2026-12-20-run-dashboard-workspaces.md]
---

# Watch your runs

The dashboard shows all your runs in one page, at an address that does not change. A run belongs to a workspace: a
name you choose, for an org, a repo or everything. You open the dashboard once, and a new run shows in it without a new
address to copy.

The dashboard shows runs and answers a gate (approve or reject). It does not clean runs yet.

## 1. Make a workspace

1. Run `ygg workspace add example-studio ~/work/example-studio`. It adds the workspace to the list and, when the
   folder has no `factory.yaml`, writes one with placeholder roles and caps and the line `workspace: example-studio`.
   Fill in the roles and caps before you start a run.
2. If the folder already holds a `factory.yaml`, the command leaves it as it is and prints the line
   `workspace: example-studio`. Add that line to the file.
3. `ygg workspace list` shows your workspaces. `ygg workspace remove NAME` forgets one and its index lines; it deletes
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
that is not in `ygg workspace list` is refused before the run starts. A run whose config has no `workspace:` line
goes to `unassigned`. A run whose config names a workspace cannot be sent to `unassigned` with a flag; use a config
without the line.

## 3. Open the dashboard

1. Run `ygg dashboard`. It serves on `127.0.0.1`, port 8787 unless `--port` says otherwise, and prints the address.
2. Open the address in a browser on the same machine. `ygg dashboard url` prints it again.
3. Pick a workspace. Its page lists the runs, grouped by what each needs: waiting for you, failed, running, paused,
   done. Open a run to see it on its graph, and approve or reject at a gate.
4. Press Ctrl-C to stop the dashboard.
5. Approve and reject start `ygg approve` and `ygg reject` as processes of the dashboard, with the environment of the
   shell that started it. A run that needs provider credentials or the engine settings of its own folder (for example
   `scripts/ygg-engine.sh env --folder DIR`) continues with the environment of the dashboard, not of the run's workspace.
   Start `ygg dashboard` from a shell that has what your runs need, or approve from that workspace's folder with
   `ygg approve`.

The address holds a key. It is kept in `dashboard.key` beside the workspace list, so it is the same after a restart.
`ygg dashboard rotate-key` makes a new one; a running dashboard keeps the old key until it restarts.

## 4. Runs from before the dashboard

Runs that started before you made the workspace are not in the index. Add them once:

```zsh
ygg workspace reindex example-studio --root ~/work/example-studio
```

It scans the folder for runs and adds the ones the index does not hold. It deletes nothing and marks nothing. A run
whose folder you deleted by hand shows on the page as failed, with the reason.

## Files

The list, the key and the index are in `${XDG_CONFIG_HOME:-~/.config}/ygg/`: `workspaces.yaml`, `dashboard.key` and
`index.jsonl`.

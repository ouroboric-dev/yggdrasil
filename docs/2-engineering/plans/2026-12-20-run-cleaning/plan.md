---
title: Run cleaning plan, slices 2 and 3
status: draft
date: 2026-12-20
related: [tasks.md, ../../specs/2026-12-20-run-cleaning.md, ../2026-12-20-run-dashboard-workspaces/plan.md]
style: spec
---

# Run cleaning plan, slices 2 and 3

**Goal:** old runs are cleaned at three levels from the command line and from the dashboard, with refusals that
protect a running run, unpushed work and folders the operator made.

**Spec:** [2026-12-20-run-cleaning.md](../../specs/2026-12-20-run-cleaning.md). **Design:**
[2026-12-20-run-dashboard-design.md](../../../1-product/design/2026-12-20-run-dashboard-design.md). Tasks:
[tasks.md](tasks.md).

## Order

```text
RC-T01 odin: the disposable-clone marker               stacked on the odin PR of RD-T07
RC-T02 odin: the cleaning engine                        stacked on RC-T01
RC-T03 odin: ygg runs rm                                stacked on RC-T02
RC-T04 ouroboric: the backlog script passes the marker  (no code dependency; needs RC-T01 merged to work)
RC-T05 odin: the dashboard's plan and clean routes      stacked on RC-T03
RC-T06 odin: the delete on the run page                 stacked on RC-T05
```

PRs of one repo are stacked. Odin's `go.mod` already points at the gungnir and gleipnir commits of slice 1; this
slice adds no contract (the plan route's answer has no schema, as the `202` of the answer routes has none).

## Global constraints

- Test first. `go test ./...`, `go vet ./...`, `gofmt -l .` empty, golangci-lint with the repo's config, no `//nolint`.
- Every new `ygg` usage line is in odin's `README.md`.
- No test touches the operator's real `~/.config/ygg` or `~/ygg-it`: temp folders and `XDG_CONFIG_HOME`.
- No test or fixture names the operator or a real org but `ouroboric-dev`; made-up names are `example-studio`.
- A delete never follows a symlink, and never takes a path from a request or a command argument.

## Review focus

1. A run folder or project that is a symlink, or holds one, must not be followed or removed through.
2. A run that stops being "not running" between the plan and the apply (a resume starts): the apply checks the lock again.
3. A clone with two runs, one in the request and one not, one running.
4. `prs.txt` missing, empty, or naming other commits; a commit that is on `origin/main` after a squash merge rewrote it.
5. `--older-than` with a run that has no `updated`; `--state` with a word the list does not use.
6. Two `ygg runs rm` at once on the same run, and a clean while the dashboard lists it.
7. Disk errors half-way through level 3: the index must still say what is left.

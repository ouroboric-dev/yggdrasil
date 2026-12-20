---
title: Run dashboard plan, slice 1
status: draft
date: 2026-12-20
related: [tasks.md, ../../specs/2026-12-20-run-dashboard-workspaces.md, ../../../1-product/design/2026-12-20-run-dashboard-design.md]
style: spec
---

# Run dashboard plan, slice 1

**Goal:** one dashboard at a stable address lists the runs of every workspace the operator defined, from an index
that `ygg run` writes.

**Spec:** [2026-12-20-run-dashboard-workspaces.md](../../specs/2026-12-20-run-dashboard-workspaces.md). **Design:**
[2026-12-20-run-dashboard-design.md](../../../1-product/design/2026-12-20-run-dashboard-design.md). The tasks are in
[tasks.md](tasks.md).

## Order

```text
RD-T01 gungnir: the workspace key              (no dependency)
RD-T02 gungnir: run list fields, workspace list (stacked on RD-T01)
RD-T03 odin: workspace list, key file, ygg workspace   needs RD-T01
RD-T04 odin: the run index, the hooks, reindex         stacked on RD-T03
RD-T05 odin: a run list from index entries             stacked on RD-T04, needs RD-T02
RD-T06 odin: the dashboard server                      stacked on RD-T05
RD-T07 odin: the landing page and ygg dashboard        stacked on RD-T06
RD-T08 yggdrasil: the how-to, the backlog line         after the odin PRs
```

Pull requests of one repo are stacked: each is opened on the branch of the one before, so each diff is one task. The
gungnir PRs merge first. Odin's CI builds with `GOWORK=off`, so the first odin PR points `go.mod` at the gungnir
commit of RD-T02 (a pseudo-version of a commit on its branch while that is not merged; the merged commit after).
A human merges; pointer bumps in the umbrella follow the merges.

## Global constraints

- Test first: each task's first step is a failing test, run and seen to fail.
- `go test ./...`, `go vet ./...`, `gofmt -l .` empty, and golangci-lint with the repo's config. No `//nolint`
  beyond the repo's own rule, no change to `.golangci.yml`.
- Odin: every `ygg` command is in the `usage` const and in `README.md`, or `TestTheDocsNameEveryCommand` fails.
- The page: tokens only, no inline style or script, no `http://` in the page, own files only, as the `runpage`
  tests hold. A change to a page comes with its Impeccable record in `.impeccable/records/` when the repo's
  AGENTS.md asks for one.
- No document, fixture or example names the operator or a real org but `ouroboric-dev`; made-up names are
  `example-studio` and `Example Studio`.
- Never read, print or store a credential. The example config holds none.

## Review focus

1. A run whose project has no `umbrella.yaml` owner or no git origin: the index line has empty fields, the run is
   not refused.
2. The index file is missing, empty, holds a half-written last line or a line of another shape: the page lists what
   can be read and never fails whole.
3. Two `ygg run` processes append at once: no line is torn.
4. A workspace named `a`, `api`, with capitals, a slash or `..`: refused by `add` and by the config.
5. `XDG_CONFIG_HOME` relative or `HOME` unset: an error that names the variable, never a write to the working
   directory.
6. A run folder deleted by hand: listed as failed with its reason; approve on it is a 404.
7. A request with another Host name, with a key that differs in the last character, or with a workspace that holds `/`
   or `..`: refused.

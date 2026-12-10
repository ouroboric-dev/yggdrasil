---
title: A step's time limit is a parameter
status: implemented
date: 2026-12-10
related: [delta.md, tasks.md, ../2026-12-10-configurable-turns/proposal.md, ../../specs/2026-12-09-process-library.md]
style: direction
---

# Change proposal: a step's time limit is a parameter

## Bottom line

A step's time limit is now a parameter, as its turn cap became in
[configurable turns](../2026-12-10-configurable-turns/proposal.md). An operator changes it per run or per project
with no edit to a library:

1. **Each step of Jormungandr and its loop `implement` expose a parameter `timeout`** that sets `timeout`, in place
   of the written field. Its default is the step's limit before this change. The three reviewers go from 10 to 15
   minutes.
2. **The graph part `voluspa/software` exposes one graph parameter per step**, `<step>-timeout`, beside its
   `<step>-turns`. So `ygg run --set quality-timeout=20m` and `factory.yaml`'s `params:` change it.
3. **The legacy pack (the folder `software/` in voluspa) keeps written limits**, equal to the new defaults: its three
   reviewers go to 15m.

On 2026-12-10 the founder approved this half of backlog B-330. No resolver change was needed, because a graph
parameter already reaches any parameter of a loop's reviewer. No approval point, sandbox rule, input or output
changes. The other half of B-330, why a reviewer session ran 24 minutes past its limits, stays open with its owner.

## Why

B-330: in the rebuild run `20261209-014714-8f75c8`, the fixed 10-minute limit ended two healthy reviews (T014,
T017). With turns set per step and the reviewers' cap raised from 20 to 30, a 10-minute limit would cut more reviews
that are still working. 15 minutes gives the larger cap room. The inactivity guard still ends a session that goes
silent, so a stuck reviewer costs at most 5 more minutes.

## The design

Each of the 12 steps and the loop `implement` drops its written `timeout` and declares:

```yaml
params:
  timeout: { kind: duration, default: 30m, sets: timeout }
```

A `duration` has no bounds (spec §3.5). The defaults are design 20m, spec 30m, conformance 20m, plan 30m, reuse-review
10m, ui-outline 15m, ui-recipes 15m, ui-screen 15m, retro 30m, the loop 30m, and 15m for spec-compliance, simplicity
and quality.

`voluspa/software` declares 13 graph parameters, `kind: duration`, on the same paths as its `<step>-turns` with
`.timeout` in place of `.turns`. The three reviewers' parameters reach them through `tasks.implement.<id>.timeout`.
If the run's `reviewers` value removes a reviewer, that reviewer's time limit follows the turn cap's rules: a default
is skipped, and an operator's value is refused.

## Options not taken

- **Keep 10m for the reviewers and let the operator raise it.** The defaults would equal the old limits, but every
  run would need a `--set` to stop the cut that B-330 recorded.
- **One time limit for every reviewer.** This is fewer parameters, but it differs from the turn caps, which are per
  reviewer.

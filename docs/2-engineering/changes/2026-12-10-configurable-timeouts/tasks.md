---
title: Tasks for a step's time limit as a parameter
status: implemented
date: 2026-12-10
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a step's time limit is a parameter

The founder approved the change on 2026-12-10. The founder approved it in chat, so the code came first. This folder
records it with the fold.

- [x] **TL-T01 Each step and the loop expose `timeout`.** Layer `jormungandr`, jormungandr#24.
  - Accept: the delta's §3.12, first item. The guard of the loop's resolved shape holds the reviewers at 15m and the
    loop at 30m.
  - Test: each step and the loop resolve with `timeout` equal to its default. The record lists it with layer `part`.
    Each declared `timeout` is `kind: duration`.
- [x] **TL-T02 The graph exposes the limits; the legacy pack's reviewers go to 15m.** Layer `voluspa`, voluspa#28.
  - Accept: the delta's §3.12, second and third items. `pack_test.go` pins the legacy reviewers at 15m.
  - Test: the repository's pre-commit and the prompt hash guard pass. TL-T03 proves the graph resolves.
- [x] **TL-T03 Odin resolves the limits.** Layer `odin`, odin#151.
  - Accept: the proofs of criteria 1, 2 and 9 pass with the sibling repos at their `main` (B-240).
  - Test: with no value, every reviewer's `timeout` is 15m. `--set quality-timeout=20m` gives `quality` 20m and the
    others 15m, and the record lists `tasks.implement.quality.timeout` with layer `run`. `factory.yaml`'s `params:`
    does the same with layer `factory`.
- [x] **TL-T04 Fold the delta; the how-to; the pointers.** Layer `yggdrasil`.
  - Accept: the process library spec holds the delta. `docs/3-using/how-to/build-a-process-from-parts.md` shows
    `--set quality-timeout=20m` and the 13 parameters. The umbrella points at the merged commits.
  - Test: the repository's pre-commit passes.

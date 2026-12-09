---
title: Delta for the Qwen roles on Qwen4-35B-A3B
status: proposed
date: 2026-12-09
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §18

Every requirement here follows the recommendation of its question in the proposal (Q1 to Q4). No requirement of the
engine changes: the model of a role stays a line of the run's `factory.yaml`.

## §18 Decision log

**Modified**, the row "The model of the screen reviewers (2026-12-05, the founder)":

- The chosen column MUST add: "moved to `openrouter/qwen/qwen4-35b-a3b` with the rest of the reviewer role
  (2026-12-09, see the row below)", once QR-T02 has passed.

**Added**, a row "The models of the Qwen roles (2026-12-09, the founder; Q1 to Q4)":

- Chosen: the `reviewer` role runs `openrouter/qwen/qwen4-35b-a3b` at the effort `low`, all five reviewers
  together, after the hosted reviewer bench (QR-T01) and the image check (QR-T02); `ygg-proof-run.sh` defaults to
  it, and a run compared with an older run names the older reviewer; the `planner` and `designer` roles follow at
  `low`, and the `retrospective` role at `high`, after one proof run with the new reviewer (QR-T04).
- Main alternatives: a separate role for the two screen reviewers, kept on `openrouter/qwen/qwen3.8-27b`; Qwen 3.8
  in every role; a local Qwen4 (the local server serves no images, B-227).

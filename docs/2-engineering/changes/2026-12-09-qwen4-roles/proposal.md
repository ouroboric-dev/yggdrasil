---
title: The Qwen roles move to Qwen4-35B-A3B
status: proposed
date: 2026-12-09
related: [delta.md, tasks.md, ../2026-12-05-reviewer-screenshots/proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../../3-using/operations/proof-runs.md]
style: direction
---

# Change proposal: the Qwen roles move to Qwen4-35B-A3B

## Bottom line

Four roles of the factory run Qwen 3.8 27B on OpenRouter today: planner, designer, reviewer and retrospective. This
proposal moves them to Qwen4-35B-A3B (`openrouter/qwen/qwen4-35b-a3b`), in three steps, each after a check:

1. **The reviewer first,** at the effort `low`, after a hosted run of the reviewer bench and an image check.
2. **The proof run's default reviewer** follows, in `ygg-proof-run.sh`.
3. **The planner, designer and retrospective** follow after one proof run with the new reviewer.

On a local bench of 75 sessions (2026-12-09), Qwen4 at `low` found every planted fault, like Qwen 3.8 at `medium`,
and wrote about 45% fewer tokens. On OpenRouter its output costs $0.36 per million tokens against $1.96. No code
changes: the model is a line of each run's `factory.yaml` and a default of one script.

## Why

- **Price.** Output tokens are most of a Qwen role's cost. OpenRouter lists Qwen4-35B-A3B at $0.06 in and $0.36 out
  per million tokens, and Qwen 3.8 27B at $0.06 in and $1.96 out (the model list, 2026-12-09).
- **Speed.** Qwen4 activates 3B of its 35B parameters for each token. On the local server it decoded 1.4 to 2.2
  times faster than Qwen 3.8 (ouroboric `docs/5-research/2026-12-09-local-qwen4-notes.md`).
- **Privacy holds.** Eight OpenRouter endpoints of Qwen4-35B-A3B keep no data (`/api/v1/endpoints/zdr`,
  2026-12-09), so the strict privacy of every session still finds a provider.
- **The founder asked.** On 2026-12-05 the founder said they are open to newer reviewer models, such as Qwen 4.

## The roles today

From the configuration of the UI run of 2026-12-09 and the shipped graph (`voluspa/software/graph.yaml`):

| Role | Model | Effort | Nodes of the graph |
| --- | --- | --- | --- |
| `planner` | `openrouter/qwen/qwen3.8-27b` | `low` | `design`, `spec`, `ui-outline`, `ui-recipes`, `plan` |
| `designer` | `openrouter/qwen/qwen3.8-27b` | `low` | `ui-screen` |
| `implementer` | `claude-code` `sonnet` | none | the task's loop |
| `reviewer` | `openrouter/qwen/qwen3.8-27b`, `images: true` | `medium` | `conformance`, `reuse-review`, `spec-compliance`, `simplicity`, `quality` |
| `retrospective` | `openrouter/qwen/qwen3.8-27b` | `medium` | `retro` |

- `ygg-proof-run.sh` defaults to the planner `claude-code:sonnet`, the reviewer
  `opencode:openrouter/qwen/qwen3.8-27b` at `medium`, and the retrospective `claude-code:opus`.
- One role serves all five reviewers. Two of them, `spec-compliance` and `quality`, get screenshots, so the
  reviewer's model must read images.

## What we know

**The reviewer bench, local, 2026-12-09.** `ouroboric/scripts/ygg-reviewer-bench.sh --model local/NAME`, 5
sessions on each of the five leaves. P0 has no known fault; P1 to P4 have one planted fault each.

| | Qwen 3.8, `medium` | Qwen4, `high` | Qwen4, `low` |
| --- | --- | --- | --- |
| Valid reports | 25 of 25 | 25 of 25 | 25 of 25 |
| Claims on P0 | 0 | 0 | 0 |
| Planted faults found | 20 of 20 | 19 of 20 | 20 of 20 |
| Tokens out per session | 1.8k | 1.4k | 1.0k |

- The bench is at its ceiling: 5 sessions a leaf cannot separate the three. In October, hosted Qwen 3.8 also
  found every fault on it and then missed faults in full runs.
- The local quant (Unsloth `UD-IQ4_XS`) is not what OpenRouter serves (`fp8` and `fp4` endpoints).

**Images, RS-T01, 2026-12-05 (gleipnir#37).** Each model was asked once to read a word from a picture and to name a
difference planted between two pictures. Both found the difference. Qwen 3.8 read both words; Qwen4 missed one
letter of a word. One session each.

**The effort.** Qwen4's chat template accepts `xhigh`, `high`, `low` and `off`, and refuses `medium` with an
error. Whether OpenRouter passes `medium` through to that template, or maps it, has not been tested. A role that
keeps `medium` could fail at its first session.

## Questions for the founder

Each question has a recommendation.

1. **The reviewer.** Move the `reviewer` role to `openrouter/qwen/qwen4-35b-a3b` at `low`, after the hosted bench
   (QR-T01) and the image check (QR-T02) pass?
   - **Recommended:** yes, all five reviewers together.
   - Other: a separate role for the two screen reviewers, kept on Qwen 3.8 (a change to gungnir, odin and
     voluspa); or keep Qwen 3.8.
2. **The proof run's default.** Change `ygg-proof-run.sh` to the Qwen4 reviewer and `--reviewer-reasoning low`?
   - **Recommended:** yes, after question 1. A run that is compared with an older run passes the old reviewer
     with `--reviewer` and `--reviewer-reasoning`, and the proof-run guide says so.
3. **The planner and designer.** Move them to Qwen4 at `low`?
   - **Recommended:** yes, after one proof run with the new reviewer (QR-T04). Nothing has measured Qwen4 in these
     roles; that run is the first look.
4. **The retrospective.** Move it to Qwen4, at `high` (it is at `medium` today)?
   - **Recommended:** yes, with the planner, at `high`: the retrospective reads a whole run and is one session.

## What changes

| Repository | Change |
| --- | --- |
| `yggdrasil` | the v0 spec's table of decisions; the proof-run guide's defaults and its note on comparisons |
| `ouroboric` | `ygg-proof-run.sh`: the default reviewer and its effort, with its test |
| `gleipnir` | none; QR-T02 runs its existing paid image test again |
| `gungnir`, `odin`, `voluspa` | none, unless question 1 takes the separate role |
| the operator's run configurations | the four roles, by hand, after each step |

## Not in this change

- **Local models in the roles.** The local Qwen4 server serves no images yet (B-227), and the reviewer role needs
  them.
- **The implementer.** It stays `claude-code` `sonnet`.
- **Qwen4-Max** (`openrouter/qwen/qwen4-max`, $1.43 in and $4.28 out per million tokens). It costs more than Qwen 3.8.

---
title: Loop experiments plan
status: draft
date: 2026-12-17
related: [tasks.md, ../../../1-product/design/2026-12-17-loop-experiments-design.md]
style: spec
---

# Loop experiments plan

**Goal:** the operator runs a fast, repeatable comparison of local model setups (and later of loop parameters) on a
frozen task, gets a scored report, and the results are kept in Mimir with two retrospectives.

**Spec:** the [design doc](../../../1-product/design/2026-12-17-loop-experiments-design.md) is the spec of the
prototype (its §5 to §7a). The native `ygg experiment` command (design §8) gets its own spec after three real
experiments; it is not in this plan.

## Order

Six slices, each a stack of pull requests that runs end to end before the next begins (design §7).

```text
Slice 1  LX-T01 spec and candidate layers        LX-T02 block order
         LX-T06 lab graph + resolve spike        LX-T07 freeze spike             (T06, T07 have no dependency)
         LX-T08 candidate smoke
Slice 2  LX-T03 KPIs and the gate ► LX-T04 score and verdicts ► LX-T05 report
         LX-T01, T02, T03, T07, T08 ► LX-T09 run cells and the CLI
         LX-T09 ► LX-T10 the first real fast run                                  (operator-gated)
Slice 3  LX-T04, T05 ► LX-T11 record script ► LX-T12 Mimir folders and the check
Slice 4  LX-T04 ► LX-T13 diagnostics            LX-T14 retro steps and contracts
Slice 5  LX-T09, T11, T14 ► LX-T15 skills
Slice 6  LX-T16 compaction marker spike ► LX-T17 the Odin change proposal         (no dependency on the others)
```

Slices 1 and 2 are the prototype's core: after LX-T09 a comparison can run on scripted agents with no GPU, and after
LX-T10 on the real model server.

## Global constraints

- Every task starts from its repo's `origin/main` or from the branch of the task it stacks on, on a branch, test first.
  It ends with a pull request opened by `scripts/pr-open.sh` and pushed with `as-bot.sh`; a stacked PR has the earlier
  branch as its base and stays unarmed. No agent approves or merges.
- No Python dependency beyond the standard library and PyYAML 6.0.4 (the `standards` check's pin). Scripts run with
  `python3 -I`.
- Invariant 9: the operator's weights, model list, folders and accounts are never committed. Fixtures name no operator.
- Invariant 4: no script reads a credentials file or prints a token.
- A cell never writes to Mimir and never reads `results/` (design §9). Only `experiment_record.py` writes there.
- Tier 1 reads no hidden suite.
- The graphs `software`, `software-checks-once` and `software-scenarios` and the loop `implement` do not change; the
  lab graph is a generated, local copy.
- Scripts go in `scripts/` with a test in `scripts/tests/` and a row in the table of `AGENTS.md`.

## Risks

- **The freeze is unproved.** B-260's replay was made by hand once. LX-T07 is a spike; if no recipe works, stop and ask
  the founder before LX-T09.
- **The model server holds one model at a time and a reload takes minutes.** The runner's tests use a fake engine;
  only LX-T10 uses the real one.
- **The ISTA build needs a llama.cpp that may be newer than the image's.** LX-T08 finds out before anything is
  downloaded or run.
- **A compaction has no marker in Gleipnir today.** LX-T03 reads a `compactions` count when the transcripts give one
  and drops the row, and says so, when not.

## Review focus

- A cell killed halfway (server dies, timeout) is invalid or failed, never silently dropped: LX-T03, LX-T09.
- An `experiment.yaml` edited after the first cell is refused: LX-T01, LX-T11.
- Two arms with the same layer hashes, a reused baseline with a different Ygg build, and an N=1 experiment asked for
  "clear": LX-T01, LX-T04, LX-T09.
- A KPI that is zero in the baseline (cost on a local model) and a KPI missing from a cell: LX-T04.
- A record or report that would name the operator (home folder, login): LX-T11.

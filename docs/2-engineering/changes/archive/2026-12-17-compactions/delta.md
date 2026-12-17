---
title: Delta for Odin counts compactions
status: accepted
date: 2026-12-17
related: [proposal.md, tasks.md, ../../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec sections 2.2, 5 and 10.2

The founder approved the proposal on 2026-12-17, and the v0 spec holds this delta since CP-T04 folded it.

## 2.2 Core interfaces (Gungnir)

**Modified**, the usage of a result: `usage{inTok, outTok, cacheTok, turns, costUSD, costEstimated}` gains `compactions`.

```text
usage{inTok, outTok, cacheTok, turns, compactions, costUSD, costEstimated}
```

`compactions` is the number of times the harness compacted the session's context. It is an integer, zero when the adapter does
not report it, and `omitempty` in every encoding, so a result without it is the same document as before.

## 5 Agent adapters (Gleipnir)

**Added**, to the adapter contract: an adapter that can tell a compaction from a closing answer MUST count each one in
`usage.compactions`. A compaction step is not a turn of the work and MUST NOT be counted in `usage.turns`; an adapter that cannot
tell MUST report zero and keep counting as before. The scripted adapter reads `compactions` in a step's `usage`.

## 10.2 Metrics (`ygg metrics <run|range>`)

**Added**: `compactions` is printed for a session, a node and a run beside `turns`, and in the JSON as `compactions`
(omitted when zero). `ygg metrics --compare` gets a row for it; lower is better, and a row where both sides are zero is not
printed. The run record keeps the run's total.

**Unchanged**: caps, turn budgets and the exhausted-loop rules do not read it.

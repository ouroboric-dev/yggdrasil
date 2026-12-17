---
title: Odin counts compactions
status: accepted
date: 2026-12-17
related: [delta.md, tasks.md, ../../../../1-product/design/2026-12-17-loop-experiments-design.md, ../../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: direction
---

# Change proposal: Odin counts compactions

| | |
| --- | --- |
| **Author** | the loop-experiments session (Claude), for the founder's approval |
| **Part of** | the loop experiments design, section 8 (a separate change, which the prototype does not wait for) |
| **Process** | tier 2: one count, five places; the founder approves it before any code |
| **Changes** | `gungnir` (usage), `gleipnir` (the adapters), `odin` (`ygg metrics`, the compare rows and the record); `yggdrasil` (the spec, section 5 and 10.2) |

## Bottom line

A session on a local model fills its context and the harness compacts it: the model is asked to summarise, and the work goes
on from the summary. Today nothing counts that. In opencode's stream a compaction is a text step with no tool call, which a
closing answer is too, so Gleipnir counts it as one more turn. The loop experiments need the count: a model that compacts
five times in a task is slower and loses more than its turns say, and the experiment that compares context sizes
(100k against 256k against 512k) is about exactly that.

Add a `compactions` count to a session's usage and carry it to `ygg metrics`, the compare rows and the run record. It is
additive: a session that does not report it has none, and an old ledger reads as it did.

## Why

- **The question needs it.** The first experiment asks whether a quant that allows a bigger context is close enough to the
  current one. The answer is in how often each setup compacts, beside the turns and the time.
- **It cannot be counted from outside.** Without a marker, a count from the transcripts is a guess. The prototype
  counts from transcripts only if a marker exists (task LX-T16 finds out) and reads this field once it is there.
- **Small and additive.** One integer in the usage of an event, `omitempty`, in the places that already carry `turns`.

## What changes

1. **Gungnir**: `Usage` gains `compactions` (an integer, zero when absent); the ledger's usage events carry it when it is not
   zero.
2. **Gleipnir**: an adapter that can tell a compaction from a closing answer counts it and does not count it as a turn
   of the work; the scripted adapter takes `compactions` in a step's usage, so a test can plant it. An adapter that cannot
   tell reports none.
3. **Odin**: `ygg metrics` prints it for a session, a node and a run; `ygg metrics --compare` gets a row (lower is better);
   the run record keeps it.

## What does not change

- No node, graph or gate reads the count: it is a measurement, not a limit.
- A turn cap counts a compaction's step as before, so no existing run changes its stop.
- Old ledgers and records read as they did: no `compactions` means zero.

## The marker (found by the spike LX-T16)

On OpenCode 1.18.32 with a local model the stream does mark a compaction (gleipnir#70 holds the scrubbed stream and the
findings). After each compaction one extra `text` event follows, with `part.synthetic == true` and
`part.metadata.compaction_continue == true`; its text is the harness's own "Continue if you have next steps, ...". Ordinary
model text has neither field. The order is: `step_start`, `reasoning`, `text` (the summary), `step_finish` with reason `stop`,
the marker, then the next work step. The summary step looks exactly like a closing answer (text, no tool call, reason `stop`);
only the marker after it tells them apart, so the adapter must look one event ahead, or count the marker and take back the turn
of the step before it. In the run, 7 markers matched 7 summaries and the one real closing answer had none.

Not yet known: a run at the adapter's real limits (the spike used a 24k context), other OpenCode versions, an OpenRouter model,
and a compaction that errors before the marker. The first of these is a test of CP-T02, not a reason to wait.

## Approaches

| Approach | Trade-off |
| --- | --- |
| **A marker in the stream (found, preferred)** | exact; the spike found one; depends on a flag OpenCode could rename |
| A heuristic in Gleipnir (a text step after a long context, with a summary shape) | no change in opencode; can miscount, so the number is not evidence |
| Count in the experiment tool from the transcripts | no change in Odin; every consumer repeats it, and `ygg metrics` stays blind |

The spike found the marker, so the first row is the proposal. The founder approves it before any code.

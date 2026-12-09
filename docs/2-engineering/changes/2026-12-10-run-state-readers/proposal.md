---
title: A reader of run.json reads a run of a newer ygg; a writer refuses it and says why
status: accepted
date: 2026-12-10
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-graph-editor-watch.md, ../2026-12-09-first-look-attempt/proposal.md]
style: direction
---

# Change proposal: a reader of run.json reads a run of a newer ygg

## Bottom line

Odin reads a run's `run.json` by intent. A command that only reads the run, such as `ygg status` or the run's
page, reads the fields it knows and ignores the others. A command that may save the run, such as `ygg resume` or
`ygg approve`, still refuses a field it does not know, because saving would drop it. Its refusal now names the
fields and says to update ygg, in place of the decoder's raw error.

**The founder chose this split on 2026-12-10.** The schema stays `ygg.run/v3`. No approval point, cap, sandbox
rule or contract changes. Only `odin` changes. The page's own note about a newer run needs a contract change in
`gungnir`, so it is a follow-up task (SR-T02), not part of this change.

## Why

- **An added field broke an older reader.** `jormungandr#19` added `first_look` and `extra` to a loop's state, which
  `run.json` holds under `loops.<id>.state`. A run driven by a newer ygg wrote them. The graph editor's page,
  `ygg graph --project ... --run ...`, served by an older ygg build, then failed with
  `.../run.json: json: unknown field "first_look"`.
- **Every added field does the same.** Odin decodes `run.json` strictly (`run.LoadState`, which refuses unknown
  fields). The strict decode protects a writer, but every reader pays for it: `status`, `report`, `doctor`, the
  board and the page all stop on a run that a newer build wrote.
- **A writer must stay strict.** An older ygg that saved such a run would write it back without the new fields, and
  their state would be lost. Without `first_look`, a loop could get its extra attempt twice (change
  first-look-attempt).

## The rule

- A caller that never saves `run.json` MUST read a field it does not know without refusing the run. It reads the
  fields it knows, as before.
- A caller that may save `run.json` MUST refuse a field it does not know, and MUST save nothing. Its refusal MUST
  name every such field and say to update ygg, for example:

  ```text
  .../run.json was written by a newer ygg (it has fields this ygg does not know: extra, first_look); update ygg to go on with this run
  ```

- Both MUST still refuse what they refuse today: a `run.json` that does not parse, another schema, and a run of
  `ygg.run/v2`.
- `ygg doctor` reports a run of a newer ygg as a WARN with the same words, in place of its advice to resume.
- A state that a reader read with such fields MUST NOT be saved: Odin's `Save` refuses it with the same words, so a
  caller sorted as a reader by mistake still drops nothing.

## The callers

The readers and writers in `odin`, at `d004c95`:

| Caller | Kind | Why |
| --- | --- | --- |
| `internal/runview/reader.go` `readState` (the run view, the page) | reader | it builds the view and saves nothing |
| `internal/cli/cli.go` `printStatus` (`ygg status`) | reader | it prints the run |
| `internal/cli/report.go` (`ygg report`) | reader | it writes `report.md`, not `run.json` |
| `internal/cli/doctor.go` (`ygg doctor`) | reader | it checks the ledger and may stop a leftover process, and saves no `run.json` |
| `internal/tracker/local.go` (the board) | reader | it places tasks in columns |
| `internal/cli/bridge.go` `lastState` (the bridge's spend and stop) | reader | it reads the spend and the gate; its export opens the run as a writer |
| `internal/engine/uigate.go` `OpenUIReview` (the UI review page) | reader | it reads the design waiting at the gate and changes nothing |
| `internal/engine/uigate.go` `UIReview.Save` (the page's save) | reader | it writes the person's choices to the gate's files, not to `run.json`; `ygg approve` then needs the newer ygg |
| `internal/run/run.go` `open` (`resume`, `approve`, `reject`, `retry`, the bridge's export) | writer | it opens the run to advance it and save it |
| `internal/cli/cli.go` `retry` (the check before `OpenForRetry`) | writer | the command goes on to save; its first read refuses with the same words |
| `internal/run/ledgerline.go` `LogOutside` and `internal/cli/score.go` (`ygg score`) | writer | it appends to the ledger and saves the new anchor in `run.json` |
| `internal/runview/runviewtest` `Cut` (tests only) | writer | it saves the state it read |

`saveAnchor`, which `ygg score` uses, rewrites only the ledger anchor and keeps every other field as written. It
would not drop a newer field. It stays strict anyway: a run of a newer ygg should be scored by that ygg.

## What does not change

- The schema `ygg.run/v3`, and what Odin writes in `run.json`.
- The run list, which already reads `run.json` loosely (watch spec §3.6).
- What a writer accepts: a writer of this build refuses the same files as before, with clearer words.

## How it is proved

Odin's tests, for free (SR-T01):

- A `run.json` with an unknown field in a loop's state and one at the top: the read-only load reads it and names both
  fields; the writer's load refuses it with the words above.
- `run.Open` of such a run refuses it and leaves `run.json` as it was.
- A state read with such fields is not saved, and `run.json` stays as it was.
- The run view and its pack folder read such a run.
- `ygg status`, `ygg report` and `ygg doctor` read it, and `doctor` warns; `ygg approve`, `reject`, `resume` and
  `retry` refuse it with the words above, and `run.json` does not change.
- The board, the bridge's last state and the UI review page read it.

## Size

Two pull requests: this folder, and `odin` (M, most of it tests).

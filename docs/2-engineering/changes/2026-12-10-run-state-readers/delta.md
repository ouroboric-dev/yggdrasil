---
title: Delta for a reader of run.json that reads a run of a newer ygg
status: accepted
date: 2026-12-10
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../specs/2026-12-09-graph-editor-watch.md]
style: spec
---

# Delta: v0 spec §12 and §18, watch spec §3.6 and §3.7

The founder chose the split on 2026-12-10. This delta is not folded into the specs yet (SR-T00).

## v0 spec §12 Error handling

**Added**, a paragraph after the one that says `run.json` MUST be written atomically:

**A run of a newer ygg** (since 2026-12-10).

- A command that never saves `run.json` (`status`, `report`, `doctor`, the board, the run's page) MUST read a field
  it does not know without refusing the run, and MUST read the fields it knows as before.
- A command that may save `run.json` (`resume`, `approve`, `reject`, `retry`, `score`, the bridge's export) MUST
  refuse a field it does not know, and MUST save nothing. The refusal MUST name every such field and say to update
  ygg.
- Both MUST refuse a `run.json` that does not parse, another schema and a run of `ygg.run/v2`, as before.
- `ygg doctor` MUST report such a run as a WARN, with the words of the refusal.
- A state read with such a field MUST NOT be saved.

## v0 spec §18 Decision log

**Added**, a row:

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| A run of a newer ygg (2026-12-10, the founder; change run-state-readers) | a reader of `run.json` ignores the fields it does not know; a writer refuses them, names them and asks for a newer ygg | every caller strict, as before; every caller loose, which drops a newer ygg's state on the next save; a new schema for each added field |

## Watch spec §3.6 `ygg.run-list/v1` and the lock

**Modified**, the last sentence of the paragraph on an entry.

Was:

> The run view reads it with `run.LoadState`, and refuses what `ygg status` refuses.

Becomes:

> The run view reads it with `run.LoadStateToRead`, and refuses what `ygg status` refuses: a run of a newer build is
> read, and the fields this build does not know are ignored.

## Watch spec §3.7 Reading a run folder

**Modified**, a row of the table.

Was:

> | A `run.json` over the limit, that does not parse, of another schema, or of `ygg.run/v2` | `422`, with the words of `run.LoadState` |

Becomes:

> | A `run.json` over the limit, that does not parse, of another schema, or of `ygg.run/v2` | `422`, with the words of `run.LoadStateToRead` |

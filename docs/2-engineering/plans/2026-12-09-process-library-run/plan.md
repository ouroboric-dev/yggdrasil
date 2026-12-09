---
title: Process library plan, slice 1 (resolve and run)
status: draft
date: 2026-12-09
related: [tasks.md, ../../specs/2026-12-09-process-library.md, ../../../1-product/design/2026-12-09-process-library-design.md]
style: spec
---

# Process library plan, slice 1 (resolve and run)

**Goal:** `ygg run --graph voluspa/software` runs the `software` graph built from parts (steps and a loop in
Jormungandr, graphs in Voluspa), read at the commits the project pins, with parameters from the graph,
`factory.yaml` and `--set`, and every session gets the prompt it gets today.

**Spec:** [2026-12-09-process-library.md](../../specs/2026-12-09-process-library.md) §3.1 to §3.9 and §3.12,
criteria 1 to 9. **Design:** [2026-12-09-process-library-design.md](../../../1-product/design/2026-12-09-process-library-design.md).

Slices 2 (realms), 3 (editor, watch, the legacy packs' retirement) and 4 (skills) get their plans after this one is
in use.

## Order

```text
PL-T01 gungnir: library, step and loop contracts, HashTree            (no dependency)
PL-T03 gungnir: input names                                           (no dependency)
PL-T05 gungnir: factory.yaml and umbrella.yaml fields                 (no dependency)
PL-T01 ────────────► PL-T02 gungnir: graph parts and parameter declarations
PL-T01 ────────────► PL-T04 gungnir: the process record and its fingerprint
PL-T02, PL-T03 ────► PL-T06 gungnir/process: steps and loops in a graph
PL-T06 ────────────► PL-T07 gungnir/process: included graphs and ids
PL-T04, PL-T07 ────► PL-T08 gungnir/process: parameters and the record
PL-T08 ────────────► PL-T09 gleipnir: the session tool knows ygg.process/v1 (only if Odin's guard asks)
PL-T03 ────────────► PL-T10 odin: input names in prompts and task copies
                     PL-T11 odin: reading a library at a commit            (no dependency)
PL-T05, PL-T08, PL-T09, PL-T10, PL-T11 ─► PL-T12 odin: the process pack and the run
PL-T12 ────────────► PL-T13 odin: record.json and ygg pin
PL-T01 + contract-input merged ─► PL-T14 jormungandr: the steps and the implement loop
PL-T02, PL-T14 ────► PL-T15 voluspa: the graphs software and ui-design
PL-T13, PL-T15 ────► PL-T16 odin: the proofs
PL-T16 ────────────► PL-T17 yggdrasil: docs, pointers, and the founder's check
```

Gungnir's tasks merge first. Each later repository bumps `gungnir` as its task's first step, after the Gungnir task it
needs has merged.

## Global constraints

- Every task starts from its repository's `origin/main`, on a branch, test first, and ends with a pull request
  opened by `ouroboric/scripts/pr-open.sh`. No agent merges.
- No new Go dependency (spec §2). `gungnir/process` imports only `gungnir`, the standard library and
  `go.yaml.in/yaml/v3`, and reads libraries through `fs.FS`.
- No guardrail changes: no approval point, gate, mode, sandbox setting, check ladder or policy. Spec §3.5's list of
  what no parameter may set is enforced at parse, and its tests are never weakened.
- The legacy path does not change: `ygg run --graph software` (a pack in `graphs.dir`) and `--graph <dir>` behave,
  and refuse, word for word as before. Their tests are the guard.
- Ids of the flat graph match `^[a-z][a-z0-9-]*$`. No contract of the ledger, the run view or the run record
  changes except the fields the spec adds.
- Prompt bytes are moved, never edited: each `jormungandr/steps/<name>/prompt.md` equals its Voluspa prompt.
- Docs, plans and fixtures name no operator.

## Risks

| Risk | What happens | Answer |
| --- | --- | --- |
| `software` changes while it is rewritten (contract-input, B-310, the rebuild's fixes) | The parts drift from the pack | PL-T14 and PL-T15 start after contract-input merges and name the Voluspa commit they copy; PL-T16 compares the two field by field, so a later change to one copy and not the other fails a test |
| The process pack, a plain folder inside a git work tree, is hashed as committed | `Prepare` refuses it: "no file is committed" | `realm.LoadPlain` (PL-T12) hashes it as a plain folder; Odin owns `.factory/` |
| A library ref and a relative path look alike (`voluspa/software`) | An operator's path is read as a library | Spec §3.9: a configured library wins; `./` forces a path; PL-T12 tests both |
| Two copies of every prompt until slice 3 | An edit lands in one copy | PL-T16's byte check fails until both match; slice 3 removes the pack |
| The proofs need `voluspa` and `jormungandr` beside Odin | They skip in Odin's own CI | As the real-realms test today; PL-T16's pull request says where they ran |

## Review focus

1. A library folder whose `HEAD` moves while a run is paused: the resume reads its process pack and nothing of the
   folder (PL-T12, `TestAResumeReadsItsProcessPackNotTheLibrary`).
2. `--set` values with spaces around `=` or after commas, an empty value, and a name given twice: trimmed, refused,
   and refused, each with the parameter named (PL-T12, `TestSetValuesAreParsedByKind`).
3. `--graph software` when `graphs.dir` holds a pack `software` and `voluspa` is a library; `--graph
   voluspa/software` when the current folder holds `voluspa/software/`: the pack, then the library; `./voluspa/software`
   is the folder (PL-T12, `TestGraphNamesAPackALibraryGraphOrAFolder`).
4. A part whose prompt is a symbolic link, a part folder over the limits, a manifest over 1 MiB: refused, naming the
   part (PL-T06, `TestALibraryPartMustBeRegularFilesWithinLimits`; PL-T11 for the git side).
5. A first library run on a project whose `umbrella.yaml` has uncommitted changes: refused before any session, and
   the run folder removed, as the graph pin does today (PL-T12, `TestTheFirstLibraryRunPinsInOneCommitOrNotAtAll`).

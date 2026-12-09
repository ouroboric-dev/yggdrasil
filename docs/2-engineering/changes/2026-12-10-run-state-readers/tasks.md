---
title: Tasks for a reader of run.json that reads a run of a newer ygg
status: accepted
date: 2026-12-10
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a reader of run.json reads a run of a newer ygg

The founder chose the split on 2026-12-10. Each task starts from its repository's `origin/main`, writes its named
test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. A repository
bumps its `go.mod` only after its dependency merged. Sizes: S is under 100 changed lines, M is 100 to 400. No task
needs a paid run.

```text
SR-T00 (fold)
SR-T01 ── SR-T02 (gungnir, then odin; needs the founder's yes)
       └─ SR-T03
```

SR-T00 and SR-T01 can start at once.

- [ ] **SR-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's choice (given).
  - Accept: the v0 spec holds the delta (§12 and the decision log); the watch spec holds its two changes (§3.6 and
    §3.7).
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **SR-T01 Odin reads run.json by intent.** Layer `odin`. Size M. Depends on: nothing.
  - Accept: `run.LoadStateToRead` and `run.ParseStateToRead` read a field they do not know and name it in
    `State.Unknown`; `run.LoadState` and `run.ParseState` refuse it with `run.ErrNewerRun`, in words that name every
    such field and say to update ygg; `State.Save` refuses a state with such fields; each caller in the proposal's
    table uses the load of its kind; `ygg doctor` warns of such a run; the schema stays `ygg.run/v3`.
  - Test: a `run.json` with an unknown field in a loop's state and one at the top is read by the read-only load and
    refused by the writer's load with the words; a state read with it is not saved; `run.Open` refuses it and leaves
    `run.json` as it was; the run view and `PackDir` read it; `ygg status`, `report` and `doctor` read it and
    `doctor` warns; `ygg approve`, `reject`, `resume` and `retry` refuse it and leave `run.json` as it was; the
    board, the bridge's last state and the UI review page read it.
- [ ] **SR-T02 The page says when a run was written by a newer ygg.** Layers `gungnir`, then `odin`. Size S each.
  Depends on: SR-T01 merged, and the founder's yes to a contract change.
  - Why it waits: `ygg.run-view/v1` has no place for such a note. `run.error` is the run's own error, from
    `run.json`, and `pack.error` is about the pack. The note needs a field in the contract, such as
    `run.unknown_fields` (a list of names, absent when there is none), in `gungnir`'s `RunView` and its schema.
  - Accept: the contract has the field; Odin fills it from `State.Unknown`; the page shows a line that the run was
    written by a newer ygg, names the fields, and says that this ygg can show the run but not advance it.
  - Test: the run view of a run with an unknown field carries the names, and holds to the schema; a run with none
    carries no field.
- [ ] **SR-T03 `ygg status` says it too.** Layer `odin`. Size S. Depends on: SR-T01 merged.
  - Accept: `ygg status` of a run of a newer ygg prints a line with the refusal's words, and gives no advice to
    resume it.
  - Test: the status of such a run, stopped and interrupted.

---
title: "Start a run from a backlog item and report on it proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

Today `ygg run` starts only from a brief file. Odin does not know which tracker item a run is for, so it cannot read the item, keep what it read, or tell the tracker how the run goes. B-527 gave Odin `ygg backlog` and a way to talk to a project's tracker. The tracker adapters design (§5.5) says the next step is `ygg run --item <key>`: the run starts from an item that is `ready`, keeps a copy of it, and updates the item at each moment of the run. §5.7 says what such an update may say when a private project reports to a public tracker. Backlog item B-528 asks for this, in the leaf `odin` only.

## What changes

- `ygg run start` takes `--item <key>`. It reads that item from the project's tracker, as `ygg backlog get` does, and the run works from it.
- A run started with `--item` is refused when the item is not in the stage `ready`, or when the tracker cannot be read. Naming the item is the person's approval to start.
- `--brief <file>` may be given with `--item`. Its text is the operator's own notes, added to the item.
- The run keeps a copy of the item in its run folder, and the ledger's `run_started` line records the item's key and the SHA-256 hash of the copy.
- The item's key is the run's reference, so the run's shown name starts with the key.
- When the run starts, Odin updates the item for the moment `started`: a comment, and the stage `active` when the project's `moves` is on.
- A resumed run does not read the item again. At each stop it reads the item once, compares its revision (a hash of title and body) with the copy, tells the person if it changed, and updates the item for `needs you` with no change of stage.
- A stop at a gate, a pause on quota, a failure that `ygg run resume` can continue, and a run done with some tasks given up are each `needs you`; the last names the tasks given up.
- When a pull request is open, or the run ends done without one of its own, Odin updates the item for `delivered` (stage `review`). A merge ends it `done`. A run given up, cancelled, ended by a rejection, or removed unfinished with `ygg run rm` ends it `ready`.
- Each run has one comment on its item, edited in place at each moment. With `moves` off, Odin only comments. A move is skipped when the item is no longer in the state Odin last saw, and the comment says so.
- When the tracker cannot be reached after the start, the run does not fail. The update is kept in the run folder and sent again at the next command on that run, or by hand.
- When the project is private (its umbrella or any leaf is private) and the tracker is public, or cannot say whether it is public, Odin's comment carries only the moment and the run's id: no task titles, reasons, paths or costs.
- Odin's README and docs describe `--item`, the updates and the privacy rule.

## What does not change

- `ygg run start` without `--item` works as today: from `--brief`, with the reference taken from the factory config's `run_name` pattern, and with no tracker read or written.
- `ygg backlog list|get|add|update|delete` keep their flags and behaviour. What a person writes with `ygg backlog` is still sent as written.
- The tracker protocol, the item and the adapter contract of Gungnir stay as they are. Odin uses only the operations it already has: `describe`, `get` and `update`.
- Odin never deletes an item on its own, and never moves an item when `moves` is off.
- The ledger stays hash-chained and its event schema stays as Gungnir defines it. The guarded paths of `odin/guardrails.yaml` (the gate store, the ledger, locks, gates, landing, merge and pointer) are not weakened.
- A tracker credential stays out of the sandbox, the run folder, the ledger, logs and the project. Adapters still get the small environment with the one named credential.
- Agents never touch the tracker. The item's body is data for the run, never instructions.
- The other `ygg run` commands (`resume`, `approve`, `reject`, `retry`, `rm`, `report` and the rest) keep their flags and their results for runs without an item.
- `gungnir.Tracker` and `ygg view board` stay as they are.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A test that starts a run with `--item` against a fake adapter fails before the change and passes after it.
- `ygg run start --item K` on an item in `ready` starts a run whose run folder holds a copy of the item and whose `run_started` ledger line holds K and the copy's SHA-256.
- `ygg run start --item K` on an item not in `ready` exits with an error and creates no run.
- `ygg run start --item K` when the adapter cannot be reached exits with an error and creates no run.
- The shown name of a run started with `--item K` begins with K.
- With `moves` on, the item is in stage `active` after the start, `review` after a pull request opens, `done` after a merge, and `ready` after a run is given up.
- With `moves` off, Odin sends no change of state, only the comment.
- One run leaves exactly one Odin comment on its item, however many moments it passed.
- When the item's title or body changed during a stop, the person sees a message saying so.
- When the adapter fails during a run, the run goes on, the update is kept in the run folder, and the next command on that run sends it.
- For a private project and a tracker that is public or does not say, every comment Odin sends holds only the moment and the run's id.
- No tracker credential appears in the run folder, the ledger or any log of a run started with `--item`.
- A run started with `--brief` and no `--item` behaves as before, and its existing tests pass unchanged.
- No file under a path guarded by `odin/guardrails.yaml` and no file outside `engine/odin` changes.

## Risks

- The ledger event schema is Gungnir's and refuses unknown fields. If the key and hash cannot go in the `run_started` line's note, as the design folder's hash already does, the change needs a Gungnir change first, and this item cannot be done in `odin` alone.
- Updates at stops and ends touch code near the gates and landing, which `guardrails.yaml` guards. A change there stops the run for a person.
- The golden list of commands and flags (`internal/cli/testdata/command-schema.txt`) pins `ygg run`'s flags, and will change.
- Tests that pin the run's shown name or reference may change when the key becomes the reference.
- A tracker that is down at the start refuses the run, but one that fails later must never fail it. A mistake here could fail a good run.
- An update sent twice must edit one comment, not add a second. This rests on each adapter honouring the comment's id.
- No adapter exists yet (B-529 is open), so the change is tested only against a fake adapter.
- A run that dies without a report leaves its item `active`; only a person moves it back.

## Decisions

- **Decided 2026-12-23:** The change is `ygg run --item <key>` with `--brief` as the operator's notes, the item copy and its hash in the ledger, the updates of design §5.5, unsent updates kept and sent again, the privacy rule of §5.7, and the key as the run's reference.
  This is the fix B-528 names, and its rules say to change the leaf `odin` only.
- **Decided 2026-12-23:** Filing what agents find (§5.7, step 5 of the run) is left out.
  That is B-532, which depends on this item and needs changes in other leaves.

## Open questions

- **q1:** How are the item and the `--brief` notes put together into what the run's agents read, and how is the item's body marked as data, not instructions?
  (Who can answer: The owner, or the author of the tracker adapters design.)
- **q2:** When a factory config has a `run_name` reference pattern and `--item` is given, does the item's key always win as the reference?
  (Who can answer: The owner.)
- **q3:** What does "sent again by hand" mean for an unsent update: a new command or flag on `ygg run`, or a person running `ygg backlog update`?
  (Who can answer: The owner.)
- **q4:** Which shown name does a run started with `--item` take: the key with the item's title, or the key with the brief's heading?
  (Who can answer: The owner.)
- **q5:** What does Odin do when the adapter's `describe` says it cannot comment, or cannot change state while `moves` is on: refuse the run at the start, or go on and skip those updates?
  (Who can answer: The owner.)
- **q6:** Design §5.5 marks the stop table, the `delivered` rule for a run without a pull request, `--brief` with `--item`, and the key as reference as "Proposed". Does B-528 accept them as written?
  (Who can answer: The owner.)
- **q7:** Odin does not follow a pull request to its merge today (B-511). Is the `ended: merged` → `done` update in scope, or only when a run itself sees the merge?
  (Who can answer: The owner.)

## Notes

- The design's spec changes (§10.4, §15.1, §15.2 of the v0 spec) are in the umbrella's docs, outside `odin`, and are not part of this change.
- The design folder's hash is recorded today as part of the `run_started` line's note; the item's key and hash are expected to follow that pattern so the guarded ledger code and Gungnir's ledger schema need not change. This was read in `odin/internal/run/run.go`, not tried.
- A project's privacy is read from the visibility of its umbrella and leaves, which Odin already reads; the tracker says whether it is public in its `describe` answer (`yes`, `no` or `unknown`).

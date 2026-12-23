---
title: "ygg backlog list says what an adapter left out proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

A tracker adapter can now say, in its answer to `list`, how many items it holds and could not give (`left_out`, B-564). `ygg backlog list` does not read that number, and `ygg` throws away the adapter's standard error. So a person who lists the backlog cannot tell that items are missing. The tracker adapters design (§5.2, §5.4) says a list leaves an odd item out and says how many it left out. This change makes `ygg backlog list` pass that number on to the person.

## What changes

- When the adapter's answer to `list` has `left_out` above 0, `ygg backlog list` writes a line on standard error that gives that number and says the adapter left those items out.
- This line is separate from the line `left out <n> items whose state the stage map does not name`, which `ygg backlog list` writes today for its own count. When both counts are above 0, both lines are written.
- The same holds with `--json`: the line goes to standard error, never into the JSON on standard output.
- The odin README section on `ygg backlog` says that `ygg backlog list` also reports the adapter's left-out count on standard error.

## What does not change

- Standard output of `ygg backlog list` stays the same: one `<key>`, stage, state and title per line, tab-separated, or the JSON array with `--json`.
- The exit code of `ygg backlog list` stays the same: 0 done, 1 the adapter failed, 2 refused. A `left_out` above 0 is not a failure.
- With `left_out` absent or 0, `ygg backlog list` writes nothing new on standard error.
- The line `left out <n> items whose state the stage map does not name` keeps its words and its count, and counts only items whose state the stage map does not name; it does not add the adapter's number.
- `ygg backlog get`, `add`, `update` and `delete`, and `ygg run start --item`, do not change.
- How odin runs the adapter and checks its answer does not change: the adapter's own standard error is still discarded.
- The tracker protocol (`ygg.tracker-protocol/v1`) and its schema, which live in gungnir, do not change.
- No path that odin's `guardrails.yaml` guards is touched.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A new test, written first, runs `ygg backlog list` against a fake adapter whose `list` answer has `left_out` 3, and fails before the change because standard error does not give the number 3.
- After the change, that test passes: standard error holds a line that gives the number 3 as items the adapter left out.
- With an answer that has `left_out` 2 and one item whose state the stage map does not name, standard error holds both the adapter's line with 2 and the line `left out 1 items whose state the stage map does not name`.
- With an answer that has no `left_out`, or `left_out` 0, standard error of `ygg backlog list` is the same as before the change.
- With `left_out` above 0, standard output and the exit code of `ygg backlog list` are the same as for the same answer without `left_out`.
- The existing test `state the map does not name` in odin's backlog tests passes unchanged.
- `go test ./...` and `go vet ./...` pass in engine/odin.

## Risks

- Odin's go.mod pins gungnir at v0.0.0-20261223041617-1cf5a554b3d8. The copy of gungnir here has the answer's left-out field (B-564, gungnir #136), but this copy cannot show whether that pin already holds it. If it does not, odin cannot read the number without moving the gungnir pin, and the change cannot be done as the request states. See q1.
- Odin reads the adapter's answer without refusing unknown fields, so today an answer with `left_out` is accepted and the number is silently dropped. A test that only checks the exit code would not catch the missing line.
- A test or a script that matches the whole of standard error of `ygg backlog list` would see a new line when an adapter sends `left_out`.

## Decisions

- **Decided 2026-12-23:** `ygg backlog list` reports the adapter's `left_out` on standard error, only when it is above 0, as its own line apart from the count of items whose state the stage map does not name.
  The backlog item B-565 asks for exactly this, following design §5.2.
- **Decided 2026-12-23:** The change is made in the leaf `odin` alone, with a failing test first.
  The rules of the change request say so; the protocol side was done in gungnir by B-564.

## Open questions

- **q1:** Does odin's current gungnir pin (1cf5a554b3d8) already include the answer's left-out field from B-564 (gungnir #136)? If not, may this change move odin's gungnir pin in go.mod and go.sum, or must the pin move first in a separate change?
  (Who can answer: The owner, or whoever merged gungnir #136 and knows the pin history.)
- **q2:** What exact words should the new line use? A suggestion that mirrors today's line: `the adapter left out <n> items`. Should it name the adapter's command?
  (Who can answer: The owner of odin's command-line wording.)

## Notes

- What odin does now (internal/cli/backlog.go): `ygg backlog list` asks the adapter for `list`, applies the stage map, and writes `left out <n> items whose state the stage map does not name` on standard error when that count is above 0. It never reads `left_out`.
- The odin README already says that an item whose state the stage map does not name is left out and counted on standard error; it does not mention an adapter's own count.
- The copy of engine/gungnir in project/ has `TrackerAnswer.LeftOut` and the schema field `left_out`, and backlog.md marks B-564 done (gungnir #136).

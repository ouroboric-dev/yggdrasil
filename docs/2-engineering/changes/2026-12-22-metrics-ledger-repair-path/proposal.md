---
title: "ygg view metrics reads a ledger file and gives the repair path verdict proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

Backlog item B-520 made `ygg view metrics` the command that replaces the umbrella scripts `ygg-cost.sh` and `ygg-repair-path.sh`. But it cannot replace them yet. Both scripts take a ledger file, and `ygg-smoke-real.sh` and `ygg-proof-run.sh` pass them one from a run in another work folder. `ygg view metrics` takes only a run id and a project. It prints the cost and the tokens. It does not say whether a loop's finding was raised, fixed and closed (the repair path of B-109). It does not show the per_run cap beside the spend. So the two scripts cannot become thin wrappers (B-522), and they stay the only way to ask. Backlog item B-523 asks `ygg view metrics` to close this gap, in the leaf `odin` only.

## What changes

- `ygg view metrics` accepts `--ledger FILE`: a person can give it a ledger file, from any folder, in place of a run id.
- `ygg view metrics` prints the repair path verdict: either that a finding was raised, fixed and closed, or which step is missing.
- The repair path verdict sets the exit code: 0 when a finding took the whole path, 1 when none did.
- With `--config <factory.yaml>`, `ygg view metrics` prints the per_run cap of that config beside the spend.
- Every output line that the tests of `ygg-cost.sh` and `ygg-repair-path.sh` pin appears in the output of `ygg view metrics`, with the same wording.
- The usage text of `ygg` and the `odin` README show the new `--ledger` and `--config` options of `ygg view metrics`.

## What does not change

- `ygg view metrics <run-id>`, `ygg view metrics <first..last>` and `ygg view metrics --compare <run-id> <run-id>` keep taking a run id or a range and `--project`, and keep every line they print today.
- `ygg view metrics <run-id> --json` still prints the experiment record, the same document `ygg record` writes.
- The old name `ygg metrics` stays an alias of `ygg view metrics`.
- `ygg view metrics` reads and writes nothing in the run folder or the project: it stays read-only.
- For a run id, the ledger's hash chain is still checked against the anchor in `run.json`, and a changed or cut ledger still gives an error and no numbers.
- Bad usage still exits with code 2 (refused), and the other exit codes of `ygg` keep their meanings.
- The ledger format, the budget caps and how a run spends against them do not change.
- The umbrella's scripts and their tests do not change: only the leaf `odin` changes.
- The guarded paths of `odin`'s `guardrails.yaml` (among them the ledger package) are not weakened.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- `ygg view metrics --ledger FILE` prints the cost and the tokens of a ledger file that lies outside any project.
- For a ledger in which one finding was raised, fixed and closed, `ygg view metrics --ledger FILE` prints the verdict "finding raised, fixed, closed" and exits with code 0.
- For a ledger in which no finding took the whole path, `ygg view metrics --ledger FILE` names the missing step and exits with code 1.
- With `--config <factory.yaml>`, the output shows the per_run cap of that file beside the spend.
- Each line pinned by `ygg-repair-path.test.sh` (and by `ygg-cost.test.sh`, if it exists) has a test in `odin` that pins the same line for `ygg view metrics`.
- Those tests were written first and failed before the change, because `ygg view metrics` did not take `--ledger` and printed no repair path verdict.
- The existing tests of `ygg view metrics` and of the metrics it prints pass without being changed.
- Only files of the leaf `engine/odin` change.

## Risks

- The scripts `ygg-cost.sh` and `ygg-repair-path.sh` and their tests live in the umbrella `ouroboric`, not in this copy. The run must have them to write its tests first; without them it cannot know the lines it must keep.
- A bare ledger file has no `run.json` beside it, so there is no anchor to check its hash chain against, and no run id, mode, graph, config or roles to print. The run may be tempted to drop the check; that would weaken a guard.
- The ledger package of `odin` is a guarded path. If reading a ledger without its anchor needs a change there, the run stops for a person.
- If the repair path exit code also applies to `ygg view metrics <run-id>`, most runs (where no finding was raised) would exit with 1 instead of 0. Callers and tests that expect 0 today would break.
- Exit code 1 already means "a node failed" for `ygg run`. Using it for "no finding took the repair path" gives it a second meaning on another command.
- The harness section of `ygg view metrics` already counts "repaired" outputs. That is an output that broke its contract and was mended, not a loop's finding raised, fixed and closed. The two could be confused in the output or in the code.
- The tests of `ygg view metrics` and of the metrics text pin the current output. A new line in the wrong place could break them.
- The script's known faults (B-132: findings keyed by id alone, a reopen after a close ignored, the first finding named instead of the reviewer's) could be copied into `odin`, or fixed without being asked.

## Decisions

- **Decided 2026-12-22:** `ygg view metrics` takes `--ledger FILE` as well as a run, prints the repair path verdict with exit code 0 when a finding took the whole path and 1 when none did, and prints the per_run cap when `--config` is given.
  Backlog item B-523 asks for exactly this, so that `ygg-cost.sh` and `ygg-repair-path.sh` can become wrappers (B-522).
- **Decided 2026-12-22:** Only the leaf `odin` changes. The umbrella's scripts, their tests and their wrappers do not change in this run.
  B-523 and the rules of the change say only `odin` changes; B-522 turns the scripts into wrappers later.
- **Decided 2026-12-22:** The tests are written first, from the tests of `ygg-repair-path.sh` and of `ygg-cost.sh` if it has one, and keep every line they pin.
  B-523 asks for test first from those tests, and the rules of the change require a failing test first.

## Open questions

- **q1:** The scripts `ygg-cost.sh` and `ygg-repair-path.sh` and their tests (`scripts/tests/ygg-cost.test.sh`, `ygg-repair-path.test.sh`) are not in this copy; they are in the umbrella `ouroboric`. How does the run get them? Should they be placed in a `reference/` folder of this change, as B-520 did?
  (Who can answer: The owner who wrote B-523.)
- **q2:** A ledger file given with `--ledger` has no `run.json` and so no anchor. Should `ygg view metrics` check the hash chain within the file alone, look for a `run.json` beside the file and use its anchor when there is one, or read the file without a check and say so in the output?
  (Who can answer: The owner who wrote B-523.)
- **q3:** Does the repair path exit code (0 or 1) apply only with `--ledger`, or also to `ygg view metrics <run-id>`? Applying it to a run id changes today's exit code 0 to 1 for every run with no finding.
  (Who can answer: The owner who wrote B-523.)
- **q4:** Should the repair path verdict copy the script's behaviour as its tests pin it, or also take the fixes of B-132 (key findings by node and id, follow a reopen after a close, prefer the reviewer's finding)? B-523 does not ask for B-132.
  (Who can answer: The owner who wrote B-523 and B-132.)
- **q5:** Which lines does `ygg view metrics --ledger FILE` print, since the run id, mode, graph, config, brief and roles come from `run.json`? Only the lines the script tests pin plus cost, tokens and the verdict, or the full text with those fields marked as not recorded?
  (Who can answer: The owner who wrote B-523.)
- **q6:** Which parts of the per_run cap are shown with `--config` (dollars, tokens, turns), and does `--json` carry the verdict and the cap too? May `--ledger` be combined with a range or with `--compare`, or is that refused?
  (Who can answer: The owner who wrote B-523.)

## Notes

- Read in the copy: `engine/odin/internal/cli/metrics.go` (`ygg view metrics` takes `<run-id|first..last>`, `--json` and `--project`, and reads `.factory/runs/<id>`), `internal/metrics/collect.go` (it needs `run.json` and checks the ledger against its anchor), `internal/metrics/render.go` (the text lines), `internal/cli/cli.go` (usage and exit codes), and `odin`'s `guardrails.yaml`.
- Not found in the copy: `ygg-cost.sh`, `ygg-repair-path.sh`, `ygg-smoke-real.sh`, `ygg-proof-run.sh`, their tests, and the `reference/` folder of B-520. So this proposal cannot list the lines those tests pin.
- Found on the way, not part of this change: the accepted design of 2026-12-21 says `ygg metrics` already covers `ygg-repair-path.sh` because "the harness section already counts repairs". Those are repaired outputs, not a loop's repair path, so the design's claim was wrong; B-523 is the fix for it.
- Found on the way: B-088 says `ygg-cost.sh` fails on a number that arrives as a string. Whether `ygg view metrics --ledger` must accept such numbers depends on what the script tests pin.

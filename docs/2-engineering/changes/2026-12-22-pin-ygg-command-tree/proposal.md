---
title: "A test pins the ygg command tree to a data file proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The accepted change ygg-commands-from-scripts (2026-12-21) fixes the tree of `ygg` commands. That tree lives only in a proposal document, which a run cannot read. So B-524 could add `ygg gpu`, which the tree does not have, and no test failed (friction F34). B-534 has since removed `ygg gpu`. This change puts the tree in a data file in odin and adds a test that compares it with what `ygg help` prints. A new or missing command then fails the test, and adding a command means editing the data file, which a reviewer sees.

## What changes

- odin gets a data file, `internal/cli/testdata/command-schema.txt`, that holds the accepted command tree, one command per line.
- The file lists: `init`; `doctor` with the flags `--host`, `--gpu`, `--models`, `--project`, `--config`, `--root`; `project init`, `project sync`, `project deps bump`, `project guardrails`; `library pin`; `run start`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report`, `rm`, `clean`; `view status`, `metrics`, `board`; `graph`; `dashboard serve`, `url`, `rotate-key`, `workspace add`, `workspace list`, `workspace remove`, `workspace reindex`; `models setup`, `start`, `stop`, `status`, `load`, `template`, `clean` and the advanced `preset`, `server`, `sources`, `image`, `build`; `sandbox build`.
- Old command names (such as `ygg resume`, `ygg pin`, `ygg starter`) are aliases and are not in the file.
- odin gets a test that reads the output of `ygg help` and fails when `ygg help` shows a command the file lacks, or the file has a command `ygg help` lacks. The failure names the command.
- The test is written first and is seen to fail when the file misses one line.

## What does not change

- What `ygg help`, `ygg --help` and `ygg -h` print stays as it is now, word for word.
- Every `ygg` command, flag, alias and exit code behaves as it does now; this change adds only a test and a data file.
- The old command names keep working as aliases with their notice, as the table of old names in odin's command line says now.
- The existing tests in `internal/cli`, including the one that says `ygg gpu` is an unknown command and the golden file `testdata/golden/doctor-output.txt`, stay as they are.
- No other leaf, library, realm or the umbrella changes, and odin gets no new module dependency.
- No path that odin's `guardrails.yaml` guards is touched.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- The file `internal/cli/testdata/command-schema.txt` exists in odin and holds every command of the tree above, one per line.
- The new test passes on odin as it is after B-534.
- With one line removed from the file, the new test fails and its message names the command of that line.
- With a command added to the `ygg help` text that the file lacks, the new test fails and its message names that command.
- The `ygg help` output is byte for byte the same before and after the change.
- All other odin tests pass as before.
- The change touches only files in odin's `internal/cli`.

## Risks

- The `ygg help` text writes some commands as alternatives on one line (`dashboard serve | url | rotate-key`, `models start | stop | status | ...`) and `run [start]` with `start` optional. A test that reads that text too loosely could miss a command, or count a flag value as a command.
- The hidden command `ygg bridge` is in the command table but not in `ygg help`. Since the test reads `ygg help`, it does not see hidden commands, so a hidden command could still be added unseen.
- If B-534 were not in place, the test would fail on `ygg gpu`. In the copy read, B-534 is done: `ygg help` has no `gpu` line.
- The test pins the shape of the help text. A later change to the help layout must update the test's reading of it, not only the file.

## Decisions

- **Decided 2026-12-22:** The tree is held in `internal/cli/testdata/command-schema.txt` and checked against the output of `ygg help`, in odin only.
  Backlog item B-535 asks for exactly this, so that adding a command becomes a visible change to a file.
- **Decided 2026-12-22:** The tree is the one of the accepted change ygg-commands-from-scripts, plus `project guardrails` from its "Port, later" table; old names are aliases and are left out.
  B-535 gives this tree word for word.

## Open questions

- **q1:** How does the file write one command per line: full paths such as `models preset` and `dashboard workspace add`, and are the `doctor` flags one line each (such as `doctor --host`) or on the `doctor` line? Should the advanced `models` commands be marked as advanced in the file?
  (Who can answer: The operator who owns the backlog, or the design step of this change.)
- **q2:** Should the test also check flags of commands other than `doctor`? B-535 names flags only for `doctor`.
  (Who can answer: The operator who owns the backlog.)
- **q3:** Should hidden commands that `ygg help` does not show, such as `ygg bridge`, also be pinned? B-535 asks only about what `ygg help` shows; pinning them would widen the item.
  (Who can answer: The operator who owns the backlog.)

## Notes

- Read in the copy: odin's `ygg help` text in `internal/cli/cli.go` lists exactly the tree B-535 gives, and has no `ygg gpu` line, so B-534 is already in place.
- The `doctor` flags in `ygg help` today are `--host`, `--gpu`, `--models`, `--project`, `--config`, `--root`, matching B-535.
- `internal/cli/testdata/` holds `golden/` and `models/` today; there is no `command-schema.txt` yet.
- The accepted proposal is at `docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md` in the umbrella; this change does not edit it.

---
title: Run the first change on Yggdrasil's own code
status: draft
date: 2026-12-19
style: procedure
related: [../../2-engineering/plans/2026-12-12-change-graph/tasks.md, ../../2-engineering/specs/2026-12-12-change-graph.md, ../../2-engineering/changes/2026-12-19-guardrail-stop/proposal.md]
---

# Run the first change on Yggdrasil's own code

This procedure closes the four last tasks of the change graph plan: CG-T18 to CG-T21. The change is B-314, part 1:
`ygg graph` takes the pack from the run. Steps marked **founder** are yours. Steps marked **agent** an agent does,
on a branch, through a pull request. The agent never merges, never approves and never reads the hidden suite.

## Where it stands (2026-12-19)

| Task | Who | State |
| --- | --- | --- |
| CG-T01 to CG-T16: the change graph, the realm `nidavellir-go`, the free smoke | agent | done |
| The stop at `guardrail-change` in Odin, proved on a real engine | agent | done |
| CG-T17: the change request, `mimir/b314-graph-from-run/instruction.md` | founder | done and frozen |
| CG-T18: the release | founder | waits for B-401 (step 1) |
| CG-T19: the task's files in `mimir` | agent | waits for the release |
| CG-T20: the hidden suite in `huldra` | founder | open; can start now |
| CG-T21: the paid run and its report | founder, agent | waits for CG-T19 and CG-T20 |

CG-T20 does not wait for anything. Start it first.

## 1. The release (CG-T18)

A release moves the pin of `products/yggdrasil` in `ouroboric`. That path is guarded, so the release always stops for
you.

### Before the release

1. Read backlog item B-401. It says to remove the exception EX-2026-001 once the image `golang:1.26.12-bookworm` is 14
   days old. The record expires on 2026-12-22.
2. Check that the pull request that removes EX-2026-001 is merged in `yggdrasil`. If it is not, ask the agent to
   open it. Do not move the pin before it: from 2026-12-23 an expired exception fails the `lint` of `ouroboric`.
3. Read the exception EX-2026-003 in `standards/urd/exceptions.yaml`. It expires on 2026-12-22 too. Decide whether it
   needs its own removal before the release.

### The release itself

1. Ask the agent to open the `ouroboric` pull request that moves `products/yggdrasil` to the `main` of `yggdrasil`.
2. **founder:** Read the pull request. It changes the guarded path `products/yggdrasil`, and nothing else.
3. **founder:** Approve and merge it. That commit is the release.
4. In your clone, run `git pull`, then `git submodule update --init --recursive`.
5. Run `scripts/ygg-build.sh --out ~/ygg-it/bin-release/ygg --beside-path`.
6. Open `~/ygg-it/bin-release/ygg.build.txt`. Copy the full commit ids of `yggdrasil` and of `odin`. Give them to the
   agent: they go into CG-T19.

If `ygg-build.sh` refuses, it names the module that is dirty or behind. Fix that module, then run it again.

## 2. The task's files (CG-T19, agent)

The agent does this step after step 1.6.

1. The agent writes `mimir/b314-graph-from-run/task.toml` with the two base commits, the suite name `v1` and a budget.
2. The agent writes `environment/Dockerfile`, with Go 1.26.12, a module cache filled at the base commit and
   `GOPROXY=off`.
3. The agent tests that, in the image, with no network, Odin builds at the base commit.
4. **founder:** Set the budget in `task.toml` (`budget_usd`). The agent does not choose a number.
5. **founder:** Review and merge the `mimir` pull request.

## 3. The hidden suite (CG-T20)

The suite scores the run. No agent reads it, and no sandbox mounts it. Write it by hand, in a place no agent session
can reach.

1. In your `huldra` clone, create `b314-graph-from-run/v1/tests/`.
2. Write `manifest.json` in this form. Each `id` is the title of one test. `fail-to-pass` means it fails before the
   change and passes after. `pass-to-pass` means it passes both times.

   ```json
   {
     "schema": "ygg.suite/v1",
     "suite": "v1",
     "scenarios": [
       { "id": "a run is watched with no factory.yaml", "category": "watch", "kind": "fail-to-pass" },
       { "id": "a missing --config is still refused", "category": "watch", "kind": "pass-to-pass" }
     ]
   }
   ```

3. Cover what `instruction.md` pins, one scenario for each:
   - `ygg graph` with no `factory.yaml` and no `--config` serves a run.
   - A `--config FILE` that is missing is refused, with exit status 2.
   - The page takes the pack from `graph_dir` in the run's `run.json`.
   - `pack.state` is `changed` when a file of the pack changed after the run, and `pack.error` names what changed.
   - `pack.state` is `same` when nothing changed.
   - The check reads `graph_pack_sha256`, and `process_sha256` for a library run.
   - Behaviour that must not change: the flags, their defaults, and the other routes.
   - The change adds no module dependency.
4. Write `test.sh`. It builds `github.com/ouroboric-dev/odin/cmd/ygg` and finds Odin by that module path, never by a
   folder.
5. Make `test.sh` print one line on standard output when `YGG_SCORE_KEY` is set:
   `ygg-results/v1 <key> <report>`. The report is on one line.
6. Write the report in Playwright's JSON format. This is the only format Odin reads. For a Go suite, the reader needs
   only `suites[].specs[].title` and `suites[].specs[].tests[].results[].status`. The status is `passed`, `failed`,
   `timedOut`, `interrupted` or `skipped`.
7. Make every `id` in `manifest.json` the title of exactly one spec, and every spec title an `id`. A scenario on one
   side only is an error, never a pass.
8. Run the suite against Odin before the change. The `fail-to-pass` scenarios must fail. Run it against a solution you
   write. They must pass.
9. Keep the solution and the suite in `huldra`. Do not put either in `mimir`, in `yggdrasil` or in any project the
   run copies.

The agent can write the converter from `go test -json` to Playwright's report, and a reference solution to test the
suite, if you ask. It cannot write the scenarios: they are the hidden part.

## 4. The paid run (CG-T21)

### Before the run

1. Check that steps 1 to 3 are done.
2. **founder:** Decide the budget cap and say yes. This run costs money.
3. Make a fresh clone of `ouroboric`, with `products/yggdrasil` at the release and its submodules. Never run in your
   working copy.
4. Write a `factory.yaml` outside the clone. Copy `scripts/testdata/proof/factory.proof.example.yaml` and fill it in.
   Set:
   - `grader.tasks_dir` to your `mimir` clone and `grader.suite_dir` to your `huldra` clone;
   - the roles, and a `budget` cap in tokens and dollars;
   - `sandbox.engine` and its mount, from `ygg-engine.sh env`;
   - `realms.dir` and `libraries:` at the release's checkout, never the clone's.
5. Run `scripts/ygg-engine.sh check`. It must print that the engine answers.
6. Run `YGG_CMD=~/ygg-it/bin-release/ygg scripts/ygg-smoke-change.sh --guard` (the path `ygg-build.sh` printed). It
   must print `smoke-change: PASS`.

### The run

1. Run `ygg run --project <clone>/products/yggdrasil --config <factory.yaml> --graph voluspa/change --brief
   <mimir>/b314-graph-from-run/instruction.md`.
2. When it stops at an approval point, run `ygg review <run-id> <gate>`. Read the page. Approve or reject.
3. If it stops at `guardrail-change`, read the paths and what each guards. B-314 touches `internal/cli` and
   `internal/graphserve` of Odin, and the guarded paths of Odin do not include them. So a stop here is not expected.
   Approve only if you can say why the change must touch the path.
4. When the run ends, read `score.json` in the run folder. Do not give it to an agent session in the same run.

### After the run

1. **agent:** Write `docs/2-engineering/plans/2026-12-12-change-graph/report.md`: the reward, the cost in tokens,
   dollars and minutes, the reviewers' findings, the retrospective, and the landed diff beside what we would have
   written. Link the run's change folder. Put the numbers in B-314.
2. **founder:** Decide whether the run's work leaves the clone as pull requests. Until the pull-request script
   exists (stage 1, part 2), it leaves by hand.

## If something goes wrong

- The run stops with a hard stop that is not `guardrail-change`: read the gate file in `gates/` of the run folder. A hard
  stop takes `ygg approve` or a new run. It takes no rejection.
- The grade says the manifest and the results disagree: a scenario `id` and a spec title are not the same text. Fix
  the suite, then grade again.
- The run reaches the cap you set: it stops at the hard approval point `budget-cap`. Raise the cap in `factory.yaml`
  and approve, or start a new run.

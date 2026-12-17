---
title: Loop experiments tasks
status: draft
date: 2026-12-17
related: [plan.md, ../../../1-product/design/2026-12-17-loop-experiments-design.md]
style: spec
---

# Loop experiments tasks

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or
> superpowers:executing-plans to implement this plan task by task. Steps use checkbox (`- [ ]`) syntax for tracking.
> Steps marked **operator** are done by the operator, never by an agent.

**Goal:** a scored, repeatable comparison of loop arms on a frozen task, kept in Mimir, with two retrospectives.
**Architecture:** design §5 to §7a: a Python tool in the umbrella's `scripts/` (one module per job, one CLI) drives
`ygg` and `ygg-models.sh`, reads `ygg metrics --json`, and writes a derived report; a later slice adds the Mimir
writer, the diagnostics, two retro steps and skills. **Tech stack:** Python 3 with PyYAML, Bash, YAML, Go (slice 4
contracts, slice 6). **Spec:** the [design doc](../../../1-product/design/2026-12-17-loop-experiments-design.md).
Constraints, risks and review focus: [plan.md](plan.md).

Every task starts from `origin/main` of its repo (or the branch it stacks on), on a branch, test first (run the test,
see it fail, make it pass). It runs the repo's whole test suite and `uvx pre-commit run --all-files`, and ends with a
pull request opened by `scripts/pr-open.sh`. Those steps are not repeated below. Sizes: S is under 100 changed lines,
M is 100 to 400, L over 400. Tests are `scripts/tests/experiment-<name>.test.sh`, in the style of
`compare-records.test.sh`, with fixtures under `scripts/testdata/experiment/`. All modules are in `scripts/`, in the
`ouroboric` repo, unless a task says another.

## Slice 1: the frozen state and the candidates

### Task LX-T01: the experiment spec and the candidate layers

Size M. Depends on: nothing. Module `scripts/experiment_spec.py`; test `scripts/tests/experiment-spec.test.sh`.

**Interfaces, produces:**

```python
@dataclass(frozen=True)
class Arm:      name: str; layers: dict[str, dict]     # layers: weights, engine, harness, reasoning (design §5.1)
@dataclass(frozen=True)
class Spec:     id: str; mode: str; method_version: str; task: str; task_version: str; baseline: str
                arms: tuple[Arm, ...]; repeats: dict[str, int]; seed: int; weights_sha256: str
def load_spec(path: Path) -> Spec                      # raises SpecError(reason) on any fault
def layer_hashes(arm: Arm) -> dict[str, str]           # sha256 of each layer's canonical JSON
def differing_layers(a: Arm, b: Arm) -> list[str]      # sorted layer names whose hashes differ
def comparability_key(spec: Spec, arm: Arm, env: dict) -> str   # design §5.8: task, layer hashes, engine digest, build, lab hashes, reviewer, method
```

- [ ] Write the failing tests: `load_spec` refuses, each with a one-line reason naming the field: no baseline arm, a baseline
  not among the arms, mode not `fast` or `full`, a full-mode arm with fewer than 3 repeats or a baseline with fewer
  than 6, a seed that is not an integer, a missing `weights_sha256`, two arms with equal layer hashes. `differing_layers`
  of `iq3-100k` against the baseline is `["weights"]`; of `iq3-256k` it is `["engine", "weights"]`.
- [ ] Implement them. Canonical JSON is `json.dumps(layer, sort_keys=True, separators=(",", ":"))`. Fast mode forces
  every arm to 1 repeat and ignores `repeats`.
- [ ] Add the fixture `scripts/testdata/experiment/exp1-fast.yaml`: the four arms of design §7a with their layer values.

### Task LX-T02: the seeded block order

Size S. Depends on: LX-T01. Module `scripts/experiment_plan.py`; test `experiment-plan.test.sh`.

**Interfaces, produces:** `Cell(arm: str, repeat: int, position: int)`;
`plan_cells(spec: Spec, reuse: set[str] = frozenset()) -> list[Cell]`: one block per repeat, every arm in a random
order from `random.Random(f"{spec.seed}:{repeat}")`; arms named in `reuse` are left out of the blocks.

- [ ] Tests: the same spec gives the same order twice; a different seed gives another order; each block holds every arm once;
  `fast` has one block; `reuse={"baseline"}` leaves the baseline out and keeps the others' positions in order.
- [ ] Implement it.

### Task LX-T06: the lab graph and the resolve spike

Size M. Depends on: nothing. Script `scripts/lab-graph.py`; test `scripts/tests/lab-graph.test.sh`. A spike: its
deliverable includes a note of what resolved and what did not, in the pull request.

**Interfaces, produces:** `lab-graph.py --voluspa DIR --out DIR` writes a local library `lab` (a `library.yaml` with
`levels: [graphs, steps, loops]`) holding the graph `lab/software`: a copy of `voluspa/software`'s `graph.yaml` with
these parameters added, and nothing else changed: `implement-loop` (kind `loop`, default `jormungandr/implement`, sets
`tasks.implement.loop`), `attempts` (kind `count`, default 3, min 1, max 10, sets `tasks.implement.attempts`) and
`reviewers` (kind `steps`, default the three reviewers, sets `tasks.implement.reviewers`).

- [ ] Test: the output differs from the source graph only in `name`, the header comment and those three `params:` lines
  (as `checks_once_test.go` does for its copy). A second run changes nothing.
- [ ] Spike: write a Go test in a scratch copy of `gungnir/process` (not committed) that resolves `lab/software` with a
  factory.yaml naming `libraries: lab: { dir: ... }` next to the pinned libraries, with `--set attempts=1`. Record in the
  PR whether the resolver accepts a local library, whether `sets: tasks.implement.loop` reaches the node inside the
  foreach, and the exact `sets` path that works. If it does not, record the nearest one that does and **stop and ask the
  operator**.
- [ ] Implement the generator with the path the spike found.

### Task LX-T07: the freeze

Size L, a spike. Depends on: nothing. Script `scripts/experiment-freeze.sh`; test `scripts/tests/experiment-freeze.test.sh`
(on scripted agents, no GPU). Output: a frozen task folder, as design §5.6 `loop-tasks/<id>/<version>/`.

**Interfaces, produces:** `experiment-freeze.sh --run RUN_DIR --node tasks --task TASK_ID --out DIR` writes
`manifest.yaml` (the source run id, the Ygg build, the node, the task id, the leaf commit, the sha256 of each file),
`state/` (the run's accepted outputs up to the node, as B-260 found them), and `leaf.bundle` (`git bundle` of the leaf at
the commit before the task). `experiment-freeze.sh --thaw DIR --project DIR2` makes a project from it where a run starts
at the tasks node with the real roles.

- [ ] Re-do B-260's replay on the smoke fixture `odin/testdata/smoke-content`: freeze a finished scripted run, thaw it into
  a new project, run it with the scripted agents, and assert the task lands and the ledger holds no upstream session.
- [ ] Write the recipe, and what had to be found out (the 262,144-byte answer limit and the UI gate, B-260), into the PR.
  If no recipe works, **stop and ask the operator** before LX-T09.
- [ ] The manifest has no absolute path and no operator name: a test greps both.

### Task LX-T08: the candidate smoke

Size M. Depends on: LX-T01. Script `scripts/experiment-smoke.py`; test `scripts/tests/experiment-smoke.test.sh` (with a
fake `ygg-models.sh` on PATH).

**Interfaces, produces:** `experiment-smoke.py --spec FILE [--arm NAME] --models FILE` loads each arm's candidate through
`ygg-models.sh load` at its own context, sends one chat request to the server's `status` URL, and prints one line per arm:
`PASS <arm> <load_s> <tokens_per_s>`, `FAIL <arm>: <reason>` or `DOES NOT FIT <arm>: <reason>` (out of memory, or the load
failed). Exit 1 if any arm failed; 0 with a DOES NOT FIT only if the spec allows it (`allow_not_fit: true`).

- [ ] Tests with the fake script: a pass, a load that prints an out-of-memory line (DOES NOT FIT), a server that answers
  nothing (FAIL). It never prints the models file.
- [ ] Implement it. A check of the image's llama.cpp for the `--ple` flag is `FAIL <arm>: the server does not know --ple`
  when the load's log says so.

## Slice 2: run, score, report

### Task LX-T03: the KPIs, the gate and the classes of a cell

Size M. Depends on: nothing. Module `scripts/experiment_kpis.py`; test `experiment-kpis.test.sh`; fixtures
`scripts/testdata/experiment/metrics/{pass,fail-timeout,invalid-oom}.json` taken from real runs and scrubbed.

**Interfaces, produces:**

```python
def cell_kpis(metrics: dict, task_id: str, compactions: int | None) -> dict[str, float | None]
    # from the tasks node only: metrics["tasks"][i]["usage"] for active turns and tokens, loops, harness (repaired + blocked),
    # findings; the keys are the rows of design §5.4; None when the record has no value
def classify(metrics: dict, task_id: str, run_failure: str | None) -> tuple[str, str]
    # ("pass" | "fail" | "invalid", reason): invalid for out-of-memory, an unreachable server and check-unavailable;
    # fail for a task that did not land and for the 30-minute cap
```

- [ ] Tests on the three fixtures: the KPI values, `("pass", "")`, `("fail", "time cap")`, `("invalid", "out of memory")`.
  A cell whose metrics lack a KPI gives `None` for it, never 0.
- [ ] Implement them. `compactions` is passed in by the runner (counted from the transcripts) or `None`.

### Task LX-T04: the score and the verdicts

Size M. Depends on: LX-T03. Module `scripts/experiment_score.py`; test `experiment-score.test.sh`; golden files
`scripts/testdata/experiment/score/*.json`.

**Interfaces, produces:**

```python
def score_arm(spec: Spec, baseline: list[Cell], arm: list[Cell], weights: dict[str, float]) -> ArmResult
# ArmResult: pass_rate, unreliable: bool, rows: {kpi: Row(values, median, label: "clear-better"|"clear-worse"|"inconclusive"|"left out")},
#            score: float | None, closeness: "close enough"|"not close enough"|"inconclusive"|"screening: promising"|"screening: worse"|"screening: unclear"
def baseline_ok(cells: list[Cell]) -> bool          # at least 2 of 3 pass (design §5.3)
```

- [ ] Tests (golden): a log-ratio score for known medians; a KPI of zero in the baseline is "left out" and named; "clear" needs
  every cell of the arm better than every cell of the baseline; the non-inferiority rule (design §5.5) says "close enough"
  only when no quality KPI is clear-worse **and** at least one quality KPI is clear-better or equal on all cells — an
  arm with only inconclusive KPIs is `inconclusive`; in fast mode the closeness is only a `screening:` value and
  `clear-*` is never produced; an arm with a failed cell is `unreliable` below the baseline's pass count; a baseline
  that passes 1 of 3 is refused.
- [ ] Implement them. The weights file is a mapping of KPI name to a number; a KPI without a weight is shown, not scored.

### Task LX-T05: the report

Size M. Depends on: LX-T04. Module `scripts/experiment_report.py`; test `experiment-report.test.sh`; golden
`scripts/testdata/experiment/report/exp1-fast.md`.

**Interfaces, produces:** `render_report(spec: Spec, results: dict[str, ArmResult], cells: list[Cell], notes: list[str]) -> str`:
the setup (build, pins, frozen task, arms with their differing layers), the table (pass rate first, then every KPI with each
cell's value), the score under each weights file named, the verdicts, "does not fit" and invalid cells listed, and
the notes. It is deterministic: no time stamps, no absolute paths.

- [ ] Golden test on the fast four-arm fixture; a second render is byte-identical; a test greps the output for the home folder
  and the login of the machine running it (none).
- [ ] Implement it.

### Task LX-T09: run the cells, and the CLI

Size L. Depends on: LX-T01, LX-T02, LX-T03, LX-T07, LX-T08. Modules `scripts/experiment_run.py` and `scripts/experiment.py`;
test `scripts/tests/experiment-run.test.sh` (a fake engine: a script on PATH that stands for `ygg` and `ygg-models.sh`).

**Interfaces, produces:** `experiment.py plan|smoke|run|score|report|extend --spec FILE --project DIR [--weights FILE]
[--reuse-from DIR]`. `run` takes each cell of `plan_cells` in order: loads the arm's candidate (`ygg-models.sh load`,
timing the load apart), thaws the frozen task into a fresh leaf checkout in the one project folder, runs `ygg run` with
the arm's factory.yaml and `--set` values, and writes `cells/<arm>-<repeat>.json` (the run id, the Ygg build, the layer
hashes, `cell_kpis`, the class and reason, the final ledger hash, the load time). An `invalid` cell is run once more.
`extend --repeats N` adds blocks to a finished experiment. `run` asks, on a terminal, `reuse baseline cells from
<experiment-id>? [y/N]` when a matching comparability key exists in `--reuse-from`, and never reuses without a yes
(`--reuse yes|no` answers it for a script).

- [ ] Tests with the fake engine: the order follows the seed; an out-of-memory load gives an invalid cell that is rerun once
  and then reported; a cell that hits the cap is `fail`; reuse asks and a `no` runs the baseline; `extend` adds blocks and
  keeps the old cells; a spec edited after the first cell is refused (its hash is written beside the cells).
- [ ] Implement them. The runner never reads or writes Mimir (a test greps the module for `mimir`).
- [ ] Add the row for each script to the table in `AGENTS.md`.

### Task LX-T10: the first real fast run

Size S, **operator-gated**. Depends on: LX-T09. Steps marked **operator** are the operator's.

- [ ] **operator:** download the ISTA `IQ3_XXS` file into the models folder, and add the three `iq3-*` entries to the local model
  list (the author prepares a generic example entry in `scripts/testdata/models/`). The choice of n-gram table is the
  operator's current one.
- [ ] Run `experiment-smoke.py` on the four arms and write the result into the PR. A `DOES NOT FIT` arm is a result.
- [ ] The author brings two or three frozen-task candidates from the finished runs (design §7a) for the operator to pick.
- [ ] Run the fast experiment and keep the local report; its numbers go to the operator, not to a repo, until slice 3.

## Slice 3: the records in Mimir

### Task LX-T11: the record script

Size L. Depends on: LX-T04, LX-T05. Script `scripts/experiment-record.py`; test `experiment-record.test.sh`.

**Interfaces, produces:** `experiment-record.py [--check] [--mimir DIR] EXPERIMENT_DIR`: copies the spec, the cells, the
diagnostics (when present), the report and the retros into `DIR/results/<id>/` and the frozen task into
`DIR/loop-tasks/<id>/<version>/`; never rewrites a record ("kept"); refuses a cell not in the spec, a spec whose hash
differs from the cells', and any content that names the operator (login or home folder as a whole word, as
`check-repos.sh --check operator` finds them). `--check` prints `MISSING`, `BAD CONTEXT`, `NOT COMPARABLE`, `STALE REPORT`
or `STALE INDEX` lines, one per fault, and exits 1; it writes nothing.

- [ ] Tests: record twice (the second is all "kept"); a report edited by hand is `STALE REPORT`; a cell from another spec is
  refused; a path under the home folder is refused; two experiments with different `method_version` are `NOT COMPARABLE`.
- [ ] Implement it, reusing the refusal helper of `impeccable_context.py` where it fits.

### Task LX-T12: Mimir's folders and its check

Size M. Repo `mimir`. Depends on: LX-T11. Files `mimir/scripts/check-results.sh`, `mimir/scripts/check-results.test.sh`,
`mimir/results/METHOD.md`, `mimir/README.md`, `mimir/AGENTS.md`.

- [ ] Test: a fixture `results/` tree passes; each fault of LX-T11's `--check` fails the script.
- [ ] Implement it by calling the umbrella's `experiment-record.py --check` through a pinned path in CI; add `METHOD.md` with
  `method_version` 1 and its rules (design §5.5, §6), and the sections of `README.md` and `AGENTS.md` that say loop tasks
  and results are new files, never changed in place.

## Slice 4: the diagnostics and the retrospectives

### Task LX-T13: the diagnostics

Size M. Depends on: LX-T04. Module `scripts/experiment_diag.py`; test `experiment-diag.test.sh`; golden fixtures.

**Interfaces, produces:** `diagnostics(spec, cells, results) -> dict` with the keys of design §6: `noise_floor` (the spread of
the two halves of the baseline's cells, or `null` and why), `power`, `gate_saturation`, `clear_share`, `order_effects`,
`weight_dominance` (the ranking under each weights file), `judge_overlap`, `confounding` (per arm, from `differing_layers`),
`tooling_health`.

- [ ] Golden tests for each key on a fixed set of cells, and for `null` with the reason when the data is too small (fast mode).
- [ ] Implement them.

### Task LX-T14: the retro steps and their contracts

Size L. Repos `gungnir`, `jormungandr`, `havamal` (one PR each, stacked in that order). Depends on: nothing. Guarded path:
`gungnir/schema/**`; the PR body says it loosens nothing.

**Interfaces, produces:** the contract `ygg.experiment-retro/v1` (categories `noise`, `power`, `gate`, `confounds`,
`task-coverage`, `weights`, `judge-bias`, `tooling`; each proposal has `category`, `severity`, `text`, `diagnostic`); the
steps `jormungandr/experiment-retro-factory` (input `record`-like report, output `ygg.retro/v1`) and
`jormungandr/experiment-retro-method` (input the report and the diagnostics with blind labels, output
`ygg.experiment-retro/v1`); the Havamal skills `experiment-retro-factory` and `experiment-retro-method`.

- [ ] Gungnir: schema and corpus tests, one bad case per category and a proposal with no `diagnostic` refused.
- [ ] Jormungandr: the steps and their prompt-hash tests; the existing `retro` step does not change byte for byte.
- [ ] Havamal: the two skills.

## Slice 5: the skills

### Task LX-T15: the operator skill

Size S. Depends on: LX-T09, LX-T11, LX-T14. File `.claude/skills/experiment/SKILL.md` in the umbrella (the skill calls
the scripts; it never reimplements one).

- [ ] A test (`skills-experiment.test.sh`) checks that the skill names only scripts that exist and no operator path.
- [ ] Write the skill: interview into `experiment.yaml`, `experiment.py smoke`, `run`, `score`, `report`, the record script, and
  where to ask the operator (reuse, a stop at LX-T07's or LX-T08's failure).

## Slice 6: compactions in Odin

### Task LX-T16: the compaction marker spike

Size S, a spike. Repo `gleipnir`. Depends on: nothing.

- [ ] Run a real opencode session on the local model past its compaction buffer; keep the raw stream in the PR (scrubbed). Record
  whether the stream has a marker that tells a compaction from a closing answer, and which.
- [ ] If there is none, say so, and **stop and ask the operator**: the Odin change then needs an opencode change or a heuristic.

### Task LX-T17: the Odin change proposal

Size S. Repo `yggdrasil`. Depends on: LX-T16. File `docs/2-engineering/changes/2026-12-xx-compactions/proposal.md` (and the
delta), in the style of the other changes.

- [ ] Write the proposal and delta for a `compactions` count: the event's usage (Gungnir), the adapter (Gleipnir), `ygg metrics`,
  the compare rows and the record (Odin); additive, `omitempty`. The founder approves it before any code.

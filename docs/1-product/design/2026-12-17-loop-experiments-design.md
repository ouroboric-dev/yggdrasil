---
title: Loop experiments design doc
status: proposed
date: 2026-12-17
related: [../roadmap.md, 2026-12-09-process-library-design.md, ../../2-engineering/backlog.md]
style: direction
---

# Loop experiments design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.5), from a brainstorming session held 2026-12-16 and 2026-12-17 |
| **Within** | the process library design: parts declare parameters, and a run sets them |
| **Engineering specs** | none yet. A prototype first (§7), a separate Odin change for compactions (§8), then a spec for the native command (§8) |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the session. **Proposed** is the author's call, with its reason.

> **Changed by [model endpoints](2026-12-29-model-endpoints-design.md) (2026-12-29), from the switch to endpoints
> on.** Where an arm runs, and with which effort, is said in another way:
>
> - The place of an arm is its run file (`ygg run --serve FILE`), which the arm names with `serve`. An arm at another
>   endpoint also says so in its `engine` layer.
> - The model list no longer gives the reasoning effort of a local role. The role's `reasoning` does, within the
>   `efforts` of the model at its endpoint. This holds for OpenCode and for pi.
> - A cell's config names its model by the common name. The operator's model list still starts the server, until the
>   last step of that change.

## 1. Summary

To improve a graph, the operator has to run it and look. A full run takes long and costs money, and the planner
varies between runs, so a change to the inner loop is buried under everything upstream of it. This design makes
the change measurable: freeze the state just before the tasks, run the loop under two or more settings several
times each, score the runs against one baseline with weights the operator owns, and let a retrospective turn what
the runs show into proposals for the next experiment.

The experiments tune the task loop of the `software` graph, `jormungandr/implement` (implementer, the realm's checks,
three reviewers, up to three attempts), and the setup it runs on. **The first experiment** asks whether a smaller
quant of the local model, which leaves room for a much larger context, stays close enough to the current quant
(§7a). The loop shape comes second.

## 2. Intent

- **Decided:** run the full graph less to get feedback. A cell of one frozen task, or a handful of tasks of a
  Mimir brief, is the unit of an experiment.
- **Decided:** define how we measure before we change anything, so a KPI before and after means something.
- **Decided:** some changes will be tradeoffs, not wins. The operator sets a weight for each KPI, and one overall
  score follows.
- **Decided:** fast and repeatable. A cell takes 5 to 10 minutes, and not more than 30 minutes on a baseline we
  define. No cost cap for now: Claude Code is on a subscription, OpenRouter has its own hard caps, and local
  models are free.
- **Decided:** use Yggdrasil and Odin. Two retrospectives run at the end: one proposes changes to the harness, loop,
  graph and parameters, and one proposes how to make the experiment itself fairer and better.
- **Decided:** a **fast mode** for screening: one run per arm and fewer tier 2 tasks, with weaker verdicts (§5.8).
- **Decided:** the number of context compactions is a result of every cell, and it also becomes a metric of Odin (§8).

## 3. Goals, non-goals, anti-goals

### Goals

1. One command-line flow from a baseline and a variant to a report that says which is better, by how much, and
   whether the difference is bigger than the noise.
2. The same flow works for any loop or step parameter a graph exposes, not only the implement loop.
3. A run of the flow can be reproduced: the frozen state, the variant and the Ygg build are named in its report.

### Non-goals

- No automatic application of a proposal. A person approves a change to a graph, a prompt or a default.
- No new metric in Odin in the prototype. The scorer reads what `ygg metrics --json` gives, and the compactions are
  counted from the transcripts if opencode marks them reliably (§5.4). The native metric is a separate change (§8).
- No hosted-model reference in the first experiment. It is wanted, but later (§7a).

### Anti-goals

A failure even if it works:

- A variant that wins on speed and loses on quality. The pass rate and the quality KPIs come first in every table, and
  "close enough" is a pre-registered rule, not a feeling (§5.5).
- A hidden suite that an agent can read. Tier 1 never touches one.
- A score the operator cannot explain to someone else from the report alone.
- An operator's own weights, paths or accounts committed to a repo (invariant 9).

## 4. Approaches

1. **A script layer on what exists.** A script in the umbrella's `scripts/`, with a test, drives freeze, run,
   collect, score and retro. **Chosen to start**: it needs almost no engine change, and the design can still move.
2. **A native `ygg experiment` command in Odin.** The same flow in Go, with a spec. **Chosen as the end state**
   (**Decided**): it waits until the flow has run a few real experiments and its shape is known.
3. **Mimir and Harbor only.** Whole-brief runs with the hidden suite as the measure. Not chosen as the main path:
   slow, costly, and the loop's effect is buried upstream. It stays as tier 2, the confirmation (§5).

## 5. Measurement

### 5.1 The cell and the experiment

A **cell** is one run of one variant on one frozen state: (frozen state, task set, variant, repeat index). An
**experiment** is a baseline and one or more variants, called **arms**. In full mode (**Decided**, with N from the
operator) the baseline runs N=6 cells, which also give the A/A calibration, and every other arm N=3, because model
runs are noisy and a delta from one run is not trusted. Fast mode is in §5.8.

A **variant** is a named set of overrides on the baseline, along these dimensions (**Decided**: the operator wants
to find the best model for the local setup, and the harness that suits that model best):

| Dimension | Where it lives today | How a variant sets it |
| --- | --- | --- |
| **Model** and its reasoning effort | a role's `model` and `reasoning` in factory.yaml | the variant's factory.yaml |
| **Harness**: the agent adapter | a role's `agent` (`claudecode`, `opencode`, `scripted`) in factory.yaml | the variant's factory.yaml |
| **Prompt and skills of a reviewer, planner or other step** | a step's `prompt.md` and `skills: [...]` | a named copy of the step in the lab library, chosen by a graph parameter of kind `step` |
| **Prompt and skills of the implementer** | the **realm** of the leaf (`pack.yaml`: `implementer: prompts/implementer.md`), not a step | a copy of the realm, chosen in the variant's factory.yaml (`realms.dir`) |
| **Which role runs a node** | `role` of a node | a graph parameter of kind `role` |
| **Loop shape**: `attempts`, `reviewers` | the loop's own parameters; the `software` graph does not expose them | the lab graph exposes them (below) |
| **Turn caps and timeouts** | exposed by the `software` graph | `--set` |

A **model candidate** is more than weights (**Decided**). It is the base model, the specific quant, the reasoning
level, the context limit and the compaction buffer, and the engine's settings (such as the precision of the KV cache
and speculative decoding). A cell record keeps it in four **layers**, each with its own hash, so a difference names
the layer that changed (§6, confounding):

| Layer | Holds | Lives in |
| --- | --- | --- |
| `weights` | the file's hash, the quant, its source, the n-gram table's hash | the operator's model list |
| `engine` | the llama.cpp image digest and arguments, the KV cache types, the context limit | the model list, passed to llama.cpp |
| `harness` | the opencode version, the compaction buffer, the prompts and the skills | opencode's own config, the steps, the realm |
| `reasoning` | the reasoning effort | the model list (a local role takes it from there) |

A variant may change more than one layer (**Decided**: the operator may want to move two things to reach a tuned
loop). If that makes a result hard to judge, it is Retro B that says so and proposes splitting the variant (§6).

A **harness bundle** is the harness, the prompts and the skills of the roles taken together. The question "which
harness suits this model" is asked of bundles, not of single files, so a variant may swap a whole bundle.

**The lab library** (**Decided**: a local copy; the existing graph and the shared libraries are not changed). A
local, gitignored library holds a copy of the `software` graph, with the loop's `attempts` and `reviewers` exposed
as parameters, and the step copies that variants need. Odin already records a run of a local process as local
(`Process.Local`), so such runs are marked in the record. Gungnir's schema lets a graph parameter of kind `step`, `loop`
or `graph` set the reference of a use, and of kind `role` set the role of a node, and `attempts` is a count a graph
parameter may set. So the lab graph can offer a parameter that picks `lab/implement-terse` instead of
`jormungandr/implement`, or a different reviewer step, with no generated graph copies. The factory.yaml names
libraries by folder (`libraries: lab: { dir: ... }`), and Odin marks a run that read a library from its folder as
it is (`Process.Local`) in the record. The resolver is read to say so but **not yet run on such a graph**: the first
task of the plan is a resolve test of the lab graph (§7). Nothing else about a variant may differ from the baseline.
`ygg metrics --compare` lists what differed and refuses a pair it calls not comparable. It reads one project folder
(`--project`), so **all cells of an experiment are runs in one project folder** (**Proposed**), each with its own
leaf checkout.

### 5.2 Two tiers

| | Tier 1: loop cell | Tier 2: confirmation |
| --- | --- | --- |
| **Input** | a frozen state before the tasks node; one task or a few | a handful of tasks of a Mimir brief, through `bench/harbor` |
| **Time** | 5 to 10 minutes a cell; 30 at most for the baseline | what the brief takes |
| **Quality signal** | the gate below | the hidden suite's reward, read only by the grader |
| **Use** | search: many variants, many repeats | confirm: the few winners |

### 5.3 The gate and the pass rate

A cell **passes** when its task landed and the realm's checks and the acceptance check passed, as the record and the
ledger say. **Escaped defects are not read in tier 1**: with no hidden suite, the loop's own checks are all we have,
and a gate that passes everything is a known limit. Tier 2's hidden reward is the real quality signal, and the two
best arms of a tier 1 experiment go to it. Findings left open at landing are shown in the table and not scored
(**Decided**).

The **pass rate** of an arm is the first row of the table and is scored (**Decided**: a weaker model that is faster but
sometimes fails must be ranked, not thrown out). An arm that passes fewer cells than the baseline is marked
**unreliable**. The baseline is refused when it passes fewer than 2 of 3 cells, since then there is nothing to
compare with.

**Failed and invalid cells** (**Decided**). A cell is **invalid** when infrastructure broke it: the model server ran
out of memory or died, or Odin stopped at `check-unavailable`. It is rerun once, and both are reported. A cell
**fails the gate** when the model did not land the task or ran to the cell's time cap (30 minutes): that counts
against its arm, with its reason. An arm whose candidate cannot load at all is reported as **does not fit** and is
not scored.

### 5.4 The KPIs

All come from the record `ygg metrics --json` writes. The direction is the one `internal/metrics/compare.go`
already gives each row.

| KPI | Better | Notes |
| --- | --- | --- |
| active time | lower | the clock without approval waits and stops; also the wall time |
| cost at API prices | lower | local sessions count as zero; subscription sessions are estimated |
| turns | lower | |
| tokens in, tokens out | lower | |
| attempts per loop | lower | |
| first pass | higher | |
| reviewer veto | neutral | shown, never scored: a veto is a reviewer working |
| findings per attempt | lower | from the record's findings |
| harness repairs, blocked answers | lower | from the record's harness section; it matters most for local models |
| compactions | lower | the context compactions of the cell. In the prototype, counted from the transcripts if opencode marks a compaction reliably, and the row is dropped, and said so, if not. Odin counts it natively later (§8) |
| pass rate | higher | the first row of the table (§5.3) |
| findings open at landing | neutral | shown, not scored |

### 5.5 The score

The scored KPIs are the **active time** (the wall time is printed, not scored) and the other rows of the table above,
read from the tasks node only, so the replayed upstream nodes do not count (§7, step 1). The pass rate (§5.3) is
a row of its own. For each other KPI i, over the cells of an arm that passed (an arm that does not fit has none):

```text
d_i = ln( median_variant_i / median_baseline_i )     (a KPI of zero in the baseline is left out, and said so)
score = - sum_i  w_i * s_i * d_i                      s_i = +1 if lower is better, -1 if higher
```

A positive score means better than the baseline. The weights `w_i` are the operator's, in a file that is not
committed; the repo holds a generic example. (**Proposed**: a log-ratio, because the KPIs have different units and
a halving and a doubling should weigh the same.) A KPI is called **clear** only when every cell of the variant is
better than every cell of the baseline, or every one is worse; otherwise it is **inconclusive**. Both are in the
report, and the score counts inconclusive KPIs at zero and says how many it did. With N=3 this is strict: a small
effect will be inconclusive, and the report says to add repeats (up to 5) before it trusts or drops the variant.
Beside the score the report prints the table of KPIs with every cell's value, so a tradeoff is visible without
trusting the one number. A KPI of zero in the baseline (cost with a local model) is left out and named.

**Close enough** (**Decided**) is a rule written into `experiment.yaml` before any cell runs, not a threshold on a
number that N=3 could not measure. A variant is **close enough** to the baseline when no quality KPI (pass rate,
attempts per loop, harness repairs and blocked answers) is **clear-worse**. A variant **wins** on the speed or context
KPIs (active time, turns, compactions) only where they are clear-better as well. The report may say "inconclusive,
add repeats". It never says "close enough" from noise: a KPI that is inconclusive is not evidence of equality.

### 5.6 Records, and how they stay consistent

**Decided:** tier 1 tasks and results live in Mimir with the benchmarks, in one place, and Mimir is public, so they
are public too. Mimir's own rules hold: the factory never changes the benchmark it is measured by, so a cell never
writes there, and the tool writes after the cells finish, through a pull request a human merges. Mimir's rule that a
task is never changed in place holds for loop tasks: a change is a new version.

```text
mimir/
  loop-tasks/<id>/<version>/   manifest.yaml: the source run, the Ygg build, the node, the leaf commit, hashes
                               state/ (the accepted upstream outputs)    leaf.bundle
  results/
    METHOD.md                  the method versions, each with its reason
    <experiment-id>/
      experiment.yaml          the spec, written before any cell runs: baseline, variants, N, tasks,
                               method_version, hash of the weights file
      cells/<cell>.json        one immutable record per cell (ygg.experiment-cell/v1)
      diagnostics.json         the diagnostics of §6, computed
      report.md                derived, never written by hand
      retros/                  the cell retros, Retro A and Retro B
```

A **cell record** holds the run ID, the Ygg build, the config hash, the variant, the loop task and its version, the
record's metrics, the gate result and the last hash of the run's ledger, so anyone with the raw run can verify it.
**Raw cells stay local**: transcripts can hold operator paths (invariant 9). The operator's weights file is not
committed; the experiment names its hash and the repo holds a generic example.

How the records stay consistent (**Proposed**):

1. **One writer.** `scripts/experiment-record.py` is the only thing that writes `results/`. It reads
   `.factory/runs/` and `ygg metrics --json`, never rewrites a record, refuses a cell that is not in
   `experiment.yaml`, and refuses content that names the operator.
2. **A check.** `--check` writes nothing and prints one line per fault: `MISSING`, `BAD CONTEXT`, `NOT COMPARABLE`
   (different frozen task, build or method version), `STALE REPORT` (the report differs from what the cells and the
   weights regenerate) and `STALE INDEX`. It runs in Mimir's CI.
3. **The score is code**, with golden fixtures in its test, so the same cells and weights give the same report.
   Scoring the same cells under another weights file is a command, not a rerun.
4. **The spec comes first**, so variants cannot be picked after the numbers are known.

**Skills** hold the judgement and call the scripts; they never reimplement them (**Proposed**):

- An operator skill, `/experiment`: it interviews the operator into an `experiment.yaml`, runs the cells, calls the
  record script, and shows the report.
- Two Havamal skills, one for each retro (`experiment-retro-factory`, `experiment-retro-method`), loaded into their
  steps as the `retro` skill is.

A follow-up in the ouroboric umbrella, not part of the prototype: a section in `standards/urd/` that says where these
records live and when two are comparable, as the Impeccable one does.

### 5.7 Searching for a model and a harness

Models times bundles is a grid, and every cell takes minutes, so the search runs in two stages (**Proposed**):

1. **Models and quants**, with the baseline bundle: each candidate on the same frozen task. The first experiment
   (§7a) is of this kind.
2. **Bundles**, for the best two models of stage 1: each candidate bundle (prompt and skills sets) on that model.
   A bundle that wins on one model is not assumed to win on another; the report says for which model it won.

Local models set limits on the harness dimension: only the `opencode` adapter runs a local model, and a local
role takes its reasoning effort from the model list, not from factory.yaml. So for local models the harness
dimension is mostly the prompts, the skills, the tools and the loop shape, not the adapter. The adapter matters
when a variant compares a local model on `opencode` with a hosted one on `claudecode`.

Two things about local models change the arithmetic:

- The local model server holds one model at a time (`scripts/ygg-models.sh load NAME`), so cells are grouped by
  model and run in a row, and the time to load a model is kept out of every cell's active time and reported
  once.
- Cost is zero for local sessions, so the cost KPI drops out and says so. The signals that matter are time, turns,
  tokens and **harness health**: the repairs, `blocked` answers and notes the record's harness section counts. A
  model that is fast and keeps breaking the contract is not fast. Harness health is a scored KPI (lower is better).

The operator may keep more than one weights file, for example one for speed and one for reliability, and score the
same cells under each, since the cells do not change. For the first experiment the author drafts a starting profile
for the operator to edit (**Decided**): active time 3, harness health 3, attempts per loop 2, compactions 2, first
pass 2, turns 1, tokens 1, findings per attempt 1. It lives in the operator's local weights file, and its hash is
written into `experiment.yaml`.

### 5.8 Modes, reuse and the order of cells

**Fast mode** (**Decided**). A mode of `experiment.yaml` for screening, when speed matters more than precision:

- Tier 1 runs **N=1** per arm and no calibration. Tier 2 runs fewer tasks.
- The noise floor reads "unknown" unless an earlier calibration is reusable (below).
- "Clear" and "close enough" cannot be said with one cell per arm. The verdicts are **screening: promising, worse or
  unclear**.
- Retro A runs, as it is cheap and gives ideas for the next experiment. Retro B is skipped, and the diagnostics
  compute what they can.
- A fast experiment may be **extended** to a full one by adding repeats to the same experiment, and its cells count.
  A fast result is otherwise not comparable with a full one (`method_version` and the mode differ).

**Reusing baseline cells** (**Decided**). Before it runs, the tool looks in Mimir's `results/` for baseline cells with
the same **comparability key** and **asks the operator** whether to reuse them; it never skips them silently.
Reused cells are marked with their experiment of origin, and so is the noise floor they bring. The key is: the loop
task and its version, the hash of each candidate layer, the llama.cpp image digest, the Ygg build, the lab graph and
the prompts' hashes, the reference reviewer, and the `method_version`. If any part differs, the cells cannot be
reused and the tool names the part.

**The order of cells** (**Decided**): a seeded block randomization. Each repeat is a block with every arm in a random
order, so that drift (the GPU's temperature, other load) does not fall on one arm. The seed is written into
`experiment.yaml` before the first cell. The model server reloads at each switch of arm, and the reload time is kept
out of the active time and reported once. In fast mode there is one block.

## 6. The retrospectives

Three sessions, each with one question and its own typed output. All use the operator's `retrospective` role from
factory.yaml, so the judge stays the same across compared experiments (**Proposed**), and none changes anything:
a person approves every proposal.

1. **Per cell** (optional). The existing `jormungandr/retro` step reads one record and the ledger and transcripts of
   that run and says what to change in the factory, not in the model. By default it runs on the first cell of the
   baseline and of each variant, as a separate step on the finished cell, so it adds nothing to the cell's metrics.
2. **Retro A, the factory.** *What do the runs say about the harness, loop, graph, prompts and parameters?* It reads
   the report, the cell retros and the cells' records, and answers with proposals, each with a target (`harness`,
   `loop`, `graph`, `prompt` or `params`), a reason that points at a KPI or a cell, and, where a parameter can
   express it, **the variant that would test it**. The next experiment starts from these.
3. **Retro B, the experiment.** *Could this experiment be trusted, and how does the next one become fairer and
   better?* It reads `experiment.yaml`, the weights, the diagnostics below and the tool's own log, and answers with
   proposals on the method. Its contract is new, `ygg.experiment-retro/v1`, with the categories `noise`, `power`,
   `gate`, `confounds`, `task-coverage`, `weights`, `judge-bias` and `tooling`. Every proposal cites a diagnostic.

**The diagnostics** are computed by the script, not by the model (§7), so that Retro B interprets numbers and does not
invent them:

| Diagnostic | What it says |
| --- | --- |
| noise floor | the spread of an **A/A calibration**: the baseline run against itself, N cells. A difference below it is noise |
| power | whether N repeats could tell apart the smallest difference the operator cares about |
| gate saturation | the gate passed in every cell or in none: it told us nothing |
| clear and inconclusive share | how many KPIs of how many variants were clear |
| order and load effects | whether a cell's result follows its position or the time since a model was loaded |
| weight dominance | whether one KPI decided the score; the ranking under each weights file |
| judge overlap | whether the retro's model is a candidate in the experiment |
| confounding | the layers (§5.1) in which an arm differs from the baseline: an arm that differs in more than one is flagged, with the proposal to split it |
| tooling health | refused cells, invalid cells and reruns, tool errors |

**Guardrails for Retro B** (**Proposed**):

- **Blind labels.** It sees the variants as `A`, `B`, `C`, with the mapping kept from it, so it cannot favour a model.
- **No post-hoc rescoring.** A proposal applies to the next experiment. A finished experiment's score is not changed,
  and `experiment.yaml` is written before any cell runs (§5.6).
- **A method version.** `experiment.yaml` names a `method_version` (the scoring rules, the gate, the diagnostics, N).
  Two experiments are comparable only when theirs match; a change of method is a new version, with the reason, kept
  in `results/METHOD.md` in Mimir.

In fast mode Retro B does not run (§5.8). Neither retro sees the hidden suite's tests, as today: the grade is totals
only.

## 7. The prototype (approach 1)

A script in the ouroboric umbrella's `scripts/`, with a test in `scripts/tests/`, and a line in the table of
`AGENTS.md`. Its steps:

0. **candidate smoke and resolve spike**. The resolve spike: write the lab graph and make Gungnir resolve it with a
   `step` parameter, a `loop` parameter, `attempts` and `reviewers`, in a test, before any run (§10). The candidate
   smoke: each candidate loads through `ygg-models.sh` and answers one request, at its own context, before any cell
   runs; one that cannot is **does not fit** (§5.3).
1. **freeze**: from a finished run and the tasks node, make the frozen state (the replay of
   [B-260](../../2-engineering/backlog.md): the earlier run's accepted outputs up to that node, then the real roles).
   The prototype builds this from `scripted` replays, as the 2026-12-08 replay did by hand. **This is the first
   spike of the plan**: until a recipe is shown to work, the cell time and the KPIs below are untested. The
   scripted upstream sessions bill nothing, so the scored KPIs are read from the tasks node only.
2. **run**: the cells in the seeded block order (§5.8), after asking about reusable baseline cells. All cells are
   runs in one project folder, each with its own leaf checkout at the same commit, so a cell cannot see another. On
   one GPU the cells run in a row.
3. **collect**: `ygg metrics --json` and `ygg record` for each cell.
4. **score**: the gate, the medians, the spread, the score and the table.
5. **diagnostics**: the noise floor from the A/A calibration, and the other diagnostics of §6.
6. **retro**: the cell retros, Retro A and Retro B (§6).
7. **record**: `experiment-record.py` writes `results/` in a Mimir checkout, and `report.md` with the setup (Ygg
   build, library pins, frozen state, variants), the table, the score, the retros and the proposals.

Only `scripts/`, the skills, docs, new folders in Mimir and the local, uncommitted lab library change in the prototype.
Anything that needs a change in Odin is a backlog entry.

**Build order** (**Decided**), in vertical slices, so that the flow runs end to end early:

1. The candidate smoke, the resolve spike and the freeze.
2. Run, collect, score and a local report, with no writes to Mimir and no retros. After this slice a real comparison
   of the candidates can run.
3. The Mimir records, the record script and its `--check`.
4. Retro A, Retro B and the diagnostics.
5. The skills.
6. The Odin change for compactions (§8), separate and later; the prototype does not wait for it.

## 7a. The first experiments

**Decided**, in this order.

**Experiment 1: how far can the quant go?** The goal is to find out whether the ISTA `IQ3_XXS` quant of Qwen4-35B-A3B
stays close enough to the operator's current Unsloth `UD-IQ4_XS` while allowing a much larger context.

| Arm | Weights | Context | Everything else |
| --- | --- | --- | --- |
| **baseline** | the current `qwen4-35b-a3b` entry: Unsloth `UD-IQ4_XS` | 102400 | |
| `iq3-100k` | ISTA `IQ3_XXS` | 102400 | |
| `iq3-256k` | ISTA `IQ3_XXS` | 262144 | |
| `iq3-512k` | ISTA `IQ3_XXS` | 524288 | |

- **Held fixed in all arms:** reasoning `low`, KV cache `q8_0` for keys and values, the sampling, the 20% compaction
  buffer in opencode's own config, speculative decoding on (`draft-mtp`), and one n-gram table (its hash is in the
  `weights` layer; whether it is the right table is not tested here).
- **Amended 2026-12-17 (**Decided**), before any cell ran.** Three things the first text got wrong or left open:
  speculative decoding stays **on** in every arm, since it is how the operator runs the model; the n-gram table is
  **one shared `Q8_0` table**, the same file (same sha256) in all four arms, since both vendors say tables swap
  freely between quants, so the table is not a layer in which the arms differ; and the baseline's context is
  **102400** (about 100k), as the table says, not 252k. The baseline entry in the operator's list
  is the Unsloth `UD-IQ4_XS` weights plus that shared table; the old entry with its own table is not an arm.
- **Why four arms:** `iq3-100k` separates the effect of the quant from the effect of the context. Run in fast mode
  first (4 cells), then the survivors get repeats.
- **The decision rule** is the non-inferiority rule of §5.5, written before any cell runs. The context arms also have
  to win on active time, turns or compactions.
- **The frozen task** is a Go leaf with no UI, with at least 2 attempts and a compaction, or more than 70% of the
  window used, in a past run. If the baseline never fills its window, larger windows cannot help and the result would
  read as "no difference" for the wrong reason. The author brings two or three candidates from the finished runs.
- **Feasibility, to be proved by the smoke** (from the GGUF header, not measured): the model's native context is
  1,048,576 tokens, so no rope scaling is needed; only every 4th layer uses full attention (10 of 41, with 2 KV heads
  of 256 dimensions), about 11 KB of KV cache per token at `q8_0`, so about 1.1, 2.7 and 5.7 GB at 102K, 256K and 512K.
  The ISTA file is 15.5 GB against 20.5 GB of the current one, so 512K may just fit in 24 GB. The ISTA page's own
  quality numbers compare only with its BF16 base, not with Unsloth, and were measured at `xhigh` effort. This
  experiment compares them at the operator's `low`.
- **Needs from the engine:** a llama.cpp with Qwen4 support that knows the `--ple` flag. Not verified for the model
  image; the smoke finds out.

**Experiment 2: the loop shape.** On the best arm of experiment 1: `attempts` (1, 2, 3) and the reviewer set (all
three, any two, one), through the lab graph's parameters.

**Deferred:** a hosted-model reference (for a ceiling on the scale), the compaction buffer and the n-gram table as
dimensions (the buffer needs opencode's config exposed through Gleipnir), bundles of prompts and skills (stage 2 of
§5.7), the implementer's prompt (a realm copy), and the tier 2 runs on Mimir tasks. Each needs the first experiments
to have shown the flow works.

## 8. Odin changes and the end state (approach 2)

**Compactions in Odin** (**Decided**: a separate change, with its own proposal, that the prototype does not wait for).
Gleipnir does not detect a compaction today: in opencode's stream it is a text step with no tool call, which a closing
answer is too, and it only counts as a turn. The change starts with a spike on real opencode output to find a
reliable marker, and then adds a `compactions` count to the usage of the ledger's events (Gungnir), to `ygg metrics`
and to the compare rows and the record (Odin). The prototype counts from the transcripts if the marker is there, and
reads the record's field when Odin has it.

**The native command.**

`ygg experiment` in Odin, with the freeze as `ygg replay` (B-260's command), the weights as a project file, the
report as a run-record kind, and `--compare` growing the repeats and the score. It gets its own spec after the
prototype has run at least three real experiments. Until then this section only names what the prototype should
leave easy to move.

## 9. Constraints

- Invariant 1: a proposal is a proposal. The flow stops at the report.
- Invariant 4: no secret is read, printed or stored by the script or the report.
- Invariant 9: weights, folders and accounts of the operator live in a gitignored folder
  (`scripts/orgs/local/` style); only generic examples are committed.
- Use the umbrella's scripts for the engine (`ygg-engine.sh`, `ygg-build.sh`); the smoke scripts already refuse a
  `ygg` that does not match odin's HEAD, and so does this flow.
- Tier 1 never reads a hidden suite. Tier 2 goes through the grader only.
- A cell never writes to Mimir and never reads `results/`. The tool writes after the cells, through a pull request that
  a human merges.
- Mimir is public: a frozen state, a cell record and a report name no operator, path, account or secret.

## 10. Left to the builder

- How the frozen state is stored (a run folder reference, or a copy), and how a cell gets its own leaf checkout.
- The exact contracts of Retro A and Retro B. The first try may reuse `ygg.retro/v1`, with `block` as the target for
  Retro A; check that at the plan.
- Whether the resolver takes a local library next to the pinned ones, and whether a `step` or `loop` parameter
  reaches a node inside the `tasks` foreach (the existing graph reaches turns that way, as `tasks.implement.turns`).
  Read, not run: the plan's first task proves it.
- Whether opencode marks a compaction in its event stream, and how (the Odin change's spike, §8).
- Whether the model image's llama.cpp supports the ISTA build and `--ple`; how the n-gram table is mounted for both
  quants; and how the model list gets the new entries and context values without committing the operator's list.
- The statistics of the report: the exact definitions of the spread, the power diagnostic and the order and load
  effects, which the diagnostics' tests fix with golden fixtures.
- Where to reuse the local-Qwen work: `scripts/qwen-loop-drive.sh`, the frozen B-463 baselines and the reviewer bench
  already replay frozen inputs through local models.

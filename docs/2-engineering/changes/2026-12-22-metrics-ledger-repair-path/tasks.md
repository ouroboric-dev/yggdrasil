---
title: "ygg view metrics reads a ledger file and gives the repair path verdict tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## metrics-ledger-repair-path-T001: `ygg view metrics --ledger FILE` prints the ygg-cost lines of a ledger file outside any project

- **Acceptance criteria:**
  - [ ] A ledger file in a temp folder, with two session lines (100 and 50 in, 10 and 5 out, 0 and 20 cache read, 1 and 2 turns, cost 0.01 and 0.02, the second with `ygg.usage.cost_estimated` true) and a `run_finished` line with 150 input tokens, prints `ygg-cost: 2 session line(s): 150 tokens in, 15 out, 20 cache read, 3 turns` and `ygg-cost: cost $0.0300 (at least one session's cost is an estimate)` as its first two lines, and exits 0.
  - [ ] With no estimated cost, the second line is `ygg-cost: cost $0.0300` with no suffix. With no cost at all, it is `ygg-cost: cost $0.0000`.
  - [ ] A line that is not a JSON object (for example `not json`, `[1]` or `null`) is skipped with no error.
  - [ ] A missing file, `--ledger` with no value, `--ledger` with a run id or a range, and `--ledger` with `--compare`, `--json`, `--repair-path` or `--project` each exit 2, print a message on standard error (for a missing file, it names the path) and print nothing on standard output.
  - [ ] The command writes nothing in the ledger's folder, and the existing tests in internal/cli/metrics_test.go and internal/metrics pass unchanged.
- **Named test:** internal/cli/metrics_ledger_test.go: TestYggMetricsLedgerPrintsTheCostLinesOfAFileOutsideAnyProject
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Add `--ledger FILE` to `ygg view metrics` (and to its alias `ygg metrics`). `--ledger` reads the ledger file at any path in place of a run. It needs no project, no `.factory/runs/<id>` folder and no `run.json`. It does not check the hash chain and needs no anchor. It writes nothing anywhere.

New file `internal/metrics/ledgerfile.go`:

- `ReadLedgerFile(path string) ([]LedgerLine, error)` opens the file and reads it line by line, with a `bufio.Scanner` sized like `readEvents` in collect.go (`maxLine`). Decode each line into `map[string]json.RawMessage`. Skip the line, with no error, when that fails or the map is nil (a line that is not a JSON object, including `null`). Then decode the same bytes into `gungnir.Event`, and skip the line when that fails too (for example a number given as a string; B-088 stays open). `LedgerLine` holds the `gungnir.Event` and the set of top-level keys the object carries. Return an error only when the file cannot be opened or read.
- `WriteCost(w io.Writer, lines []LedgerLine)` writes the two `ygg-cost:` lines. A session line is a line that carries at least one of the keys `gen_ai.usage.input_tokens`, `gen_ai.usage.output_tokens`, `ygg.usage.turns` or `ygg.usage.cost_usd`, and whose `event` is not `run_finished`, `run_paused` or `run_failed`. These lines repeat the sessions as the run's own totals, so they are left out. Do not reuse `sessionUsage`: it also counts lines that carry only compactions. Over the session lines, X sums `InputTokens`, Y sums `OutputTokens`, Z sums `CacheReadTokens`, T sums `Turns` and C sums `CostUSD`. Print exactly:
  `ygg-cost: N session line(s): X tokens in, Y out, Z cache read, T turns`
  `ygg-cost: cost $C`, with C as `%.4f`. Add `(at least one session's cost is an estimate)` on the same line when any session line has `CostEstimated` true.

In `internal/cli/metrics.go`, function `metrics`:

- Before the `--compare` branch, look for `--ledger` (as `--ledger`, `-ledger`, `--ledger=…` or `-ledger=…`) in args. When it is there together with `--compare`, refuse with exit 2 (`c.refuse`).
- Add a string flag `ledger` in the `parse` define function, kept in a new field `ledger` of `flags` in cli.go. Call `parse` with `want` -1 and check the count yourself. With `--ledger`, there must be no positional argument. Without it, there must be exactly one, with the same message and exit 2 as today (`ygg metrics: want 1 argument(s), got N` and the usage).
- With `--ledger`, refuse with exit 2 and a message on standard error, writing nothing to standard output, when: the value is empty (`--ledger` with no value is already a flag error, exit 2); a run id or a range is given; `f.set` holds `json` or `project`; or the args hold `--repair-path` (also check the raw args here, because that flag comes in T003). If `ReadLedgerFile` fails, refuse with a message that names the path, for example `ygg: cannot read the ledger /x/ledger.jsonl: …`.
- Otherwise call `metrics.WriteCost(c.out, lines)` and return `ExitDone`.
- Without `--ledger`, everything runs as today.

Tests come first, in the new file `internal/cli/metrics_ledger_test.go`. Use the `ygg(t, args...)` helper of the package. Make the ledger files under `t.TempDir()`, outside any project, by hand as JSON lines (`{"event":"node_finished","ygg.node.id":"implement","gen_ai.usage.input_tokens":100,...}`). Cover the example of the criteria, the line with no estimate, a file with no cost, a non-JSON line, a missing file and each refusal. Check that the temp folder holds the same files after the call.

## metrics-ledger-repair-path-T002: `--ledger` prints the repair path verdict and exits 0 or 1

- **Acceptance criteria:**
  - [ ] A ledger with `finding_raised` F1 on `implement`, then `node_finished` on `implement-security`, then `node_finished` on `implement`, then `finding_closed` F1 prints, after the cost lines, `repair path: finding raised, fixed, closed (finding F1 on node implement)` and `repair path: 1 finding(s) raised, 1 fixed, 1 closed`, and exits 0.
  - [ ] A ledger with no `finding_raised` line prints `repair path: missing step raised: no finding_raised line` and `repair path: 0 finding(s) raised, 0 fixed, 0 closed`, and exits 1.
  - [ ] A ledger whose only `node_finished` after the finding is a reviewer's (`implement-security`) prints `repair path: missing step fixed: no node_finished on node implement after finding F1 was raised` and exits 1.
  - [ ] A ledger with no `finding_closed`, and one whose finding got `finding_overruled` instead of `finding_closed`, each print `repair path: missing step closed: no finding_closed for finding F1 after node implement finished` and exit 1.
- **Named test:** internal/cli/metrics_ledger_test.go: TestYggMetricsLedgerRepairPathVerdictAndExitCode
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** metrics-ledger-repair-path-T001

### What the plan says

New file `internal/metrics/repairpath.go`. This is the repair path of B-109. It is read from ledger lines alone. It is not the harness's `repaired` count in harness.go, which counts outputs a repair mended: do not touch harness.go or its line.

`RepairPath(events []gungnir.Event) RepairVerdict` walks the events in ledger order. A finding F has three steps:

1. raised: a `finding_raised` line (`gungnir.EventFindingRaised`) with `FindingID` F, on node N = its `Node` (`ygg.node.id`).
2. fixed: a `node_finished` line whose `Node` is exactly N, after that raised line. A reviewer logs on `N-<reviewer id>`, and that line does not count.
3. closed: a `finding_closed` line with `FindingID` F, after that `node_finished` line.

`finding_overruled` does not close F. Key findings by `FindingID` alone. The first `finding_raised` of an id sets its node and its place. A later `finding_raised` or `finding_reopened` of the same id is ignored. Do not key by node, follow reopens or prefer the reviewer's finding (B-132 is not part of this change).

`RepairVerdict` holds R (the findings raised), X (those that reached step 2) and C (those that reached step 3), and the finding the first line names, with its id, its node and the step it reached. When at least one finding reached step 3, the verdict names the first such finding raised. Otherwise it names the finding that came furthest (the latest step reached; on a tie, the first raised). `Complete()` is true when one finding reached step 3.

`WriteRepairPath(w io.Writer, v RepairVerdict)` prints two lines. The first is exactly one of:

- `repair path: finding raised, fixed, closed (finding F on node N)`
- `repair path: missing step raised: no finding_raised line` (no `finding_raised` line at all)
- `repair path: missing step fixed: no node_finished on node N after finding F was raised`
- `repair path: missing step closed: no finding_closed for finding F after node N finished`
The second is `repair path: R finding(s) raised, X fixed, C closed`.

In `internal/cli/metrics.go`, in the `--ledger` branch of `metrics` from T001, after `metrics.WriteCost`: take the `Event` of each `LedgerLine`, call `metrics.RepairPath` and `metrics.WriteRepairPath`, and return `ExitDone` (0) when `Complete()`, else `ExitFailed` (1). Skipped non-JSON lines play no part.

Tests come first: add `TestYggMetricsLedgerRepairPathVerdictAndExitCode` to `internal/cli/metrics_ledger_test.go`, with one temp ledger file for each case of the criteria. Check the exact lines and the exit code. Also add `internal/metrics/repairpath_test.go`: `TestRepairPathNamesTheFindingThatCameFurthest`, with two findings where the second goes further, and two that tie.

## metrics-ledger-repair-path-T003: `ygg view metrics <run-id> --repair-path` prints the verdict for a verified run

- **Acceptance criteria:**
  - [ ] `ygg view metrics <run-id> --repair-path` on a run with no finding prints the whole text output as today, then `repair path: missing step raised: no finding_raised line` and `repair path: 0 finding(s) raised, 0 fixed, 0 closed`, and exits 1.
  - [ ] `ygg view metrics <run-id>` without `--repair-path` on the same run prints no `repair path:` line and exits 0.
  - [ ] `--repair-path` with a range (`first..last`), with `--compare` or with `--json` exits 2, writes a message on standard error and prints nothing on standard output.
  - [ ] A run whose ledger was changed, given with `--repair-path`, still exits 2 with `can't be trusted` and prints no numbers.
  - [ ] `ygg view metrics <run-id> --json` prints the same record as before, with no repair path field.
- **Named test:** internal/cli/metrics_ledger_test.go: TestYggMetricsRepairPathOfARunIDOnlyWhenNamed
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** metrics-ledger-repair-path-T002

### What the plan says

Add the bool flag `--repair-path` to `ygg view metrics`, in the `parse` define function of `metrics` in `internal/cli/metrics.go`, kept in a new field `repairPath` of `flags` in cli.go.

In `internal/metrics/collect.go`, function `Collect`: after the events are cut to the verified `head.Seq`, set a new field of `Run` (types.go), `RepairPath RepairVerdict` with the tag `json:"-"`, to `RepairPath(events)`. Do this for an empty ledger too. The experiment record (`Encode`) must not change.

In `metrics`:

- If the raw args hold `--repair-path` together with `--compare`, refuse with exit 2 before the `--compare` branch.
- With `--repair-path`, refuse with exit 2 when the argument holds `..` (a range) or `--json` is set.
- For a single run id with `--repair-path`, write the text output as today, then `metrics.WriteRepairPath(c.out, runs[0].RepairPath)`, and return 0 when the verdict is complete and `ExitFailed` (1) when not.
- Without `--repair-path`, the exit code and the output stay as today.
- The hash chain check in `Collect` still runs first, so a changed ledger is refused (exit 2, no numbers) with `--repair-path` too.
- Remove the raw-args `--repair-path` check of the `--ledger` branch from T001 in favour of `f.set["repair-path"]`. `--ledger` with `--repair-path` stays refused.

Tests come first: `TestYggMetricsRepairPathOfARunIDOnlyWhenNamed` in `internal/cli/metrics_ledger_test.go`. Use the package's `project` and `walk` helpers, as `TestYggMetricsPrintsTheFiguresOfARealRunAsTextAndAsJSON` does, to make a real run with no finding. Check exit 1 with the two `repair path:` lines after the `cost:` line, exit 0 without the flag, the three refusals, and the refusal of a changed ledger (edit the ledger as `TestYggMetricsRefusesWhatItCannotTrustOrReadAndWritesNothing` does).

## metrics-ledger-repair-path-T004: `--config <factory.yaml>` prints the per_run dollar cap beside the spend

- **Acceptance criteria:**
  - [ ] With `--ledger` and a config that sets `budget.per_run.usd: 5`, the third line is `ygg-cost: per_run cap $5.00`, right after the `ygg-cost: cost` line and before the `repair path:` lines.
  - [ ] With a config that sets no `budget.per_run.usd`, the line is `ygg-cost: per_run cap unknown`.
  - [ ] With a run id and `--config`, a line labelled `cap:` reading `per_run $5.00` (or `per_run unknown`) comes right after the `cost:` line. A range or `--compare` prints no cap line.
  - [ ] A config file that does not exist, or is not YAML, exits 2 with a message on standard error that names the file, and prints nothing on standard output.
  - [ ] Without `--config`, no cap line is printed, and the existing render tests pass unchanged.
- **Named test:** internal/cli/metrics_ledger_test.go: TestYggMetricsConfigPrintsThePerRunCap
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** metrics-ledger-repair-path-T003

### What the plan says

Add the string flag `--config` to `ygg view metrics`, in the `parse` define function of `metrics` in `internal/cli/metrics.go`. It reuses the existing field `config` of `flags`, with no default (empty means not given). Only the dollar cap is shown. The caps, and how a run spends against them, do not change.

New in `internal/metrics/ledgerfile.go` (or a new file `internal/metrics/cap.go`):

- `type PerRunCap struct { USD float64; Known bool }`.
- `ReadPerRunCap(path string) (PerRunCap, error)` reads the file and decodes it with `go.yaml.in/yaml/v3` into a struct that holds only `budget.per_run.usd` as `*float64`. A file that cannot be read, or that is not YAML, is an error that names the path. A missing `usd` gives `Known` false. Do not use `loadFactory`: it validates the whole config.
- `WriteCapLine(w io.Writer, c PerRunCap)` prints `ygg-cost: per_run cap $U` with U as `%.2f`, or `ygg-cost: per_run cap unknown`.
- In `internal/metrics/render.go`, add `func (r *Run) WriteTextWithCap(w io.Writer, c PerRunCap)`. It prints the same lines as `WriteText`, plus `line(w, "cap:", "per_run $%.2f", …)` (or `per_run unknown`) right after the `cost:` line. Move the body of `WriteText` into a private function that takes `*PerRunCap`, so `WriteText` keeps its output byte for byte.

In `metrics`:

- When `--config` is given, read the cap first, before any output. On an error, `c.refuse` (exit 2).
- With `--ledger`, write the cap line between `WriteCost` and `WriteRepairPath`.
- With a single run id and no `--json`, use `WriteTextWithCap`. The `repair path:` lines of `--repair-path` still come after the whole text.
- With a range or `--json`, print no cap.
- `--compare` keeps its own flag parsing in metrics_compare.go and is not changed.

Tests come first: `TestYggMetricsConfigPrintsThePerRunCap` in `internal/cli/metrics_ledger_test.go`. Write the config files under `t.TempDir()`: `budget:\n  per_run: { usd: 5 }\n`, `budget:\n  per_run: { tokens: 1 }\n`, a missing path and the text `: : [` (not YAML). Check the line order with `--ledger`, the `cap:` line after `cost:` for a run made with the `project` and `walk` helpers, and the refusals.

## metrics-ledger-repair-path-T005: Usage text, README and architecture page show --ledger, --config and --repair-path

- **Acceptance criteria:**
  - [ ] The usage text in internal/cli/cli.go and the README usage block both hold the two lines `ygg view       metrics <run-id|first..last> [--json] [--repair-path] [--config <factory.yaml>] [--project <dir>]` and `ygg view       metrics --ledger <file> [--config <factory.yaml>]`, word for word. The `--compare` line is unchanged.
  - [ ] The README paragraph on `ygg view metrics` holds the sentence "`--ledger` does not verify the ledger: it reads the file's lines as they are, with no hash-chain check." It states exit 0 when a finding took the repair path, 1 when none did ("no finding took the repair path", not "a node failed") and 2 for a refusal. It also says that a plain run id exits 0.
  - [ ] docs/architecture.md §Metrics says that `--ledger` reads a ledger file with no chain check, as the scripts did, that a run id is still verified against `run.json`, and that the repair path is not the harness's `repaired` count.
  - [ ] The existing docs tests in internal/cli/docs_test.go pass.
- **Named test:** internal/cli/docs_test.go: TestReadmeShowsTheLedgerAndRepairPathOfMetrics
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** metrics-ledger-repair-path-T004

### What the plan says

Change the usage text, the constant `usage` in `internal/cli/cli.go` (line 59 today). Replace the line `ygg view       metrics <run-id|first..last> [--json] [--project <dir>]` with the two lines
`ygg view       metrics <run-id|first..last> [--json] [--repair-path] [--config <factory.yaml>] [--project <dir>]`
`ygg view       metrics --ledger <file> [--config <factory.yaml>]`
Keep the `--compare` line as it is. If `subHelp` in `internal/cli/groups.go` has an entry for metrics, add the new options there in the same words.

In `README.md` §Usage, make the same change to the usage block (line 40 today, without the two leading spaces). Extend the paragraph that starts "`ygg view metrics` reads a run's ledger":

- `--ledger FILE` reads a ledger file at any path in place of a run, with no project. It prints the two `ygg-cost:` lines, the cap line with `--config` and the repair path lines. Quote this sentence: "`--ledger` does not verify the ledger: it reads the file's lines as they are, with no hash-chain check."
- A run id is still checked against the anchor in `run.json`, and a changed ledger is refused.
- `--repair-path` prints the repair path verdict (raised, fixed, closed) for a run id.
- `--config` prints the per_run dollar cap.
- The exit codes: when the repair path report is printed, exit 0 means a finding took the whole path, and 1 means "no finding took the repair path", not "a node failed". 2 is a refusal. Without `--ledger` and `--repair-path`, `ygg view metrics <run-id>` exits 0 as before.
Leave the README's general exit codes line for `ygg run` unchanged.

In `docs/architecture.md` §Metrics, add a short paragraph. `--ledger` reads a ledger file with no chain check, as `ygg-cost.sh` and `ygg-repair-path.sh` did, outside the guarded ledger package. A run id is still verified against `run.json`. The repair path is three steps: `finding_raised` on node N, `node_finished` on exactly N, then `finding_closed`, keyed by finding id. It is read from the ledger lines and is not the harness's `repaired` count.

Tests come first: `TestReadmeShowsTheLedgerAndRepairPathOfMetrics` in `internal/cli/docs_test.go`. It checks that the usage text and README.md both hold the two lines word for word, that README.md holds the quoted `--ledger` sentence and the phrase "no finding took the repair path", and that docs/architecture.md mentions `--ledger`. Read the files the way the existing tests of docs_test.go do.

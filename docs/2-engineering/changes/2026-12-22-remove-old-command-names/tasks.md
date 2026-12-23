---
title: "Remove the old ygg command names and their notice tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## remove-old-command-names-T001: The dashboard's delete and the graph page's answers start the new commands

- **Acceptance criteria:**
  - [ ] `POST <ws>/runs/api/clean` starts the process with arguments `run rm ID --level L --apply [--discard-unpushed] --project P [--config C]`, never `runs rm` or `--yes`, and still answers 202.
  - [ ] `POST api/approve?run=ID` starts arguments that begin `run approve ID GATE --project DIR`, and `POST api/reject?run=ID` arguments that begin `run reject ID GATE --project DIR --reason TEXT`; the answer is still `202 {run, gate, started}`.
  - [ ] When the dashboard cannot finish a delete, its message says `run ygg run rm ID --level L --project P --config C in a shell`; a start error says `could not start ygg run rm`.
  - [ ] The dashboard's landing page with no workspace shows `ygg dashboard workspace add NAME DIR`, and the run page's delete message for a server that cannot delete says `ygg dashboard serve can, and so can ygg run rm in a shell.`
- **Named test:** internal/graphserve/clean_test.go TestCleanStartsYggRunRm (renamed from TestCleanStartsYggRunsRm), and internal/graphserve/write_test.go TestApproveStartsOneProcess
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Move the processes the web server starts to the new command names. Both new names already work in odin today (`ygg run rm --apply`, `ygg run approve`, `ygg run reject`), so this task works on its own and is the first thing a person can run: `ygg dashboard serve`, then delete a run or answer a gate from the page.

Files and changes (all in `internal/graphserve`):

- `clean.go`: the handler of `POST <ws>/runs/api/clean` builds `args := []string{"runs", "rm", ref.Run, "--level", level.String(), "--yes"}`. Make it `[]string{"run", "rm", ref.Run, "--level", level.String(), "--apply"}`; the rest (`--discard-unpushed`, `--project P`, `--config C`) is appended in the same order as today. The start error becomes `could not start ygg run rm: <err>` (500, as today). The message that tells the person to finish in a shell becomes `... run ygg run rm %s --level %s --project %s --config %s in a shell, ...` (only `runs rm` becomes `run rm`). Update the doc comments that say `ygg runs rm ... --yes` to `ygg run rm ... --apply`.
- `write.go`: the approve and reject handler builds `args := []string{verb, id, b.Gate, "--project", s.project}`. Make it `[]string{"run", verb, id, b.Gate, "--project", s.project}`. `verb` stays `approve` or `reject` for `openOutput` and every other use. The start error becomes `could not start ygg run %s: <err>`. Update the comment of `Command.Args` and the comment that says it starts `ygg approve` or `ygg reject`.
- `dashboard.go`: the route comment `starts ygg runs rm` becomes `starts ygg run rm`.
- `dashboardpage/page.html`: `<code>ygg workspace add NAME DIR</code>` becomes `<code>ygg dashboard workspace add NAME DIR</code>`.
- `runpage/clean.js`: the `absent` detail `ygg dashboard can, and so can ygg runs rm in a shell.` becomes `ygg dashboard serve can, and so can ygg run rm in a shell.`; the comment `as ygg runs rm prints a size` becomes `as ygg run rm prints a size`.
- `runpage/detail.js`: the comment `(ygg approve and ygg reject)` becomes `(ygg run approve and ygg run reject)`.

Tests, written first: in `clean_test.go`, every expected argument list (`TestCleanStartsYggRunsRm`, `TestCleanTakesNoPathFromTheRequest`, `TestCleanOfADisposableClone` and any other) expects `run`, `rm`, ..., `--apply` instead of `runs`, `rm`, ..., `--yes`; rename `TestCleanStartsYggRunsRm` to `TestCleanStartsYggRunRm`. In `write_test.go` (`TestApproveStartsOneProcess`, `TestRejectArgs`), `dashboard_test.go`, `runpage_detail_test.go` and `dashboardpage_test.go`, expected started arguments begin with `run`. Update the page test that looks for the landing page's text, and `testdata/runpage/clean.test.js` if it checks the `absent` detail.

Security does not change: the request still names only a run id, a level and `discard_unpushed`; the server still builds every path and argument itself, still refuses another origin (403), and still holds the run's lock while the process runs. Do not change which routes exist, their bodies or their status codes.

## remove-old-command-names-T002: Gate files name ygg run approve, ygg run reject and ygg run review

- **Acceptance criteria:**
  - [ ] A gate file written for an approval point has a `## Decide` section with `ygg run approve <run> <gate> [--note "..." | --decisions <file>]` and `ygg run reject <run> <gate> --reason "..." | --decisions <file>`, and holds no `ygg approve` or `ygg reject`.
  - [ ] A UI gate's `## Review the screens` section names `ygg run review <run> <gate>` and `ygg run review <run> <gate> --export <file>`, and says `ygg run approve` and `ygg run reject` read the saved choices.
  - [ ] The text of a gate that stands after its re-runs names `ygg run reject <run> <gate> --reason "..."`.
  - [ ] The escalation and contract-dispute gate texts name `ygg run approve` and `ygg run reject` only; the gates' modes and what they accept do not change.
- **Named test:** internal/engine/gates_test.go TestGateFileNamesOnlyTheNewCommands
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Change only the command names in the text odin writes into gate files. `internal/engine/gates.go` is a guarded path in odin's `guardrails.yaml`: the run stops for a person to approve this change, which is expected.

Files and changes:

- `internal/engine/gates.go`: in the text written for the `## Review the screens` section, `ygg review %s %s` becomes `ygg run review %s %s` (both the plain line and the `--export <file>` line), and `where ygg approve and ygg reject read them` becomes `where ygg run approve and ygg run reject read them`. In the `## Decide` section, every `ygg approve %s %s` becomes `ygg run approve %s %s` and every `ygg reject %s %s` becomes `ygg run reject %s %s` (the `approve` variable with and without `[--note ...]`, the three `## Decide` branches and the hard-stop `## Decide` text near the end of the file). The text of a gate that stands after its re-runs, `reject with a reason: ygg reject %s %s --reason "..."`, becomes `ygg run reject %s %s --reason "..."`.
- `internal/engine/escalation.go`: the `reject` and `approve` lines become `ygg run reject ...` and `ygg run approve ...`.
- `internal/engine/contractdispute.go`: every `ygg approve` and `ygg reject` line becomes `ygg run approve` and `ygg run reject`.
- Comments in these three files that name `ygg approve`, `ygg reject` or `ygg review` move to the new names too.

Nothing else changes: not the modes, not which gates stop, not the arguments a gate accepts, not the file's other sections.

Tests, written first: add `TestGateFileNamesOnlyTheNewCommands` to `internal/engine/gates_test.go`. It writes a gate file for an approval point (and one for a UI gate with screens, as the existing gate tests do), and checks that it holds `ygg run approve` and `ygg run reject` (and `ygg run review` for the UI gate) and no `ygg approve`, `ygg reject` or `ygg review`. Update the engine tests that expect the old text: `gates_test.go`, `decidewording_test.go`, `escalation_test.go`, `contractdispute_test.go`, `uigate_test.go`, `uikept_test.go`, `dispute_test.go`, `contract_block_test.go` and any other that fails on the new text.

## remove-old-command-names-T003: The UI review page names ygg run approve and ygg run reject

- **Acceptance criteria:**
  - [ ] The review page says `Saving approves nothing. The operator then runs ygg run approve or ygg run reject.`
  - [ ] The command the page shows after saving is `ygg run reject` when the choices hold a reason and `ygg run approve` otherwise.
  - [ ] A decisions file over 64 KiB is refused with a message that says `ygg run approve does not read` it.
  - [ ] When the server does not answer, the page says `is ygg run review still running?`.
- **Named test:** internal/gate/uireview/server_test.go TestPageNamesOnlyTheNewCommands
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** nothing

### What the plan says

Change the command names in the UI review page of `ygg run review`. `internal/gate/**` is a guarded path in odin's `guardrails.yaml`: the run stops for a person to approve this change, which is expected.

Files and changes (all in `internal/gate/uireview`):

- `page.html.tmpl`: `Saving approves nothing. The operator then runs ygg approve or ygg reject.` becomes `Saving approves nothing. The operator then runs ygg run approve or ygg run reject.`
- `page.js`: the command it returns, `decisions.reason ? 'ygg reject' : 'ygg approve'`, becomes `decisions.reason ? 'ygg run reject' : 'ygg run approve'`; `The server did not answer: is ygg review still running?` becomes `The server did not answer: is ygg run review still running?`.
- `choices.go`: `which ygg approve does not read: shorten them` becomes `which ygg run approve does not read: shorten them`; comments that name `ygg approve`, `ygg reject` or `ygg review` move to the new names.
- `page.go`: a comment or text naming an old command moves to the new name.

The page's routes, limits (64 KiB), what it saves and who may reach it do not change.

Tests, written first: add `TestPageNamesOnlyTheNewCommands` to `server_test.go`. It serves the page and reads the served HTML and `page.js`, and finds `ygg run approve` and `ygg run reject` and no `ygg approve`, `ygg reject` or `ygg review` as whole words. Update `choices_test.go`, `limits_test.go` and `server_test.go` where they expect the old text.

## remove-old-command-names-T004: Engine, run and cleaning messages name the new commands

- **Acceptance criteria:**
  - [ ] A task that cannot be retried is refused with text that names `ygg run retry`, and the retry note in the run is `ygg run retry <id>`.
  - [ ] A run's summary of overruled findings says `ygg view status lists them`, and a record.json that could not be written says `ygg run record <id> writes it`.
  - [ ] `ygg run rm` refusals name `ygg view status <id> --project <dir>`, `ygg dashboard workspace reindex` and `ygg run rm <id> --project <dir> --level forget`.
  - [ ] A library pin message and its umbrella commit name `ygg library pin`.
- **Named test:** internal/runclean/plan_test.go TestRefusalsNameTheNewCommands
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Change the old command names in the messages of `internal/engine` (files not guarded), `internal/run` and `internal/runclean`. Apply this map wherever it fits: The old name to new name map: `ygg starter` -> `ygg project init`; `ygg pin` -> `ygg library pin`; `ygg deps bump` -> `ygg project deps bump`; `ygg runs rm` -> `ygg run rm`; `ygg resume|approve|reject|retry|review|grade|score|record|report` -> `ygg run <same>`; `ygg status|metrics|board` -> `ygg view <same>`; `ygg workspace <sub>` -> `ygg dashboard workspace <sub>`; bare `ygg dashboard` -> `ygg dashboard serve`.

Files and the string literals to change:

- `internal/engine/decisions.go`: `review it (ygg review %s %s)` -> `review it (ygg run review %s %s)`.
- `internal/engine/engine.go`: `ygg record %s writes it` -> `ygg run record %s writes it`; the comment of `Warn` -> `ygg run record`.
- `internal/engine/grade.go`: `(ygg grade --task names it)` -> `(ygg run grade --task names it)`.
- `internal/engine/loop.go`: both `ygg status lists them` -> `ygg view status lists them`.
- `internal/engine/taskretry.go`: `ygg retry takes up a task` -> `ygg run retry takes up a task`; `...: ygg retry %s %s` -> `...: ygg run retry %s %s`; `note := "ygg retry " + id` -> `note := "ygg run retry " + id`.
- `internal/engine/uigate.go`: `ygg approve goes on to its publication ... and ygg reject designs again` -> `ygg run approve ...` and `ygg run reject ...`.
- `internal/run/process.go`: `ygg pin moves the pin` (twice) -> `ygg library pin moves the pin`; the `commitUmbrella(ctx, p, "ygg pin", ...)` name -> `"ygg library pin"`.
- `internal/runclean/apply.go`: `ygg status %s --project %s shows it` -> `ygg view status %s --project %s shows it`.
- `internal/runclean/plan.go`: `ygg workspace reindex adds the runs of a folder` -> `ygg dashboard workspace reindex adds ...`; `status := fmt.Sprintf("ygg status %s --project %s", ...)` -> `ygg view status`; `(ygg runs rm %s --project %s --level forget)` -> `(ygg run rm %s --project %s --level forget)`; `ygg status %s --project %s shows it` -> `ygg view status ...`.
- Code comments in `internal/engine` (not `gates.go`), `internal/run`, `internal/runclean`, `internal/runindex`, `internal/runview`, `internal/metrics`, `internal/workspace`, `internal/starter` and `internal/services` that name an old command may move to the new name; this is welcome, not required. `internal/runview/runviewtest/runviewtest.go` is test support: move any old name in its string literals too.

Do not touch `internal/engine/gates.go`, `escalation.go`, `contractdispute.go` (another task) or `internal/gate/**`. Behaviour, refusals and exit codes do not change: only the command names in the text.

Tests, written first: add `TestRefusalsNameTheNewCommands` to `internal/runclean/plan_test.go`, which makes a plan that is refused for a running run and for a run not in the index and checks that the reasons hold `ygg view status` and `ygg dashboard workspace reindex` and no `ygg status` or `ygg workspace`. Update the tests that expect the old text: `internal/engine/taskretry_test.go`, `retro_test.go`, `loop_test.go`, `grade_skip_test.go`, `grade_stale_test.go`, `unavailable_test.go`, `blocked_test.go`, `budget_test.go`, `ledger_fields_test.go`, `publish_test.go`, `internal/runclean/plan_test.go`, `internal/run/runtime_test.go`, `internal/metrics/retry_test.go`, `internal/runindex/index_test.go`, `internal/runview/usage_test.go`, and any other that fails on the new text.

## remove-old-command-names-T005: The run commands' messages and usage name the new commands

- **Acceptance criteria:**
  - [ ] `ygg run resume`, `ygg run approve`, `ygg run reject`, `ygg run retry`, `ygg run review`, `ygg run grade`, `ygg run score`, `ygg run record`, `ygg run report` and `ygg run rm`, given bad flags or the wrong number of arguments, name themselves as `ygg run <verb>` (for example `usage of ygg run approve:` and `ygg run report: want one run id`), never `ygg <verb>` alone.
  - [ ] A run that stops at a gate prints `ygg run approve ...` and `ygg run reject ...`; a failed or paused run prints `ygg run resume <id>`; a run with given-up tasks prints `ygg run retry <id> <task>`.
  - [ ] `ygg run review` prints `ygg run approve <run> <gate> or ygg run reject <run> <gate>` and `ygg run review <run> <gate> --export <file>`.
  - [ ] `ygg run start --workspace` help says `one of ygg dashboard workspace list`, and `ygg view status` of an interrupted run says `ygg run resume <id>`.
- **Named test:** internal/cli/cli_test.go TestRunCommandsNameTheirNewNames
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Change the text the run commands of the CLI print, in `internal/cli`. The old top-level names still run after this task (another task removes them); only the words change. Apply this map: The old name to new name map: `ygg starter` -> `ygg project init`; `ygg pin` -> `ygg library pin`; `ygg deps bump` -> `ygg project deps bump`; `ygg runs rm` -> `ygg run rm`; `ygg resume|approve|reject|retry|review|grade|score|record|report` -> `ygg run <same>`; `ygg status|metrics|board` -> `ygg view <same>`; `ygg workspace <sub>` -> `ygg dashboard workspace <sub>`; bare `ygg dashboard` -> `ygg dashboard serve`.

Files and changes:

- `cli.go`: the names given to `c.parse` gain their group: `resume` -> `run resume`, `retry` -> `run retry`, and in `decide(name, ...)` pass `"run "+name` to `c.parse` (keep `name` itself for the verb logic). The `--workspace` flag help of `runStart`: `one of ygg workspace list` -> `one of ygg dashboard workspace list`. The messages: `Fix the cause, then run: ygg resume %s` -> `ygg run resume %s`; `ygg retry takes up a task of a run that is not running` -> `ygg run retry ...`; `ygg retry %s <task> [--reason "..."]` -> `ygg run retry ...`; `Review the screens first: ygg review %s %s.` -> `ygg run review %s %s.`; every `ygg approve %s %s` and `ygg reject %s %s` line printed at a gate -> `ygg run approve` / `ygg run reject`; `run: ygg resume %s` after a pause -> `ygg run resume %s`; the status line `ygg resume` + s.ID -> `ygg run resume`. Doc comments of these functions move to the new names too.
- `review.go`: `c.parse("review"` -> `c.parse("run review"`; `run ygg review %s %s --export <file>` -> `ygg run review ...`; `run ygg approve %s %s or ygg reject %s %s` -> `ygg run approve ... or ygg run reject ...`; `then run ygg approve %s %s --decisions <that file>, or ygg reject.` -> `ygg run approve ... or ygg run reject.`
- `grade.go`, `score.go`, `record.go`, `report.go`, `report_redact.go`: the `c.parse` names become `run grade`, `run score`, `run record`, `run report`; `ygg record takes one run` -> `ygg run record takes one run`; `ygg report: want one run id` -> `ygg run report: want one run id`; `ygg score takes one run` -> `ygg run score takes one run`; `Running ygg score again` -> `Running ygg run score again`; `Run: ygg record %s` -> `Run: ygg run record %s`.
- `runs.go`: `c.parse("runs rm"` -> `c.parse("run rm"`; `ygg runs rm names no run` -> `ygg run rm names no run`; `ygg runs rm takes run ids` -> `ygg run rm takes run ids`; `so ygg runs rm removes no folder` -> `so ygg run rm removes no folder`. Leave `runsUsage`, `--yes` and the `runs` group as they are (another task).

Behaviour, flags and exit codes do not change. `usage` (the text of `ygg help`) does not change, and `command_schema_test.go` passes unchanged.

Tests, written first: add `TestRunCommandsNameTheirNewNames` to `cli_test.go`: it runs `run approve` with no arguments, `run report` with two ids and `run rm` with no run, and checks standard error names `ygg run approve`, `ygg run report` and `ygg run rm`, and holds no `ygg approve`, `ygg report:` or `ygg runs rm`. Update the tests that expect the old text: `cli_test.go`, `review_test.go`, `retry_test.go`, `score_test.go`, `record_test.go`, `grade_test.go`, `overrule_test.go`, `runs_test.go`, `runview_test.go`, `e2e_test.go`, `loop_e2e_test.go` and any other that fails on the new text.

## remove-old-command-names-T006: The view, library, project and dashboard commands' messages name the new commands

- **Acceptance criteria:**
  - [ ] `ygg view status`, `ygg view metrics`, `ygg view board`, `ygg library pin`, `ygg project init`, `ygg project deps bump` and `ygg dashboard workspace reindex`, given bad flags or arguments, name themselves by their new names (for example `ygg view metrics: want 1 argument(s)` and `ygg library pin: want a library`), never `ygg metrics`, `ygg pin` or `ygg starter`.
  - [ ] `ygg dashboard serve` prints that the page's Approve and Reject answer a gate as `ygg run approve` and `ygg run reject` do; a bad argument of a dashboard subcommand names `ygg dashboard serve`, `url` or `rotate-key`.
  - [ ] `ygg dashboard workspace` messages and the workspace refusals of `ygg run start` name `ygg dashboard workspace list`, `ygg dashboard workspace add <name> <dir>` and `ygg dashboard workspace reindex`.
  - [ ] `ygg doctor` names `ygg run resume <id>` for an interrupted run.
- **Named test:** internal/cli/groups_test.go TestGroupCommandsNameTheirNewNames
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** remove-old-command-names-T005

### What the plan says

Change the text of the other CLI commands in `internal/cli`. The old top-level names still run after this task; only the words change. Apply this map: The old name to new name map: `ygg starter` -> `ygg project init`; `ygg pin` -> `ygg library pin`; `ygg deps bump` -> `ygg project deps bump`; `ygg runs rm` -> `ygg run rm`; `ygg resume|approve|reject|retry|review|grade|score|record|report` -> `ygg run <same>`; `ygg status|metrics|board` -> `ygg view <same>`; `ygg workspace <sub>` -> `ygg dashboard workspace <sub>`; bare `ygg dashboard` -> `ygg dashboard serve`.

Files and changes:

- `cli.go`: `c.parse("status"` -> `c.parse("view status"`.
- `metrics.go`, `metrics_compare.go`, `board.go`: `c.parse` names -> `view metrics`, `view metrics --compare`, `view board`; `ygg metrics: want 1 argument(s)` -> `ygg view metrics: want 1 argument(s)`.
- `pin.go`: `c.parse("pin"` -> `c.parse("library pin"`; `ygg pin: want a library` -> `ygg library pin: want a library`.
- `starter.go`: `c.parse("starter"` -> `c.parse("project init"`; `ygg starter: want at most one umbrella folder` and `ygg starter: %s` -> `ygg project init: ...`.
- `deps.go`: `c.parse("deps bump"` -> `c.parse("project deps bump"`, and any literal `ygg deps` -> `ygg project deps`.
- `groups.go`: the `subHelp` keys `starter` and `deps bump` become `project init` and `project deps bump`, so the same sentences still show in their help.
- `workspace.go`: `workspaceUsage` starts `ygg dashboard workspace (a workspace is ...)`; `ygg workspace reindex %s adds the runs they miss` -> `ygg dashboard workspace reindex %s ...`; `ygg workspace: unknown subcommand %q` -> `ygg dashboard workspace: unknown subcommand %q`; `c.parse("workspace reindex"` -> `c.parse("dashboard workspace reindex"`.
- `runindex.go`: `ygg workspace list shows them, ygg workspace add <name> <dir> adds one` -> `ygg dashboard workspace list shows them, ygg dashboard workspace add <name> <dir> adds one`; `ygg workspace reindex <name> adds its runs` -> `ygg dashboard workspace reindex <name> ...`.
- `doctor.go`: `; ygg resume` + s.ID -> `; ygg run resume` + s.ID.
- `dashboard.go`: `dashboardUsage` becomes `want ygg dashboard serve [--port <port>] | url [--port <port>] | rotate-key [--port <port>] | workspace ...`; in `dashboardDo` the flag set is named `"ygg dashboard serve"` when sub is empty and `"ygg dashboard "+sub` otherwise; the serve text `as ygg approve and ygg reject do` -> `as ygg run approve and ygg run reject do`. Leave the bare-`dashboard` function as it is (another task).
- Comments in `leftovers.go`, `graph.go` and these files that name old commands may move to the new names.

Behaviour, flags, output on standard output and exit codes do not change. `usage` does not change, and `command_schema_test.go` passes unchanged.

Tests, written first: add `TestGroupCommandsNameTheirNewNames` to `groups_test.go`: it runs `view metrics` with no argument, `library pin` with no argument and `dashboard workspace nosuch`, and checks standard error names `ygg view metrics`, `ygg library pin` and `ygg dashboard workspace`, and holds no `ygg metrics`, `ygg pin` or `ygg workspace` as whole words. Update the tests that expect the old text: `metrics_test.go`, `metrics_ledger_test.go`, `board_test.go`, `pin_test.go`, `starter_test.go`, `deps_test.go`, `workspace_test.go`, `runindex_test.go`, `dashboard_test.go`, `doctor*_test.go`, `groups_test.go` and any other that fails.

## remove-old-command-names-T007: The old run-group names no longer run

- **Acceptance criteria:**
  - [ ] `ygg resume`, `ygg approve`, `ygg reject`, `ygg retry`, `ygg review`, `ygg grade`, `ygg score`, `ygg record` and `ygg report`, with any arguments, each write `ygg: unknown command "<name>"` then the usage text on standard error, nothing on standard output, and exit 2.
  - [ ] `ygg approve r1 proposal-gate` on a run waiting at that gate leaves the gate waiting.
  - [ ] `ygg run approve`, `ygg run reject`, `ygg run resume` and the other `ygg run` subcommands work as before, and bare `ygg run --graph <name>` still starts a run.
  - [ ] `command_schema_test.go` passes unchanged.
- **Named test:** internal/cli/aliases_test.go TestOldRunNamesAreUnknown
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** remove-old-command-names-T001, remove-old-command-names-T005

### What the plan says

Remove the old top-level names of the run group from the table of commands.

File `internal/cli/cli.go`, function `MainWithInput`: delete the entries `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record` and `report` from the map `cmds`. The existing unknown-command branch then answers them: `ygg: unknown command %q` followed by `usage` on standard error, exit `ExitRefused` (2). Delete the same nine rows from `oldNames`. The methods (`c.resume`, `c.approve`, ...) stay: `runGroup` in `groups.go` still dispatches to them. Do not change `usage`.

Tests, written first: in `internal/cli/aliases_test.go`, add `TestOldRunNamesAreUnknown`: for each of the nine names it calls `Main` with the name and plausible arguments (for `approve`, a run waiting at a gate in a temporary project, as the existing tests build one), checks exit 2, standard error starting `ygg: unknown command "<name>"` and holding the usage, standard output empty, and for `approve` that the run still waits at the gate. Delete the alias tests of these nine names in `aliases_test.go`. Move every other test in `internal/cli` that calls one of these nine names as the first argument (directly or through a helper) to `run <name>`: among them `cli_test.go`, `e2e_test.go`, `review_test.go`, `retry_test.go`, `grade_test.go`, `score_test.go`, `record_test.go`, `report_test.go`, `report_redact_test.go`, `overrule_test.go`, `loop_e2e_test.go`, `newer_run_test.go`, `unavailable_test.go`, `realms_e2e_test.go` and `realms_content_test.go`. A test elsewhere in odin that starts the `ygg` binary with one of these names moves too; `internal/graphserve` already starts `run approve` and `run reject`.

## remove-old-command-names-T008: ygg runs rm, ygg run rm --yes and bare ygg dashboard are refused

- **Acceptance criteria:**
  - [ ] `ygg runs rm <run-id>` exits 2, writes `ygg runs: unknown subcommand "rm"` and a `runs` usage that names only `rename <run-id> [<name>] [--project <dir>]` on standard error, and the run's folder, index lines and containers stay; `ygg runs rename <run-id> <name>` works as before.
  - [ ] `ygg run rm <run-id> --yes` is refused as an unknown flag, removes nothing and exits 2; `ygg run rm <run-id> --apply` removes the run; `ygg run rm <run-id>` prints the plan, changes nothing and exits 3; `ygg run rm --help` lists no `--yes`.
  - [ ] Bare `ygg dashboard` and `ygg dashboard --port 8787` start no server, write on standard error the same text `ygg dashboard --help` prints on standard output, write nothing else, and exit 2.
  - [ ] `ygg dashboard serve`, `url`, `rotate-key` and `workspace ...` work as before, and no command prints `--yes goes in the next release`.
- **Named test:** internal/cli/aliases_test.go TestRunsRmYesAndBareDashboardAreRefused
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** remove-old-command-names-T001, remove-old-command-names-T005, remove-old-command-names-T006

### What the plan says

Remove `ygg runs rm`, the `--yes` flag of `ygg run rm`, and the server start of bare `ygg dashboard`.

Files and changes:

- `internal/cli/runs.go`: in `runs`, delete the `case "rm"`; an `rm` now reaches the existing unknown-subcommand refusal. `runsUsage` becomes `ygg runs: want rename <run-id> [<name>] [--project <dir>]`. In `runsRm`, delete the `yes` field of `rmOptions`, the `--yes` flag and the block that sets `apply` and prints `ygg: --yes is now --apply; --yes goes in the next release`; the `--mode` refusal names a new constant `runRmUsage`, the `ygg run rm` line of `usage` (`ygg run rm [<run-id>...] [--level forget|run|clone] ... [--discard-unpushed]`). Fix the doc comment of `runsRm` (no alias). `--yes` then fails as an unknown flag through `c.parse`, which exits 2 before anything is read or removed.
- `internal/cli/groups.go`, `dashboardGroup`: the bare function is no longer `c.dashboard`; it is one that writes `groupHelp("dashboard")` to standard error and returns `ExitRefused`. It writes no other line. Delete `c.dashboard` in `dashboard.go`; `dashboardDo` stays for `serve`, `url` and `rotate-key`.
- `internal/cli/cli.go`: delete the rows `runs rm` and `dashboard` (bare) of `oldNames`. `usage` does not change.

Tests, written first: add `TestRunsRmYesAndBareDashboardAreRefused` to `internal/cli/aliases_test.go`. It makes a finished run in a temporary project with an index (as `runs_test.go` does) and checks: `runs rm <id>` exits 2 with `unknown subcommand "rm"` and the run folder and its index lines stay; `run rm <id> --yes --no-containers` exits 2 and the folder stays; `dashboard` and `dashboard --port 0` exit 2, standard error equals what `dashboard --help` writes to standard output, and no address is printed. Delete the alias tests of `runs rm` and bare `dashboard`. In `runs_test.go`, every `runs rm ... --yes` call becomes `run rm ... --apply` (and any `runs rm` without `--yes` becomes `run rm`). In `runs_apply_test.go`, delete the `--yes` note tests and replace them with one that `--yes` is refused with exit 2 and `ygg run rm --help` holds no `--yes`. Keep `runs_rename_test.go` passing unchanged. `--yes` of `ygg init` and `ygg models setup` is not touched.

## remove-old-command-names-T009: The remaining old names and the notice are gone

- **Acceptance criteria:**
  - [ ] `ygg starter`, `ygg pin lib abc123`, `ygg deps bump x 1.0.0 --canary a`, `ygg status --project .`, `ygg metrics`, `ygg board` and `ygg workspace list` each write `ygg: unknown command "<name>"` then the usage on standard error, nothing on standard output, and exit 2; `ygg pin` leaves `umbrella.yaml` unchanged.
  - [ ] No invocation of `ygg` writes `the old name goes in the next release` or a line starting `ygg: "ygg` that says a name `is now` another.
  - [ ] `ygg project init`, `ygg library pin`, `ygg project deps bump`, `ygg view status|metrics|board`, `ygg dashboard workspace ...`, `ygg runs rename`, `ygg bridge`, `ygg init --yes` and `ygg models setup --yes` work as before.
  - [ ] `command_schema_test.go` passes unchanged and `ygg help` prints the same usage as before.
- **Named test:** internal/cli/aliases_test.go TestOldNamesAreUnknown
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** remove-old-command-names-T007, remove-old-command-names-T008

### What the plan says

Remove the last old top-level names and the notice code.

File `internal/cli/cli.go`: delete `starter`, `pin`, `deps`, `status`, `metrics`, `board` and `workspace` from the map `cmds` in `MainWithInput`; `runs`, `bridge`, `init`, `project`, `library`, `view`, `dashboard`, `run`, `graph`, `doctor`, `sandbox` and `models` stay. Delete the call `c.aliasNotice(args)`, the function `aliasNotice`, the type `oldName` and the table `oldNames`. Drop imports that become unused. The methods `c.starter`, `c.pin`, `c.deps`, `c.status`, `c.metrics`, `c.board` and `c.workspace` stay: the groups dispatch to them.

Tests, written first: in `internal/cli/aliases_test.go`, add `TestOldNamesAreUnknown`, a table of all sixteen old top-level names (`starter`, `pin`, `deps`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report`, `status`, `metrics`, `board`, `workspace`) with arguments such as `status --project .`, `pin lib abc123` (in a project with an `umbrella.yaml`, which must be byte for byte the same after), `deps bump x 1.0.0 --canary a` and `workspace list`. Each exits 2, writes `ygg: unknown command "<name>"` and the usage to standard error, and nothing to standard output, and no standard error holds `the old name goes in the next release` or ` is now `. Delete the remaining alias tests; the file then holds only the refusal tests and a test that `runs rename`, `bridge` and the new names still dispatch. Move every test in `internal/cli` that calls one of these seven names first to its new name: among them `deps_test.go`, `metrics_test.go`, `metrics_ledger_test.go`, `board_test.go`, `pin_test.go`, `starter_test.go`, `workspace_test.go`, `runindex_test.go`, `watch_test.go`, `status_realms_test.go`, `bump_report_test.go`, `groups_test.go`, `cli_test.go` and `e2e_test.go` (`models status` is a models subcommand and stays). A test elsewhere in odin, such as `internal/deps/bump_more_test.go`, that calls the CLI or the `ygg` binary with an old name moves too. `GOWORK=off go test -race ./...` passes in odin.

## remove-old-command-names-T010: README, architecture, DESIGN and PRODUCT name only the new commands

- **Acceptance criteria:**
  - [ ] `README.md` says `--yes` is not a flag of `ygg run rm` (refused, exit 2), no longer says `--yes` is an alias of `--apply`, and no longer holds the paragraph of old names that still work.
  - [ ] `docs/architecture.md` says `ygg run grade`, `ygg project deps bump`, `ygg view metrics`, `ygg view board`, `ygg run report`, `ygg run retry` and `ygg project init`, and the gate and graph-editor text names `ygg run approve` and `ygg run reject`.
  - [ ] `DESIGN.md` says `the size as ygg run rm prints it`, `ygg dashboard workspace add NAME DIR`, and that `ygg dashboard serve` opens the landing page; `PRODUCT.md` says `ygg view status --watch`, `ygg run approve` and `ygg run reject`.
  - [ ] None of the four files holds an old name of the map as a command (`ygg` then an old name).
- **Named test:** internal/cli/docs_test.go TestTheDocsNameEveryCommand
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** remove-old-command-names-T009

### What the plan says

Update odin's four documents to the new names, after the behaviour has changed. The old name to new name map: `ygg starter` -> `ygg project init`; `ygg pin` -> `ygg library pin`; `ygg deps bump` -> `ygg project deps bump`; `ygg runs rm` -> `ygg run rm`; `ygg resume|approve|reject|retry|review|grade|score|record|report` -> `ygg run <same>`; `ygg status|metrics|board` -> `ygg view <same>`; `ygg workspace <sub>` -> `ygg dashboard workspace <sub>`; bare `ygg dashboard` -> `ygg dashboard serve`.

Files and changes:

- `README.md`: in the paragraph on `ygg run rm`, replace `--yes` is an alias of `--apply` for one release; with the text: `--dry-run` changes nothing, with `--apply` too, and exits 0 when the plan can go, 2 when a run is refused. `--yes` is not a flag of `ygg run rm`: `ygg run rm <run-id> --yes` is refused as an unknown flag, removes nothing and exits 2. Delete the paragraph that starts `These old names still work for this release.` Keep `ygg init ... [--yes]` and `ygg models ... setup ... [--yes]`. Any other old name moves.
- `docs/architecture.md`: every old command name moves by the map (about 39 places), including `ygg approve`/`ygg reject` -> `ygg run approve`/`ygg run reject`, and the graph editor's approve and reject: they start `ygg run approve` or `ygg run reject` for the pending gate, detached, and answer `202 {run, gate, started}`; the process's arguments are `run approve|reject RUN GATE --project DIR [--note TEXT | --reason TEXT]`. The dashboard's delete starts `ygg run rm ID --level L --apply [--discard-unpushed] --project P [--config C]`.
- `DESIGN.md`: `the size as ygg runs rm prints it` -> `the size as ygg run rm prints it`; `ygg workspace add NAME DIR` -> `ygg dashboard workspace add NAME DIR`; the sentence where bare `ygg dashboard` opens on a page of its own says `ygg dashboard serve` opens it; `ygg review` -> `ygg run review`; `ygg resume` -> `ygg run resume`; `ygg reject --reason` -> `ygg run reject --reason`. Keep DESIGN.md's front matter as it is.
- `PRODUCT.md`: the Operating Context line becomes `- Used next to the terminal, where the operator also runs ygg run, ygg view status --watch,` / `ygg run approve and ygg run reject.` (with the backticks as today); `ygg review` (line 6) -> `ygg run review`.
Do not touch `.impeccable/records` or `testdata/`.

Tests, written first: in `internal/cli/docs_test.go`, `TestTheDocsNameEveryCommand` asks `docs/architecture.md` for `ygg run grade`, `ygg project deps bump`, `ygg view metrics`, `ygg view board`, `ygg run report`, `ygg run retry` and `ygg project init` instead of `ygg grade`, `ygg deps bump`, `ygg metrics`, `ygg board`, `ygg report`, `ygg retry` and `ygg starter`. `TestTheReadmeShowsTheCommandTree` adds that `README.md` holds no `alias of --apply` and no `old name goes in the next release`.

## remove-old-command-names-T011: A test keeps the old command names from coming back

- **Acceptance criteria:**
  - [ ] `TestNoTextNamesAnOldCommand` reads the string literals of every non-test Go file under `internal/` and `cmd/`, every `*.html`, `*.tmpl` and `*.js` under `internal/`, and `README.md`, `docs/architecture.md`, `DESIGN.md` and `PRODUCT.md`, skipping `.impeccable/records` and any `testdata/` folder.
  - [ ] It fails, naming the file and the text, on `ygg` followed by one of the sixteen old top-level names as a whole word, on `ygg runs rm`, and on `ygg dashboard` not followed by whitespace and one of `serve`, `url`, `rotate-key`, `workspace`, `help`, `--help` or `-h`.
  - [ ] It passes on odin after this change, and fails when a literal such as `"ygg status"` or `"ygg dashboard"` is put back (checked by a table test of the matcher).
  - [ ] `GOWORK=off go test -race ./...` passes in odin.
- **Named test:** internal/cli/oldnames_test.go TestNoTextNamesAnOldCommand
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** remove-old-command-names-T002, remove-old-command-names-T003, remove-old-command-names-T004, remove-old-command-names-T006, remove-old-command-names-T009, remove-old-command-names-T010

### What the plan says

Add a guard test so no old command name comes back (owner decision q4).

New file `internal/cli/oldnames_test.go` (package `cli`). The test runs with the package folder as working directory, so odin's root is `../..`. It:

- walks `../../internal` and `../../cmd` for `*.go` files whose name does not end in `_test.go`, parses each with `go/parser` and `go/ast`, and collects the value of every `*ast.BasicLit` of kind `token.STRING` (unquoted with `strconv.Unquote`); comments are not checked;
- reads, whole, every `*.html`, `*.tmpl` and `*.js` file under `../../internal`, and `../../README.md`, `../../docs/architecture.md`, `../../DESIGN.md` and `../../PRODUCT.md`;
- skips any path with a `testdata` element and anything under `.impeccable/records`;
- matches each text with a function `oldCommandIn(text string) string` that returns the first offending match or empty: `ygg` then whitespace then one of `starter|pin|deps|resume|approve|reject|retry|review|grade|score|record|report|status|metrics|board|workspace` as a whole word (`\bygg\s+(starter|...|workspace)\b`), or `ygg\s+runs\s+rm\b`, or `\bygg\s+dashboard\b` not followed by `\s+(serve|url|rotate-key|workspace|help|--help|-h)\b`. Go's regexp has no look-ahead: find each `ygg dashboard` match and check what follows it by hand;
- reports each hit with `t.Errorf("%s holds %q", path, match)`.
Add `TestOldCommandIn`, a table test of `oldCommandIn`: `ygg status r1`, `ygg approve`, `ygg runs rm r1`, `ygg dashboard`, `ygg dashboard --port 1` and `ygg dashboard:` are caught; `ygg view status`, `ygg run approve`, `ygg runs rename`, `ygg dashboard serve`, `ygg dashboard  workspace add`, `ygg dashboard --help`, `ygg statuses` and `ygg.workspace-list/v1` are not.
Mark both tests per the leaf's rules on parallel tests in `internal/cli`.

If the test finds a literal that the earlier tasks missed, change that text to the new name by the map in the same change, and update the test that expected it. The old name to new name map: `ygg starter` -> `ygg project init`; `ygg pin` -> `ygg library pin`; `ygg deps bump` -> `ygg project deps bump`; `ygg runs rm` -> `ygg run rm`; `ygg resume|approve|reject|retry|review|grade|score|record|report` -> `ygg run <same>`; `ygg status|metrics|board` -> `ygg view <same>`; `ygg workspace <sub>` -> `ygg dashboard workspace <sub>`; bare `ygg dashboard` -> `ygg dashboard serve`. A hit in `internal/engine/gates.go` or `internal/gate/**` is in a guarded path; change it as well. Do not change a file under `testdata/` or `.impeccable/records`.

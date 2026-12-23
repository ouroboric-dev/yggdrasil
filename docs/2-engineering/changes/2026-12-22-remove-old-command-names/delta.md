---
title: "Remove the old ygg command names and their notice delta"
status: draft
date: 2026-12-22
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in odin README §Usage
  - Will read: The old top-level names no longer run. They are `starter`, `pin`, `deps`, `resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report`, `status`, `metrics`, `board` and `workspace`. For each, `ygg <name> [args...]` does no work: it writes `ygg: unknown command "<name>"` and then the usage text on standard error, writes nothing on standard output, and exits 2, the same as `ygg nosuchcommand` does today. Example: `ygg status --project .` prints `ygg: unknown command "status"` and exits 2; `ygg approve r1 proposal-gate` prints `ygg: unknown command "approve"`, exits 2 and leaves the run's gate waiting; `ygg pin lib abc123` exits 2 and leaves `umbrella.yaml` unchanged; `ygg deps bump x 1.0.0 --canary a` and `ygg workspace list` exit 2 the same way. The table of old names (`oldNames` in `internal/cli/cli.go`) and the old entries of the table of commands go.
- **R2** (added), in odin README §Usage
  - Will read: `ygg runs rm` no longer runs. `ygg runs rm <run-id> [flags]` removes nothing (the run's folder, its index lines and its containers stay), writes `ygg runs: unknown subcommand "rm"` and the `runs` usage on standard error, and exits 2. The `runs` usage names only `rename <run-id> [<name>] [--project <dir>]`. `ygg run rm` is the only command that removes runs. `ygg runs rename <run-id> [<name>]` works as it does today (decision q2).
- **R3** (added), in odin README §Usage
  - Will read: Bare `ygg dashboard`, with no argument or with a flag first (such as `ygg dashboard --port 8787`), starts no server and listens on no port. It writes the `dashboard` group's usage on standard error, the same text `ygg dashboard --help` prints, and exits 2, as `ygg view` with no subcommand does. It writes no line that names another command as a notice (decision q1). `ygg dashboard serve [--port <port>]` starts the server, as bare `ygg dashboard` did. `ygg dashboard --help` still prints the group's usage on standard output and exits 0. `ygg dashboard serve`, `url`, `rotate-key` and `workspace add|list|remove|reindex` work as they do today.
- **R4** (modified), in odin README §Usage
  - Will read: and the bytes that would go, and changes nothing unless `--apply` is given: without it, it exits 3; `--dry-run` changes
    nothing, with `--apply` too, and exits 0 when the plan can go, 2 when a run is refused. `--yes` is not a flag of `ygg run rm`: `ygg run rm <run-id> --yes` is refused as an unknown flag, removes nothing and exits 2. `ygg run rm <run-id> --apply` removes the run as before. The help of `ygg run rm` lists no `--yes`, and the command never prints `ygg: --yes is now --apply; --yes goes in the next release`.
  - Reads now: and the bytes that would go, and changes nothing unless `--apply` is given: without it, it exits 3; `--yes` is an alias of `--apply` for one release; `--dry-run` changes
    nothing, with `--apply` too, and exits 0 when the plan can go, 2 when a run is refused.
- **R5** (removed), in odin README §Usage
  - Reads now: These old names still work for this release. Each prints its new name on standard error, and the old name goes in the next release: `ygg starter` is `ygg project init`; `ygg pin` is `ygg library pin`; `ygg deps bump` is `ygg project deps bump`; `ygg runs rm` is `ygg run rm`; `ygg resume`, `approve`, `reject`, `retry`, `review`, `grade`, `score`, `record` and `report` are `ygg run <same>`; `ygg status`, `metrics` and `board` are `ygg view <same>`; `ygg workspace` is `ygg dashboard workspace`; a bare `ygg dashboard` is `ygg dashboard serve`.
  - Why it goes: The old names no longer work (R1, R2, R3). The operator decided on 2026-12-22 that they go now, not after a release.
- **R6** (added), in odin README §Usage
  - Will read: No command prints the notice of an old name any more. No `ygg` invocation writes, on standard output or standard error, the text `the old name goes in the next release`, the text `--yes goes in the next release`, or a line that starts `ygg: "ygg` and says a name `is now` another. The notice code (`aliasNotice` in `internal/cli/cli.go`) goes.
- **R7** (added), in odin README §Usage
  - Will read: What stays: bare `ygg run --graph <name> [flags]`, with no `start`, still starts a run exactly as `ygg run start --graph <name> [flags]` does. `--yes` keeps its meaning where it answers a prompt: `ygg init --yes` and `ygg models setup --yes`. `ygg run rm` without `--apply` prints the plan, changes nothing and exits 3. Every new name (the `run`, `view`, `library`, `project` and `dashboard` groups and their subcommands, `ygg init`, `ygg doctor`, `ygg graph`, `ygg models`, `ygg sandbox`) keeps its flags, output and exit codes, and hidden commands that are not old names, such as `ygg bridge`, keep working. The usage text of `ygg help` lists the same command tree as today, and the command-schema test of B-535 (`internal/cli/command_schema_test.go`) passes unchanged.
- **R8** (added), in odin docs/architecture.md §Responsibilities
  - Will read: A gate file names only the new commands. Its `## Decide` section tells the person to run `ygg run approve <run> <gate> [--note "..." | --decisions <file>]` and `ygg run reject <run> <gate> --reason "..." | --decisions <file>`, never `ygg approve` or `ygg reject`. Its `## Review the screens` section names `ygg run review <run> <gate>` and `ygg run review <run> <gate> --export <file>`, and says `ygg run approve` and `ygg run reject` read the saved choices. The text of a gate that stands after a re-run names `ygg run reject <run> <gate> --reason "..."`. A test writes a gate file for an approval point and finds `ygg run approve` and `ygg run reject` in it, and no `ygg approve` or `ygg reject`. The gate's modes and what it accepts do not change.
- **R9** (added), in odin docs/architecture.md §Responsibilities
  - Will read: The UI review page (`internal/gate/uireview`) and its messages name only the new commands: the page says `Saving approves nothing. The operator then runs ygg run approve or ygg run reject.`, and the refusal of an over-large decisions file says `ygg run approve does not read` it. Every command the page shows a person to type is `ygg run approve` or `ygg run reject`.
- **R10** (modified), in odin docs/architecture.md §Responsibilities
  - Will read: the page's state beside it; `ygg run approve` and `ygg run reject` read it when given no file and no text. Saving approves
  - Reads now: the page's state beside it; `ygg approve` and `ygg reject` read it when given no file and no text. Saving approves
- **R11** (modified), in odin docs/architecture.md §Graph editor
  - Will read: start `ygg run approve` or `ygg run reject` for the pending gate, detached, and answer `202 {run, gate, started}`. The process's arguments are `run approve|reject RUN GATE --project DIR [--note TEXT | --reason TEXT]`. A test of `POST api/approve?run=ID` checks the started arguments begin `run approve`, and the run goes on past the gate.
  - Reads now: start `ygg approve` or `ygg reject` for the pending gate, detached, and answer `202 {run, gate, started}`.
- **R12** (added), in odin docs/architecture.md §Graph editor
  - Will read: The run dashboard's delete (`POST <ws>/runs/api/clean`, `internal/graphserve/clean.go`) starts `ygg run rm ID --level L --apply [--discard-unpushed] --project P [--config C]`, never `ygg runs rm … --yes`, and answers 202 as today. A delete from the dashboard removes the run. When the dashboard cannot finish the delete itself, its message tells the person to `run ygg run rm ID --level L --project P --config C in a shell`. An error starting it says `could not start ygg run rm`. The dashboard tests expect `run rm … --apply`.
- **R13** (modified), in odin DESIGN.md §The delete
  - Will read: the size as `ygg run rm` prints it
  - Reads now: the size as `ygg runs rm` prints it
- **R14** (modified), in odin DESIGN.md §The dashboard's landing page
  - Will read: workspace". With no workspace the page says how to make one, `ygg dashboard workspace add NAME DIR`. It reads the list every
  - Reads now: workspace". With no workspace the page says how to make one, `ygg workspace add NAME DIR`. It reads the list every
- **R15** (added), in odin DESIGN.md §The dashboard's landing page
  - Will read: The dashboard's landing page (`internal/graphserve/dashboardpage`), with no workspace, shows `ygg dashboard workspace add NAME DIR`, not `ygg workspace add NAME DIR`. The page is started by `ygg dashboard serve`, and DESIGN.md says so where it says bare `ygg dashboard` opens the page.
- **R16** (modified), in odin PRODUCT.md §Operating Context
  - Will read: - Used next to the terminal, where the operator also runs `ygg run`, `ygg view status --watch`,
      `ygg run approve` and `ygg run reject`.
  - Reads now: - Used next to the terminal, where the operator also runs `ygg run`, `ygg status --watch`,
      `ygg approve` and `ygg reject`.
- **R17** (added), in odin README §Usage
  - Will read: Every message, help line, flag description and hint odin prints, every text it writes into a file a person or an agent reads (such as a gate file), every web page it serves, and odin's `README.md`, `docs/architecture.md`, `DESIGN.md` and `PRODUCT.md` name the new command for each old one: `ygg starter` → `ygg project init`; `ygg pin` → `ygg library pin`; `ygg deps bump` → `ygg project deps bump`; `ygg runs rm` → `ygg run rm`; `ygg resume|approve|reject|retry|review|grade|score|record|report` → `ygg run <same>`; `ygg status|metrics|board` → `ygg view <same>`; `ygg workspace <sub>` → `ygg dashboard workspace <sub>`; bare `ygg dashboard` → `ygg dashboard serve`. Examples: the `--workspace` flag's help says `one of ygg dashboard workspace list`; `docs/architecture.md` says `ygg run grade`, `ygg project deps bump`, `ygg view metrics`, `ygg view board`, `ygg run report`, `ygg run retry` and `ygg project init`, and the docs test (`internal/cli/docs_test.go`) asks for those new names instead of the old ones. The dated records under `.impeccable/records` and the recorded fixtures under `testdata/impeccable` stay as written.
- **R18** (added), in odin README §Usage
  - Will read: A test keeps the old names from coming back (decision q4). It reads the string literals of odin's Go files that are not tests (`internal/**` and `cmd/**`, excluding `*_test.go`), the files odin serves as web pages (`*.html`, `*.tmpl`, `*.js` under `internal/`), and `README.md`, `docs/architecture.md`, `DESIGN.md` and `PRODUCT.md`. It fails, naming the file and the text, when one holds `ygg` followed by an old top-level name of R1 as a whole word (such as `ygg status` or `ygg approve`), `ygg runs rm`, or `ygg dashboard` not followed by whitespace and one of `serve`, `url`, `rotate-key`, `workspace`, `help`, `--help` or `-h`. It skips `.impeccable/records` and `testdata/`. It passes after this change; on the parent commit it fails.
- **R19** (added), in odin README §Usage
  - Will read: Tests come first. A test that runs `ygg status`, `ygg approve`, `ygg pin` and each other old name of R1, `ygg runs rm <run-id>`, bare `ygg dashboard` and `ygg run rm <run-id> --yes`, and expects exit 2 with nothing removed and no server started, fails on the parent commit and passes after the change. The tests that pinned the old behaviour change with it: the alias tests in `internal/cli/aliases_test.go`, the `--yes` note tests in `internal/cli/runs_apply_test.go`, the `runs rm … --yes` calls in `internal/cli/runs_test.go` (they become `run rm … --apply`) and the dashboard delete tests. `GOWORK=off go test -race ./...` passes in odin.

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- Decisions applied: removal now and the docs/messages in the same change come from the proposal's 2026-12-22 decisions; bare `ygg dashboard` prints the group usage and exits 2 (q1, R3); `ygg runs rename` stays (q2, R2); B-538 is done, so external callers are moved (q3); the guard test against old names is in scope (q4, R18).
- R11 is not named in the proposal's change list but the removal needs it: `internal/graphserve/write.go` starts `ygg approve` / `ygg reject` (args `[verb, id, gate, ...]`) for the graph page's approve and reject buttons. Without moving it to `run approve` / `run reject`, answering a gate from the page fails with `unknown command`, which breaks the unchanged item that approval points work as today.
- Guarded paths: `internal/engine/gates.go` (R8) and `internal/gate/**` (R9) are in odin's `guardrails.yaml`; changing them stops the run for a person to approve. That is expected.
- R18 reads string literals only, so Go code comments are not checked; the proposal leaves comments to later steps. Changing old names in comments too is welcome but not required.
- Out of scope, found on the way: the umbrella's specs still name the old commands and `--yes`: v0 spec (§7.2, §7.3, §10.2-§10.4 and others, e.g. `ygg approve`, `ygg status --watch`, `ygg board`), `docs/2-engineering/specs/2026-12-20-run-cleaning.md` (`ygg runs rm … --yes`, exit 3 `needs --yes`), `2026-12-20-run-dashboard-workspaces.md` (`ygg workspace add`, bare `ygg dashboard [--port N]`, delete starts `ygg runs rm`), and the graph-editor specs (`as ygg review`, `as for ygg status`). They are not in odin's leaf and the proposal does not name them; a follow-up item should update them so the specs match odin.
- Gate files and other text already written into existing runs keep the old names; a person who follows them gets `unknown command` (proposal risk). This delta does not rewrite them.

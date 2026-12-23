---
title: "Remove the old ygg command names and their notice proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The ygg command line was regrouped, for example `ygg status` became `ygg view status` and `ygg approve` became `ygg run approve`. Odin still accepts every old name. It runs the same work and prints one line on standard error that names the new name and says the old name goes in the next release. On 2026-12-22 the operator decided the old names go now, not after a release. While both sets of names work, people and scripts keep using the old ones, and odin's own help, messages and docs still tell people to type commands that are meant to disappear. This change is backlog item B-539, together with odin's part of B-542.

## What changes

- The old top-level names `ygg starter`, `ygg pin`, `ygg deps`, `ygg resume`, `ygg approve`, `ygg reject`, `ygg retry`, `ygg review`, `ygg grade`, `ygg score`, `ygg record`, `ygg report`, `ygg status`, `ygg metrics`, `ygg board` and `ygg workspace` no longer run. Each one prints `ygg: unknown command "<name>"` with the usage text and exits 2, as any unknown command does today.
- `ygg runs rm` no longer runs. `ygg run rm` is the only way to remove runs. `ygg runs` itself stays, because `ygg runs rename` is not an old name (see q2).
- Bare `ygg dashboard`, with no subcommand or with a flag first, no longer starts the dashboard server. It refuses and exits 2, and `ygg dashboard serve` is the way to start the server. The exact refusal text is q1.
- `ygg run rm --yes` no longer works as an alias of `--apply`. The note `ygg: --yes is now --apply; --yes goes in the next release` is no longer printed. `--yes` is refused as an unknown flag of `run rm`, with exit 2.
- No old name prints the notice `"ygg <old>" is now "ygg <new>"; the old name goes in the next release` any more. The notice is gone.
- Every message, help line and hint that odin prints, writes into a file a person reads (such as a gate file's `## Decide` section) or shows in its web pages names the new command, for example `ygg run approve` instead of `ygg approve` and `ygg dashboard workspace add` instead of `ygg workspace add`.
- The run dashboard's delete button starts `ygg run rm … --apply` instead of `ygg runs rm … --yes`, and the shell command it shows when it cannot finish names `ygg run rm`.
- Odin's README, `docs/architecture.md`, `DESIGN.md` and `PRODUCT.md` name only the new commands. The README no longer says `--yes` is an alias of `--apply` for one release.

## What does not change

- Bare `ygg run --graph …`, with no `start`, still starts a run, exactly as `ygg run start --graph …` does.
- Every new name keeps its behaviour, flags, output and exit codes: the `run`, `view`, `library`, `project` and `dashboard` groups and their subcommands, `ygg init`, `ygg doctor`, `ygg graph`, `ygg models` and `ygg sandbox`.
- `ygg dashboard serve`, `url`, `rotate-key` and `workspace add|list|remove|reindex` work as they do today.
- `ygg runs rename <run-id> [<name>]` works as it does today.
- `--yes` keeps its meaning where it answers a prompt: `ygg init --yes` and `ygg models setup --yes`.
- `ygg run rm` keeps its plan-first behaviour: without `--apply` it prints the plan, changes nothing and exits 3; `--dry-run` changes nothing.
- The usage text that `ygg help` prints lists the same command tree as today; it already names only the new commands. The command-schema test of B-535 still passes against it.
- The exit codes 0 to 5 keep their meaning; an unknown command keeps exit 2.
- Hidden commands that are not old names, such as `ygg bridge` that the Harbor adapter starts, keep working.
- The approval points, their modes and what a gate accepts do not change; only the command names that the gate text shows to a person change.
- Dated records stay as written: the critique records under `.impeccable/records` and the recorded fixtures under `testdata/impeccable`.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- `ygg status`, `ygg approve` and `ygg pin` each print `unknown command` on standard error and exit 2.
- Each of the other old top-level names (`starter`, `deps`, `resume`, `reject`, `retry`, `review`, `grade`, `score`, `record`, `report`, `metrics`, `board`, `workspace`) prints `unknown command` and exits 2.
- `ygg runs rm <run-id>` exits 2 and removes nothing.
- Bare `ygg dashboard` exits 2 and starts no server.
- `ygg run rm <run-id> --yes` exits 2 and removes nothing, and `ygg run rm <run-id> --apply` removes the run as it does today.
- No command prints the text `the old name goes in the next release` or `--yes goes in the next release`.
- A search of odin's code, web pages, README, `docs/architecture.md`, `DESIGN.md` and `PRODUCT.md` finds no old command name in the text a person or an agent reads, outside the dated records.
- A gate file written for an approval point tells the person to run `ygg run approve` and `ygg run reject`, not `ygg approve` and `ygg reject`.
- The run dashboard's delete of a run removes it, through `ygg run rm … --apply`.
- `ygg run --graph <name>` with no `start` still starts a run.
- The command-schema test of B-535 passes.
- A test written first fails while the old names still run, and passes after the change; odin's full test suite passes.

## Risks

- Callers outside odin break: the company umbrella's scripts and skills, and the bench's Harbor adapter, call old names. B-538 must be done and the umbrella's pin moved first, as the item says. The copy here does not show the company umbrella, so this proposal cannot confirm B-538 is done.
- Some messages that name old commands are in paths that odin's `guardrails.yaml` guards: `internal/engine/gates.go` (the `## Decide` and screen-review text of a gate file) and `internal/gate/**` (the UI review page and its decisions-file hints, including the command the page shows as `ygg approve` or `ygg reject`). Changing them stops the run for a person to approve.
- Tests pin the old behaviour and must change with it: the alias tests in `aliases_test.go`, the `--yes` note tests in `runs_apply_test.go`, the many `runs rm … --yes` calls in `runs_test.go`, the dashboard delete tests that expect `runs rm … --yes`, and the docs test that asks `docs/architecture.md` to mention `ygg grade`, `ygg deps bump`, `ygg metrics`, `ygg board`, `ygg report`, `ygg retry` and `ygg starter`.
- The run dashboard's delete button starts `ygg runs rm … --yes` today. If the command it starts is not moved in the same change, deleting a run from the dashboard fails.
- Gate files and other text already written into existing runs still name old commands. A person who follows them gets `unknown command`.
- A missed message keeps telling people to type a command that no longer exists; there are more than a hundred occurrences across odin's packages.

## Decisions

- **Decided 2026-12-22:** Remove every old command name, the notice that names the new one, and `run rm --yes` now, rather than after a release.
  The operator decided on 2026-12-22 that the old names go immediately; backlog item B-539 records it, and the amended line of the accepted change ygg-commands-from-scripts says the same.
- **Decided 2026-12-22:** Replace the old names in odin's own help, messages, web pages, README, `docs/architecture.md`, `DESIGN.md`, `PRODUCT.md` and tests in the same change.
  B-542 says odin's part goes with B-539, since the notice and the messages go in one change; otherwise odin's messages would name commands that no longer exist.
- **Decided 2026-12-22:** Bare `ygg run --graph …` keeps starting a run.
  B-539 and the accepted change ygg-commands-from-scripts both say so.
- **Decided 2026-12-22:** Leave dated records under `.impeccable/records` and recorded fixtures as written.
  B-542 says dated records and plans are history and stay.

## Open questions

- **q1:** Bare `ygg dashboard` is listed as an old name, but `dashboard` is also a current group, so it cannot answer `unknown command`. Should it print the dashboard group's help and exit 2, as `ygg view` with no subcommand does, or print a message that names `ygg dashboard serve`? A message that names the new command is close to the notice this change removes.
  (Who can answer: The operator.)
- **q2:** `ygg runs rename` stays under the old group word `runs`, and `ygg help` does not show it. Should it stay as it is, as this proposal assumes, or move under `ygg run` in a later item? Moving it is not part of B-539.
  (Who can answer: The operator.)
- **q3:** Is B-538 done, and has the company umbrella's pin moved to callers that use only the new names? The item says the change needs both, and the copy does not show the company umbrella.
  (Who can answer: The operator, or whoever opened the umbrella's B-538 pull request.)
- **q4:** Should a test also check that no odin message names an old command, so that none comes back, as B-538 adds for the scripts? The item asks only that no message names one.
  (Who can answer: The operator.)

## Notes

- Read in the copy: `internal/cli/cli.go` holds the table of commands with the old entries, the table `oldNames` (18 entries, including `runs rm` and bare `dashboard`) and the notice. `internal/cli/runs.go` prints the `--yes` note. The usage text already lists only the new names.
- `ygg runs rename` is not in `oldNames`; the alias tests treat it as a new name. So `ygg runs` stays in the table of commands, and only its `rm` subcommand goes.
- Old names also appear in odin packages outside `internal/cli`: `internal/engine`, `internal/gate/uireview`, `internal/graphserve` and its pages, `internal/run`, `internal/runclean`, `internal/metrics`, `internal/workspace` (including the example factory.yaml comment) and others. Many are code comments. Whether comments change too is for the later steps; B-542 names messages, help, docs and tests.
- The company umbrella and its scripts are not in the copy. The yggdrasil repo's `scripts/` in the copy has no calls to old names.
- Found on the way, not part of this change: none.

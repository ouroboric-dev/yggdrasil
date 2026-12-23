---
title: "Odin gets ygg backlog delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in Odin internal/cli usage text (ygg help)
  - Will read: `ygg help` (the usage text of package `internal/cli`) gains five lines, after the `ygg view` lines and in this order:
    ` ygg backlog    list   [--stage <stage>]... [--json] [--project <dir>] [--config <factory.yaml>] `
    ` ygg backlog    get    <key> [--json] [--project <dir>] [--config <factory.yaml>] `
    ` ygg backlog    add    --title <title> [--body-file <file>] [--project <dir>] [--config <factory.yaml>] `
    ` ygg backlog    update <key> [--title <title>] [--body-file <file>] [--state <state> | --stage <stage>] [--comment <text>] [--project <dir>] [--config <factory.yaml>] `
    ` ygg backlog    delete <key> [--yes] [--project <dir>] [--config <factory.yaml>] `
    Every line and alias already in `ygg help` stays, with the same flags. `ygg backlog` with no subcommand, or with another word, prints the usage and exits 2.
- **R2** (added), in Odin internal/cli/testdata/command-schema.txt
  - Will read: `internal/cli/testdata/command-schema.txt` gains exactly five lines, each once: `backlog list`, `backlog get`, `backlog add`, `backlog update` and `backlog delete`. No other line of the file changes. The command-tree test (`internal/cli/command_schema_test.go`) passes with them.
- **R3** (added), in Odin README.md, command tree
  - Will read: The command tree of Odin's `README.md` shows the five `ygg backlog` usage lines of R1 (without the two leading spaces), so `TestTheReadmeShowsTheCommandTree` and `TestTheDocsNameEveryCommand` pass. A paragraph of the README says that `ygg backlog` works on the items of the project's tracker through the adapter program that factory.yaml names, and that it is not `ygg view board`.
- **R4** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: Every `ygg backlog` command takes `--project <dir>` (default `.`) and `--config <factory.yaml>` (default `factory.yaml`), as other `ygg` commands do. A `--body-file` of `-` reads the body from standard input; any other value is a file path, and a file that cannot be read exits 2 with a message that names the path. Exit codes: 0 done; 1 the adapter failed (an error answer, a timeout, an answer that is missing or does not parse, or an item `get` cannot place in a stage); 2 refused or bad usage. A refusal sends nothing of the refused operation to the adapter.
- **R5** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog` reads the `tracker` block of `<project>/umbrella.yaml` through Gungnir's schema at Odin's pinned commit: `type`, `stages` (the stage map) and `moves`. A project whose umbrella.yaml has no `tracker` block exits 2 before any adapter runs, with a message that contains `has no tracker block in umbrella.yaml`. Odin does not widen or relax the Gungnir schemas of umbrella.yaml and factory.yaml, and the Gungnir pin in `go.mod` does not move.
- **R6** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog` resolves the absolute paths of `--config` and `--project`, following symbolic links. When the factory.yaml lies inside the project folder (in the folder itself or in any folder below it), the command exits 2 before any adapter runs. The message names the file, says that a run could change a factory.yaml inside the project, and says it must lie outside the project.
- **R7** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog` finds the project's entry in the `trackers` list of factory.yaml (Gungnir's `schema.FactoryTracker`). When the project has a git remote `origin`, an entry matches when its `project` equals the remote's URL after both drop the scheme (`https://`, `ssh://`, `git://`), the user part (`git@`, `user@`), a trailing `.git` and a trailing `/`, and after the `host:path` form becomes `host/path`. So `git@github.com:acme/shop.git`, `https://github.com/acme/shop.git` and `ssh://git@github.com/acme/shop` all match the entry `project: github.com/acme/shop`. When the project has no `origin`, an entry matches when its `project` equals the project folder's absolute, cleaned path, such as `/home/ana/shop`.
- **R8** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: A project with a `tracker` block and no matching `trackers` entry (also when factory.yaml has no `trackers` list) exits 2 before any adapter runs. The message says that no entry of `trackers` in the factory.yaml matches the project, and shows the entry to add as YAML, with the project's own match key (R7) filled in, for example:

    ```yaml
    trackers:
      - project: github.com/acme/shop
        kind: command
        command: <adapter program>
        scope: <board, repository or path>
        token_env: <variable that holds the credential>
    ```

- **R9** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg` runs the entry's `command` once for each request, as a program with no arguments and without a shell, in the project folder. It writes one JSON request (Gungnir's `TrackerRequest`, `version` 1) to the program's standard input and closes it, and reads one JSON answer (Gungnir's `TrackerAnswer`) from its standard output. Every request carries `target` with the entry's `scope` and `url` (each left out when the entry has none). No request carries the credential or the name of its variable. `ygg` does not print the adapter's standard error.
- **R10** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: The adapter's environment holds only these variables, each only when it is set in `ygg`'s own environment: `PATH`, `HOME`, `TMPDIR`, `LANG`, `LANGUAGE` and every `LC_*` variable. When the entry names `token_env`, the environment also holds `YGG_TRACKER_TOKEN` (Gungnir's `TrackerTokenEnv`) set to the value of the variable that `token_env` names. It never holds that variable under its own name, nor any other variable of `ygg`'s environment. When the entry names a `token_env` that is not set in `ygg`'s environment, the command exits 2, no adapter runs, and the message names the variable (never a value). When the entry names no `token_env`, the adapter gets no `YGG_TRACKER_TOKEN`.
- **R11** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg` stops an adapter that has not exited 60 seconds after it started, and the command exits 1 with a message that names the adapter program and contains `timed out after 60s`. The limit is fixed: factory.yaml has no setting for it, and no flag sets it. Odin's own tests may shorten it through a package-level value.
- **R12** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: An adapter that exits without an answer, whose standard output is not one JSON `TrackerAnswer`, or whose answer has another `op` than the request or a `version` other than 1, makes the command exit 1. The message names the adapter program and the operation and says the answer is missing or does not parse. An item in an answer that fails Gungnir's `TrackerWireItem.Check` is a failure of the same kind.
- **R13** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: When an answer carries `error`, the command exits 1 and prints to standard error `the tracker answered <kind>: <message>`, where `<kind>` is one of Gungnir's nine error kinds: `not_found`, `credential_refused`, `rate_limited`, `unreachable`, `unsupported`, `moved`, `unknown_state`, `transition_refused`, `invalid`. For `moved` the line adds the state the item is in now; for `unknown_state` it adds the states the adapter listed, when it listed any. An `unsupported` answer to a request `ygg` did send is shown this way too.
- **R14** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: No text that `ygg backlog` prints holds the credential: when an adapter's answer holds the value of `YGG_TRACKER_TOKEN`, `ygg` prints `[REDACTED]` in its place. `ygg backlog` writes no file: nothing to the project, to `.factory/` or to a run folder.
- **R15** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: Before any other request, every `ygg backlog` command that runs the adapter sends `describe`. When the answer's `tracker` differs from the `type` of the project's `tracker` block, the command exits 2, sends no other request, and the message names both types.
- **R16** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog list` sends `list` with `states` set to every state that the stage map lists for the stages shown. With no `--stage` those stages are `triage`, `ready`, `active` and `review` (every stage but `done` and `dropped`). With one or more `--stage <stage>` they are the named stages only, each one of `triage`, `ready`, `active`, `review`, `done`, `dropped`; another word exits 2 and the message names the six stages. `ygg` gives each item its stage with the stage map (Gungnir's `TrackerStages.Apply`) and shows only the items of the stages shown: `list --stage done` shows only items in `done`. Without `--json` it prints one line per item: key, stage, state and title. With `--json` it prints a JSON array of items, each the wire item's fields plus `stage` (Gungnir's `TrackerItem`), and `[]` when there are none.
- **R17** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog list` leaves out an item whose state the stage map does not name, and never shows it as `ready` or as any other stage. When it left out one or more, it prints `left out <n> items whose state the stage map does not name` to standard error and still exits 0.
- **R18** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog get <key>` sends `get` with `key` and prints the item with its stage from the stage map. Without `--json` it prints the key, title, stage, state, and the URL when the item has one, then a blank line and the body. With `--json` it prints one JSON object, the wire item's fields plus `stage`. When the stage map does not name the item's state, `get` exits 1 with a message that names the key and the state, and prints no item.
- **R19** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog add --title <title> [--body-file <file>]` sends `add` with `title`, `body` (the file's text, or `""` with no `--body-file`), `state` set to the first state that the stage map lists for `triage`, and an `id` that is new for each command. It prints the key of the answer's item, alone on one line. A missing or empty `--title` exits 2. A stage map that lists no state for `triage` exits 2 and sends no `add`.
- **R20** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog update <key>` sends one `update` with `key` and only what the person names: `title` from `--title`, `body` from `--body-file`, `state`, and `comment` from `--comment` with an `id` that is new for each command. `--state <state>` sends the tracker's own word as given. `--stage <stage>` sends the first state that the stage map lists for that stage; a stage that is not one of the six, or that the map lists no state for, exits 2. The request never carries `expected`, and the project's `moves` setting does not limit it: `update <key> --stage ready` sends the first state of `ready` also when `moves` is false or absent. On success it prints `updated <key>`.
- **R21** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog update` with both `--state` and `--stage` exits 2, runs no adapter, and the message says the two flags exclude each other. `update` with none of `--title`, `--body-file`, `--state`, `--stage` and `--comment` exits 2 and runs no adapter.
- **R22** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: From the `describe` answer of R15, `ygg` sends nothing of a request that the adapter says it cannot do, exits 2, and names the missing ability: `add` when `can.add` is false; `delete` when `can.delete` is false; an `update` with `--comment` when `can.comment` is false, with `--title` or `--body-file` when `can.edit` is false, and with `--state` or `--stage` when `can.state` is false. A `describe` answer with no `can` counts as all false. The message reads `the adapter cannot <ability> (describe says can.<ability> is false)`.
- **R23** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog delete <key>` without `--yes` asks before it runs any adapter. When standard input is a terminal, it prints ` delete <key> from the tracker? type yes to confirm: ` and deletes only when the line read is `yes`; any other answer, or the end of input, prints `not deleted`, runs no adapter and exits 2. When standard input is not a terminal, it asks nothing, runs no adapter, exits 2, and the message says to give `--yes`.
- **R24** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: `ygg backlog delete <key> --yes` asks no question and sends `delete` with `key` (after `describe`). On success it prints `deleted <key>`. `ygg` never sends `delete` on its own: only this command sends it.
- **R25** (added), in Odin docs/architecture.md §Responsibilities (ygg backlog)
  - Will read: Adding `ygg backlog` changes nothing else. `ygg view board` and package `internal/tracker` (the local tracker of spec §10.4), `ygg run` and its subcommands, and every other command behave as today, also for a project with no `tracker` block and a factory.yaml with no `trackers` list. No agent or sandbox gets a tracker credential. No path that Odin's `guardrails.yaml` guards changes, and Odin's `go.mod` gains no module.
- **R26** (added), in Odin docs/architecture.md §Responsibilities
  - Will read: `docs/architecture.md` gains a paragraph on `ygg backlog`. It lists the five commands. It says the tracker config comes from two places: the `tracker` block of the project's umbrella.yaml (type, stage map, `moves`) and the operator's `trackers` entry in factory.yaml (matched by `origin` or by the folder; `command`, `scope`, `url`, `token_env`). It says `ygg` runs the adapter once for each request with a 60-second limit, in an environment of `PATH`, `HOME`, `TMPDIR`, the locale variables and `YGG_TRACKER_TOKEN`, and refuses a factory.yaml inside the project. It says `ygg backlog` is not `ygg view board`, which shows a run's own tasks. The paragraph contains `ygg backlog`, `YGG_TRACKER_TOKEN` and `trackers`, and Odin's docs tests pass.
- **R27** (added), in Odin internal/cli tests
  - Will read: The tests of `ygg backlog` are written first and fail on the parent commit because `ygg backlog` does not exist. They use a fake adapter program that records each request and its environment, and a project whose umbrella.yaml has a `tracker` block. They cover R4 to R24, among them: each of the five commands sends the matching request and prints the answer; every request carries `target` and no credential; the environment holds `YGG_TRACKER_TOKEN` and not the operator's variable or any other credential; matching by `origin` in the ssh and https forms and by folder; each of the nine error kinds; and the timeout. Every top-level test in `internal/cli` calls `t.Parallel()` first or has a `// serial: <why>` line. Odin's tests, `go vet` and the guardrail check pass.

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- Decisions cited: q1 (60 s, fixed, no factory.yaml setting) in R11 and R26; q2 (origin compared without scheme, user part and .git; absolute folder path without origin) in R7; q3 (the small environment; a token_env that is not set is an error) in R10; q4 (describe's tracker type checked first) in R15; q5 (list leaves out and counts, get refuses, never ready) in R17 and R18; q6 (delete without --yes off a terminal refuses and names --yes) in R23; q7 (describe abilities checked before sending; an unsupported answer still shown) in R22 and R13. The proposal's decisions of 2026-12-23 (stay in engine/odin; the five commands of design §5.5; YGG_TRACKER_TOKEN; origin/folder match and refusing a factory.yaml inside the project; update sends no expected state) underlie R1, R4 to R10 and R20.
- Where: the leaf has no spec of its own; its docs/architecture.md is the page that describes Odin's behaviour, so the behaviour requirements are placed there. The umbrella v0 spec changes of design §6 (§2.2, §10.4, §15.1, §15.2) are outside this leaf and not made here, as the proposal says.
- R3 (README) is not among the proposal's listed changes, but Odin's docs tests (TestTheDocsNameEveryCommand, TestTheReadmeShowsTheCommandTree in internal/cli/docs_test.go) fail without it. The proposal's success needs Odin's tests to pass, and its risks name this.
- Choices the proposal left open and this delta settles, for the approver to see: the exit codes (0 done, 1 adapter failure, 2 refusal), the printed formats of list, get, add, update and delete, that `describe` goes before every other request (q4 and q7 need it), that the adapter runs in the project folder with no arguments and no shell, that its standard error is not printed (so a credential an adapter writes there cannot leak), that `update` with nothing to change is refused, and that `ssh://`/`git://` schemes and a trailing `/` are dropped too when matching origin (q2 in its spirit).
- realm_rules: engine/odin is an engine leaf, built in none of the listed product realms (helheim-go, midgard-react, nidavellir-go). Its own AGENTS.md applies (interfaces live in Gungnir; t.Parallel in internal/cli tests), and no requirement contradicts it. Every Gungnir type used (TrackerRequest, TrackerAnswer, TrackerCan, TrackerStages, schema.FactoryTracker, schema.UmbrellaTracker, TrackerTokenEnv) exists at the pinned commit 45b0a0e.

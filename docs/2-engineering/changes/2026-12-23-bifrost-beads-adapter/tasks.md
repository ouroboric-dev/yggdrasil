---
title: "bifrost-beads: a tracker adapter for beads tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## bifrost-beads-adapter-T001: bifrost-beads program answers describe and refuses bad requests

- **Acceptance criteria:**
  - [ ] `go build ./trackers/beads/cmd/bifrost-beads` succeeds, and a describe request on standard input answers versions `[1],` tracker `beads`, public `unknown`, can with comment, edit, state, add and delete all true, and fields exactly `` [`parent`, `depends_on`, `priority`, `labels`], `` with exit 0.
  - [ ] Input that is not one JSON object writes one line starting `bifrost-beads:` on standard error, nothing on standard output, and exits 1.
  - [ ] A request with version other than 1, or an op outside describe, get, list, add, update, delete, answers the error kind `invalid` with exit 0.
  - [ ] get, list, add, update and delete with no target or an empty target.scope answer `invalid` with the message `the request has no target.scope`, and run no bd (a test with a bd on PATH that fails when run proves it).
- **Named test:** trackers/beads/cmd/bifrost-beads/main_test.go TestDescribe
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** nothing

### What the plan says

Create the package `beads` in trackers/beads/ and the program bifrost-beads.

New files:

- trackers/beads/beads.go (package beads): `func Handle(req gungnir.TrackerRequest) gungnir.TrackerAnswer` and `func Encode(ans gungnir.TrackerAnswer) ([]byte, error)`. Use the types of github.com/ouroboric-dev/gungnir (TrackerRequest, TrackerAnswer, TrackerCan, TrackerError, the `TrackerOp*` and `TrackerError*` constants, TrackerProtocolVersion). Mirror the shape of trackers/backlog/backlog.go `Handle`, `refuse` and `Encode`, but do not import or change trackers/backlog.
- trackers/beads/cmd/bifrost-beads/main.go: `main` calls `run(os.Stdin, os.Stdout, os.Stderr)` and exits with its code. Model it on trackers/backlog/cmd/bifrost-backlog/main.go: read at most 16 MiB, refuse input that is empty, not a JSON object, or followed by a second value; then write `Encode(Handle(req))` and a newline. Every message on standard error is one line starting ` bifrost-beads: `.
- trackers/beads/cmd/bifrost-beads/main_test.go: tests that call `run` with byte buffers.
- trackers/beads/beads_test.go: tests of Handle.

Behaviour of Handle:

- Every answer has version 1 and the request's op.
- version not 1: error `invalid`, message `the request has version <n>; this adapter speaks version 1`.
- op not one of describe, get, list, add, update, delete: error `invalid`, message `the op <op> is not known`.
- describe: versions `[1],` tracker `beads`, public `unknown`, can {comment, edit, state, add, delete all true}, fields `["parent", "depends_on", "priority", "labels"]` in that order. describe needs no target and runs no program.
- get, list, add, update, delete: when target is nil or target.scope is empty, error `invalid` with message `the request has no target.scope`, and no program runs. Otherwise, in this task, answer error `unsupported` with message `<op> is not built yet`; later tasks replace this.

Tests to write first: TestDescribe (the exact describe answer through `run`), a test of non-JSON input (exit 1, one stderr line with prefix `bifrost-beads:`), table tests of the `invalid` answers. For the no-scope test, write into t.TempDir() an executable file named `bd` that is a shell script creating a marker file, set PATH to that folder with t.Setenv, send each op without scope, and check the marker file does not exist.

The adapter never writes the value of YGG_TRACKER_TOKEN in any answer or message.

## bifrost-beads-adapter-T002: get reads one issue through bd, pinned to the scope's database

- **Acceptance criteria:**
  - [ ] get of a seeded key answers the item: ref and key are the bd id, title, body from description, state the bd status word unchanged, priority `P<n>`, labels, parent and depends_on from the dependencies; url, type and approved are empty.
  - [ ] Every bd call runs with its working folder equal to target.scope and `BEADS_DIR=<scope>/.beads`, with no BEADS_DB, even when the adapter's own environment sets BEADS_DB and BEADS_DIR to another seeded database; that other database is never read.
  - [ ] A scope folder without a database, inside a folder that has one, answers `unreachable` and never reads the parent's database.
  - [ ] get of a key bd does not hold answers `not_found`; no bd on PATH answers `unreachable` with a message saying `bd` was not found; bd output that does not parse answers `unreachable`, never a panic or a partial item.
  - [ ] bd never receives YGG_TRACKER_TOKEN, and the token appears in no answer.
- **Named test:** trackers/beads/get_test.go TestGetPinsScopeDatabase
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-beads-adapter-T001

### What the plan says

Build the bd runner, the issue parser, the fake bd, and the get operation.

New file trackers/beads/bd.go: `func runBD(scope string, args ...string) ([]byte, *bdFailure)`.

- Find `bd` with exec.LookPath("bd"). When it is missing, fail with kind unreachable, message `bd was not found on PATH`.
- Run it with exec.CommandContext and an argument list, never a shell. Working folder (cmd.Dir) is the scope. Standard input is empty (cmd.Stdin nil).
- Environment: os.Environ() without every variable whose name starts with `BEADS_` or `BD_`, and without YGG_TRACKER_TOKEN; then add `BEADS_DIR=<scope>/.beads`. Never pass --db, never run `bd init`, `bd migrate` or any upgrade.
- A limit of 30 seconds per call; on timeout, unreachable `bd did not answer within 30s`. Read at most 64 MiB of standard output; more is unreachable `bd answered more than 64 MiB`.
- On a non-zero exit, keep bd's standard error as one line (line breaks become spaces, at most 500 bytes), with the value of YGG_TRACKER_TOKEN, when set and not empty, replaced by `[redacted]`.
- `bdFailure` holds the message; a helper `classify(f *bdFailure, hasKey bool) gungnir.TrackerErrorKind` answers not_found when hasKey and the message holds `not found` or `no issue found` (any case), else unreachable.

New file trackers/beads/issue.go: `type bdIssue struct` with json fields id, title, description, status, priority (*int), labels ([]string), parent (string), dependencies ([]{issue_id, depends_on_id, type}), external_ref (string). `func parseIssues(out []byte) ([]bdIssue, error)` accepts a JSON array of issues or one issue object. `func (b bdIssue) wire() (gungnir.TrackerWireItem, error)`: ref and key = id, title, body = description, state = status exactly, priority = `P` + number when present, labels, depends_on = depends_on_id of each dependency of type `blocks`, parent = the `parent` field or else the depends_on_id of the dependency of type `parent-child`. Leave url, type, approved empty. Return an error when the result fails gungnir's `TrackerWireItem.Check()`; never answer such an item.

get in beads.go: `bd --json show <key>`. Exactly one issue whose id is the key: answer it in item. A failure: classify(…, true). Output that does not parse, or holds no issue or another id: unreachable `bd show answered output this adapter cannot read`.

New fake bd, trackers/beads/internal/fakebd/main.go (package main, standard library only). Its database is `$BEADS_DIR/fakebd.json`; when BEADS_DIR is unset it looks for `.beads/fakebd.json` in the working folder and then each parent folder, as bd does; when BEADS_DB is set it uses that file. No database found: stderr `Error: no beads database found`, exit 1. The database JSON: {"next": int, "custom_statuses": `[string],` "refuse_status": bool, "refuse_comments": bool, "issues": `[{"id", "title", "description", "status", "priority", "labels", "dependencies", "external_ref", "comments": [{"id": int, "text": string}]}]}.` Each call appends one JSON line {"dir", "beads_dir", "beads_db", "has_token" (YGG_TRACKER_TOKEN set), "args"} to `fakebd-calls.jsonl` beside the database it used. It needs the global flag `--json` before the command, else stderr `fakebd: only --json is supported`, exit 2. Any command it does not know (init, migrate and others): stderr `fakebd: unknown command <name>`, exit 2. In this task it knows `show <id>`: prints a JSON array of the one issue (without comments), or stderr `Error: no issue found matching "<id>"`, exit 1. For tests of bad output: when the shown issue's title is `fakebd-garbage`, show prints `{not json` and exits 0.

New file trackers/beads/fakebd_test.go: helpers `fakeBD(t) string` (go build -o <t.TempDir()>/bd ./internal/fakebd, returns the folder), `seedDB(t, scope string, db fakeDB)`, `readDB(t, scope string) fakeDB`, `readCalls(t, scope string) []fakeCall`. Unit tests set PATH to the fake's folder with t.Setenv.

Tests to write first in trackers/beads/get_test.go: TestGetPinsScopeDatabase (two seeded databases A and B; t.Setenv BEADS_DIR and BEADS_DB to B's; get in scope A answers A's issue; A's call log shows dir = A, beads_dir = A/.beads, empty beads_db, has_token false; B's log is empty), a test with scope = A/sub (no database) answering unreachable, not_found, no bd on PATH (PATH set to an empty folder), garbage output, and the fields mapping (priority 1 gives `P1`, one `blocks` and one `parent-child` dependency). Set YGG_TRACKER_TOKEN to `not-a-real-token-1234` in these tests and check no answer holds it.

## bifrost-beads-adapter-T003: list answers every issue in the asked states, with bd's limit lifted

- **Acceptance criteria:**
  - [ ] With 60 open issues seeded, list with states `` [`open`] `` answers all 60, each once; the fake bd answers at most 50 when the call does not lift the limit, so the test fails without `--limit 0`.
  - [ ] list with empty states answers every issue, closed ones included; list with states `` [`closed`, `review`] `` answers only issues in those two statuses.
  - [ ] Every `bd list` call carries `--limit 0` and `--all` (checked in the fake's call log).
  - [ ] A bd failure answers `unreachable` with bd's message on one line; output that does not parse answers `unreachable` and no items.
- **Named test:** trackers/beads/list_test.go TestListLiftsLimit
- **Layer:** integrations/bifrost
- **Size:** S
- **Depends on:** bifrost-beads-adapter-T002

### What the plan says

Add list to trackers/beads/beads.go, using `runBD`, `parseIssues` and `bdIssue.wire` of trackers/beads/bd.go and trackers/beads/issue.go.

list runs `bd --json list --all --limit 0` in the scope. It answers in items every issue whose status is one of the request's states, or every issue when states is empty, in bd's order. items is an empty array, not absent, when none match. It never answers a partial list: when any issue fails to parse or fails `wire()`, answer unreachable `bd list answered output this adapter cannot read` and no items. A bd failure: classify(…, false), so unreachable.

Extend the fake bd, trackers/beads/internal/fakebd/main.go, with `list`: flags `--all` (without it, issues with status `closed` are left out) and `--limit N` (0 means no limit; without the flag the limit is 50, as bd's default list.limit). It prints a JSON array of the issues in database order, without comments.

Tests to write first in trackers/beads/list_test.go: TestListLiftsLimit (60 open issues, all answered), the states filter, empty states including a closed issue, and the call log showing `--limit 0` and `--all` on every list call.

## bifrost-beads-adapter-T004: add creates one bd issue per request id

- **Acceptance criteria:**
  - [ ] add with title, body and state `in_progress` makes one issue with that title, description and status, and answers it as item.
  - [ ] The same add sent twice with the same request id makes one issue, and both answers carry the same key.
  - [ ] A body with tabs, CR LF, control bytes and a leading `-` comes back byte for byte from get.
  - [ ] add with a status bd does not have answers `unknown_state` and leaves no issue; a bd failure answers `unreachable`.
- **Named test:** trackers/beads/add_test.go TestAddOnce
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-beads-adapter-T003

### What the plan says

Add add to trackers/beads/beads.go, using `runBD`, `parseIssues` and `wire` of trackers/beads/bd.go and trackers/beads/issue.go.

Request checks: an empty title, or a title with a NUL, line feed or carriage return, answers `invalid` (`the title is empty or holds a line break`). An empty request id answers `invalid` (`add needs an id`). A body or title holding a NUL answers `invalid`.

Steps:

1. Run `bd --json list --all --limit 0`. When an issue has external_ref `ygg-add:<id>`, answer that issue as item and stop.
2. Run `bd --json create --title=<title> --description=<body> --external-ref=ygg-add:<id>`. Always use the `--flag=value` form, so a value that starts with `-` is never read as a flag. The output is the new issue (an object or a one-element array).
3. When the request has a state and the new issue's status differs, run `bd --json update <id> --status=<state>`. When that fails with a message holding `invalid status` or `unknown status` (any case), run `bd --json delete <id> --force` and answer `unknown_state` with message `bd has no status <state>`.
4. Run `bd --json show <id>` and answer that issue as item.

A bd failure at any step answers unreachable with bd's message. Output that does not parse answers unreachable.

Extend the fake bd, trackers/beads/internal/fakebd/main.go: `create` with `--title=`, `--description=`, `--external-ref=` makes issue `bd-<next>` with status `open` and priority 2, raises next, and prints it as a JSON object. `update <id> --status=<s>`: when s is not one of open, in_progress, blocked, deferred, closed or the database's custom_statuses, stderr `Error: invalid status "<s>"`, exit 1; an unknown id gives `Error: no issue found matching "<id>"`, exit 1. `delete <id> --force` removes the issue; without --force it prints a preview and changes nothing.

Tests to write first in trackers/beads/add_test.go: TestAddOnce (two adds with one id: one issue, same key), the state and body round trip through get (body `x\tab\r\n\x01\x1b\n-` and a title starting with `-`), and the unknown status case leaving the database without the issue.

## bifrost-beads-adapter-T005: update changes title, body and status, and adds a comment once

- **Acceptance criteria:**
  - [ ] update with title, body and state changes exactly those through one `bd update` call and answers only version and op.
  - [ ] update with expected `open` on an issue that is `in_progress` changes nothing and answers `moved` with state `in_progress`.
  - [ ] An unknown status answers `unknown_state`; a status bd refuses (the fake's refuse_status) answers `transition_refused`; in both the issue keeps its status.
  - [ ] A comment sent twice with the same id leaves one comment; an unknown key answers `not_found`.
- **Named test:** trackers/beads/update_test.go TestUpdateCommentOnce
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-beads-adapter-T004

### What the plan says

Add update to trackers/beads/beads.go, using `runBD`, `classify`, `parseIssues` of trackers/beads/bd.go and trackers/beads/issue.go.

Request checks: a title with a NUL, line feed or carriage return answers `invalid`. A comment without an id answers `invalid` (`a comment needs an id`). A comment or body with a NUL answers `invalid`.

Steps:

1. `bd --json show <key>`. Failure: classify(…, true) (not_found or unreachable).
2. When expected is set and the issue's status differs, answer `moved` with state = the status now, message `<key> is <status>, not <expected>`, and change nothing.
3. When title, body or state is given, run one `bd --json update <key>` with `--title=<title>`, `--description=<body>` (body is a pointer: an empty string is written), `--status=<state>`, only the given ones. On failure with state given: a message holding `invalid status` or `unknown status` (any case) answers `unknown_state` (`bd has no status <state>`); any other message, when `bd --json show <key>` still succeeds, answers `transition_refused` with bd's message; else unreachable.
4. When comment is given, run `bd --json comments <key>`; when a comment's text ends with the line `<!-- ygg-comment-id: <id> -->`, add nothing. Else run `bd --json comments add <key> <comment>\n<!-- ygg-comment-id: <id> -->`. Failure answers unreachable.
5. Answer only version and op. update changes nothing else: no labels, priority, parent or dependencies.

Extend the fake bd, trackers/beads/internal/fakebd/main.go: `update <id>` takes `--title=`, `--description=` and `--status=` together and changes all or nothing; when the database's refuse_status is true, a status change fails with `Error: status change refused by workflow rule`, exit 1. `comments <id>` prints the comments as a JSON array of {id, text}; `comments add <id> <text>` appends one, and fails with `Error: database is read-only`, exit 1, when refuse_comments is true. Unknown ids answer `Error: no issue found matching "<id>"`, exit 1.

Tests to write first in trackers/beads/update_test.go: TestUpdateCommentOnce, edit of title and body (and an empty body), moved, unknown_state and transition_refused leaving the status, not_found, and a check that the update answer holds no item.

## bifrost-beads-adapter-T006: delete removes an issue, and the conformance suite passes

- **Acceptance criteria:**
  - [ ] delete of a seeded key runs `bd delete <key> --force` with empty standard input, answers only version and op, and a following get answers `not_found`; delete of an unknown key answers `not_found`.
  - [ ] TestConformance builds bifrost-beads into a temporary folder and runs trackertest.Run against it with the fake bd first on PATH, and fails when any case is reported failed.
  - [ ] credential_refused and rate_limited are reported skipped (Fault returns trackertest.ErrUnsupported); every other case passes, abilities included.
  - [ ] The case credential-not-in-output passes with the token `not-a-real-token-1234`, and `go test ./...` passes with no real bd on PATH.
- **Named test:** trackers/beads/conformance_test.go TestConformance
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-beads-adapter-T005

### What the plan says

Add delete to trackers/beads/beads.go, and the conformance test.

delete runs `bd --json delete <key> --force` through `runBD` (standard input stays empty; the adapter never waits for a confirmation). It answers only version and op. Failure: classify(…, true), so a key bd does not hold answers not_found. The fake bd already removes the issue with --force (trackers/beads/internal/fakebd/main.go); make it answer `Error: no issue found matching "<id>"`, exit 1, for an unknown id.

New file trackers/beads/conformance_test.go, modelled on trackers/backlog/conformance_test.go (do not change that file). `beadsSetup` implements trackertest.Setup:

- Seed: a new temporary scope folder with `.beads/fakebd.json`; custom_statuses `["review", "dropped"];` stages map to statuses triage `open`, ready `open`, active `in_progress`, review `review`, done `closed`, dropped `dropped` (an example name of a custom status). Keys are bd-1, bd-2 and on. When ManyPages is true, add 120 filler issues in the first item's status. Missing is `bd-999`; Target is {Scope: folder}; Token is `not-a-real-token-1234`.
- Inspect: read the last seeded database; answer State, Title, Body and Comments, each comment without its last line `<!-- ygg-comment-id: … -->` and the line feed before it; an absent key is an error.
- Fault: unreachable answers a FaultPlan whose Target scope is a new empty temporary folder (no database); write_refused sets refuse_comments; transition_refused sets refuse_status; rate_limited and credential_refused return trackertest.ErrUnsupported.
- Cleanup removes every folder it made.

TestConformance builds `./cmd/bifrost-beads` with `go build -buildvcs=false -o <t.TempDir()>/bifrost-beads`, builds the fake bd with `fakeBD(t)`, and calls trackertest.Run with Config{Program, Env: `["PATH=<fake folder>"],` Setup}. It fails with t.Fatalf when rep.Failed() is not empty. Also check that `rate_limited` and `credential_refused` are reported Skipped, never Passed.

Tests to write first: TestConformance, and in trackers/beads/delete_test.go a test of delete then get answering not_found, the `--force` flag in the call log, and not_found for an unknown key.

## bifrost-beads-adapter-T007: docs/architecture.md documents bifrost-beads

- **Acceptance criteria:**
  - [ ] docs/architecture.md has a section `## bifrost-beads` after `## bifrost-backlog`, and its front matter keeps title, status and date.
  - [ ] The Responsibilities bullet names both bifrost-backlog in trackers/backlog/ and bifrost-beads in trackers/beads/.
  - [ ] The section says `tracker.type: beads`, what scope is, that the operator installs bd and sets up the database, that the dropped stage needs a custom bd status named under `dropped` in the project's map, with any name shown marked as an example.
  - [ ] The section says the adapter has been tried against a fake bd only, names no bd version as tested, and warns that beads changes fast and that one of its upgrades cannot be undone.
- **Named test:** trackers/beads/docs_test.go TestArchitectureDocs
- **Layer:** integrations/bifrost
- **Size:** S
- **Depends on:** bifrost-beads-adapter-T006

### What the plan says

Change docs/architecture.md. Keep its front matter (title, status, date `2026-12-23`) valid and its §bifrost-backlog unchanged.

In §Responsibilities replace the second bullet with: Task tracker adapters live in `trackers/`, and code that only they share in `trackers/internal/`. `bifrost-backlog`, in `trackers/backlog/`, adapts a `backlog.md` file in the operator's working copy (see §bifrost-backlog). `bifrost-beads`, in `trackers/beads/`, adapts a beads database through the operator's installed `bd` program (see §bifrost-beads).

Add `## bifrost-beads` after §bifrost-backlog and before §Source, as short bullets:

- The tracker type is `beads`; a project names it as `tracker.type: beads` in its `umbrella.yaml`.
- Scope (`target.scope`) is the folder of the operator's working copy that holds the beads database. The adapter runs `bd` from `PATH` in that folder, with `BEADS_DIR=<scope>/.beads` and without the operator's other `BEADS_*` and `BD_*` variables, so bd uses that database and no other. A request without scope is refused.
- The operator installs `bd` and sets up the database. The adapter does neither: it never runs `bd init`, never upgrades or migrates.
- An item is a bd issue: key is the bd id, state is the bd status word as bd gives it. The adapter fills parent, depends_on, priority (`P0` to `P4`) and labels. list runs `bd list --all --limit 0`, so bd's limit of 50 never cuts it. add keeps its request id as the external reference `ygg-add:<id>`; a comment keeps its id in a last line `<!-- ygg-comment-id: <id> -->`. delete runs `bd delete --force`.
- bd has one closed status, `closed`. A project that wants the `dropped` stage apart from `done` sets up a custom bd status and names it under `dropped` in its map, for example `dropped` (an example name, not one the adapter needs). The adapter knows no name for that status and maps no status to a stage.
- Written from the documentation of bd; not yet tried with any real bd, only with a fake bd in the tests. No bd version is named as tested.
- Beads changes fast, and one of its upgrades cannot be undone: back up the database before upgrading bd.
- The adapter runs on the operator's machine, never in a sandbox, and writes no credential to its output.

New test trackers/beads/docs_test.go TestArchitectureDocs: read `../../docs/architecture.md`; check that `## bifrost-beads` comes after `## bifrost-backlog`, that the file starts with front matter holding `title:`, `status:` and `date:`, and that the section holds `tracker.type: beads`, `trackers/beads/`, `custom`, `an example name`, `fake bd`, `cannot be undone`, and does not hold `tested with`.

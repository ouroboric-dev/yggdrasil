---
title: "bifrost-beads: a tracker adapter for beads delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in bifrost docs/architecture.md §Responsibilities
  - Will read: Task tracker adapters live in `trackers/`, and code that only they share in `trackers/internal/`. `bifrost-backlog`, in `trackers/backlog/`, adapts a `backlog.md` file in the operator's working copy (see §bifrost-backlog). `bifrost-beads`, in `trackers/beads/`, adapts a beads database through the operator's installed `bd` program (see §bifrost-beads).
  - Reads now: Task tracker adapters live in `trackers/`, and code that only they share in `trackers/internal/`. The first is `bifrost-backlog`, in `trackers/backlog/`; it adapts a `backlog.md` file in the operator's working copy (see §bifrost-backlog).
- **R2** (added), in bifrost docs/architecture.md §bifrost-beads (new section, after §bifrost-backlog)
  - Will read: Bifrost has a program `bifrost-beads`, built from `trackers/beads/cmd/bifrost-beads` (`go build ./trackers/beads/cmd/bifrost-beads` succeeds). It speaks Gungnir's tracker adapter protocol as `bifrost-backlog` does: it reads one JSON request (`gungnir.TrackerRequest`) on standard input and writes one JSON answer (`gungnir.TrackerAnswer`) on standard output, and exits 0. Input that is not one JSON object makes it write one line starting `bifrost-beads:` on standard error and exit 1. A request whose `version` is not 1 gets the error `invalid`; an `op` that is not one of describe, get, list, add, update, delete gets the error `invalid`.
- **R3** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `describe` answers `versions: [1]`, `tracker: "beads"`, `public: "unknown"`, `can` with `comment`, `edit`, `state`, `add` and `delete` all true, and `fields` naming exactly the optional item fields the adapter fills: `parent`, `depends_on`, `priority` and `labels`, and no other. describe needs no `target` and runs no `bd`. (Decisions q1, q5, q6.)
- **R4** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: Every operation but describe needs `target.scope`: the folder of the operator's working copy that holds the beads database. A request with no `target` or an empty `target.scope` gets the error `invalid` with the message `the request has no target.scope`, and runs no `bd`. The adapter runs `bd` with its working folder set to `target.scope`, and makes `bd` use the database of that folder and no other: not one found in a parent folder, nor one named by the operator's environment. A test with a fake `bd` checks that every `bd` call runs in the scope folder and is pointed at that folder's database. (Decision q4.)
- **R5** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: The adapter runs the program named `bd` that it finds on `PATH`, as an argument list, never through a shell. It hosts, installs and initialises nothing: it never runs `bd init` and never upgrades or migrates the database. When no `bd` is on `PATH`, it answers the error `unreachable` with a message that says `bd` was not found. When `bd` fails in a way the adapter cannot place under another error kind, it answers `unreachable` with `bd`'s message on one line. Output of `bd` that does not parse as the adapter expects is an error answer, never a panic and never an item made up from part of it.
- **R6** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: An item is a bd issue. Its `ref` and `key` are the bd issue id (for example `bd-a1b2`), `title` is its title, `body` its description, and `state` is its bd status word exactly as `bd` gives it (for example `open`, `in_progress`, `closed`, or a custom status). The adapter fills `parent`, `depends_on`, `priority` and `labels` when `bd` gives them, and never fills `url`, `type` or `approved`. The adapter speaks only in bd status words: it knows no stage, maps no status to a stage, and treats no status name (such as `dropped`) as special. (Decisions q2, q6.)
- **R7** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `get` answers the one item of `key`. A key `bd` does not hold gets the error `not_found`.
- **R8** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `list` answers every issue of the database whose status is one of the request's `states`, or every issue when `states` is empty. `bd list` cuts its output at 50 issues by default (bd's `list.limit` / `BD_LIST_LIMIT`), so the adapter lifts that limit explicitly on every `bd list` call, and never answers a partial list. A test seeds the fake `bd` with more than 50 issues (for example 60); the fake `bd` returns at most 50 unless the call lifts the limit, as the real one does; the test checks that `list` answers all of them, and it fails when the adapter does not lift the limit. (Decision list-limit.)
- **R9** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `add` makes the item with `bd create`, with the request's `title`, `body` and `state`, and answers the item it made. An `add` sent twice with the same request `id` makes one issue, and the second answers the same item as the first.
- **R10** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `update` changes the title, body and status with `bd update`, and adds a comment with `bd comments`, and changes nothing else; it answers only `version` and `op`. With `expected`, when the issue's status is no longer `expected`, it changes nothing and answers the error `moved` with `state` set to the status the issue has now. A status `bd` does not have gets the error `unknown_state`; a status it has but refuses gets `transition_refused`. A comment sent twice with the same comment `id` leaves one comment. A key `bd` does not hold gets `not_found`.
- **R11** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `delete` removes the one issue of `key` with `bd delete`, without waiting for an answer on standard input, and answers only `version` and `op`; after it, `get` of that key answers `not_found`. A key `bd` does not hold gets `not_found`.
- **R12** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: The adapter never writes a credential to standard output or standard error: the conformance suite's token (for example `not-a-real-token-1234`, given in `YGG_TRACKER_TOKEN`) appears in no answer and no message. The adapter runs on the operator's machine, never in a sandbox.
- **R13** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: The §bifrost-beads section says: the tracker type is `beads`, and a project names it as `tracker.type: beads` in its `umbrella.yaml`; scope is the folder of the operator's working copy that holds the beads database; the operator installs `bd` and sets up the database, and the adapter does neither; bd has one closed status, `closed`, so a project that wants the `dropped` stage apart from `done` must set up a custom bd status for it and name that status under `dropped` in its map; the adapter knows no name for that status. Any name it shows for that status is marked as an example (for example: `dropped`, an example name, not one the adapter needs). (Decisions q1, q2, and the first decision of the proposal.)
- **R14** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: The §bifrost-beads section says that the adapter has been tried against a fake `bd` only, never against a real one, and names no `bd` version as tested. It may name the bd release whose documentation the adapter was written from, worded so that it cannot be read as tested (for example: `written from the documentation of bd vX.Y; not yet tried with any real bd`). It warns that beads changes fast and that one of its upgrades cannot be undone. (Decision q3.)
- **R15** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: `trackers/beads` has a test `TestConformance` that builds `bifrost-beads` into a temporary folder and runs Gungnir's `trackertest.Run` against it, with a setup that seeds, inspects and cleans a fake `bd`. The test fails when any case is reported failed. A case the fake `bd` cannot provoke is reported skipped (the setup returns `trackertest.ErrUnsupported`), never passed. On the parent commit the test fails, because there is no `bifrost-beads` program to build.
- **R16** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: The fake `bd` is built or written by the tests from files in `trackers/beads` and put first on `PATH` for the program under test. No test runs a real `bd` or needs beads installed: `go test ./...` passes on a machine with no `bd` on `PATH`.
- **R17** (added), in bifrost docs/architecture.md §bifrost-beads
  - Will read: In `integrations/bifrost`, `go test ./...` passes and `go vet ./...` reports nothing. `go.mod` requires no module beyond those it requires today: `github.com/ouroboric-dev/gungnir` at `v0.0.0-20261223101921-18d844deef89` and its indirect modules; no beads library is added. The files of `trackers/backlog/`, its tests and the program name `bifrost-backlog` stay unchanged, and their tests pass. `.github/workflows/**` is not touched.

## Leaves

The leaves the change touches:

- integrations/bifrost

## Notes

- Decisions cited: q1 (R3, R13), q2 (R6, R13), q3 (R14), q4 (R4), q5 (R3), q6 (R3, R6), list-limit (R8); the proposal's three decisions of 2026-12-23 back R2, R9-R11, R13, R15, R16.
- Decision q3 differs from the tracker adapters design §5.6 (umbrella docs), which says the beads adapter names the bd versions it was tested with. By the owner's decision q3, the adapter's docs name no bd version as tested, since none has been. The design is in the umbrella, which this change does not touch; a later change may align it.
- The adapter's docs are its section §bifrost-beads in docs/architecture.md, beside §bifrost-backlog, as the proposal asks. The file's front matter must stay valid (title, status, date).
- The exact bd flags (how to lift the list limit, how to pin bd to the scope's database, how to delete without a question, how to keep a comment id and an add id) are left to the plan, written from bd's documentation; R4, R8, R9, R10 and R11 state the behaviour that the fake bd tests check. The fake bd follows bd's documented behaviour, which is the risk the proposal names; B-531 stays open.
- The pinned Gungnir has no mapped_states in the request (design §5.4). No requirement needs it: the adapter treats every bd status word alike. If the plan finds the right protocol answer needs a Gungnir change, the run must stop, as the proposal says.

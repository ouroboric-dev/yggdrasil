---
title: "A tracker adapter for backlog.md: bifrost-backlog tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## bifrost-backlog-adapter-T001: The bifrost-backlog program answers describe and refuses bad requests

- **Acceptance criteria:**
  - [ ] `run` given `{"version":1,"op":"describe"}` returns 0 and writes an answer with version 1, op describe, versions `[1],` tracker backlog.md, a present and empty `fields` [], all five `can` values true and public unknown; the same request with `"target":{"scope":"/nowhere"}` gets the same answer.
  - [ ] A request with version 2 answers error invalid whose message holds 2, and op `frob` answers error invalid whose message holds frob; both return 0.
  - [ ] Input `not json` and input `[1]` return 1, write nothing on standard output and one line on standard error.
  - [ ] `go build ./...` and `go vet ./...` pass, and `go.mod` requires only github.com/ouroboric-dev/gungnir directly, at the pseudo-version of commit 18d844deef8967fe81a2ee0113f7c96b296201bd, with no replace.
- **Named test:** trackers/backlog/cmd/bifrost-backlog/main_test.go: TestRunDescribe
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** nothing

### What the plan says

Build the program `bifrost-backlog` with its `describe` operation and the checks every request passes. Today Bifrost holds no Go code but `doc.go`, and `go.mod` has no dependency.

Files:

- `go.mod`: require `github.com/ouroboric-dev/gungnir` at commit `18d844deef8967fe81a2ee0113f7c96b296201bd` (run `go get github.com/ouroboric-dev/gungnir@18d844deef8967fe81a2ee0113f7c96b296201bd`, then `go mod tidy`; commit `go.sum`). It is the one direct dependency: add no other, and no `replace`. That commit holds `TrackerAnswer.LeftOut`, which a later task uses.
- `trackers/backlog/backlog.go` (new, package `backlog`): `func Handle(req gungnir.TrackerRequest) gungnir.TrackerAnswer` and `func Encode(ans gungnir.TrackerAnswer) ([]byte, error)`.
- `trackers/backlog/cmd/bifrost-backlog/main.go` (new, package `main`): `main` calls `os.Exit(run(os.Stdin, os.Stdout, os.Stderr))`. `run(stdin io.Reader, stdout, stderr io.Writer) int` reads and writes and holds no other logic. The folder's name makes `go install` name the binary `bifrost-backlog`.

`run`:

- Read standard input whole, at most 16 MiB, and decode it as one JSON object into `gungnir.TrackerRequest`. Input that is not one JSON object (empty, not JSON, an array, a second value after the first, more than 16 MiB) writes one line `bifrost-backlog: the request does not parse as one JSON object: <reason>` on standard error, nothing on standard output, and returns 1.
- Otherwise call `backlog.Handle`, write `backlog.Encode` of the answer and a newline on standard output, and return 0. A protocol error is an answer, never an exit code. Standard error is a log only.

`Handle`. Every answer has `version` 1 and the request's `op`. An error is `answer.Error`, a `gungnir.TrackerError` with one of the protocol's kinds. In this order:

1. `version` other than 1: error `invalid`, message `version <n> is not supported; this adapter speaks version 1`.
2. `op` not one of `describe`, `get`, `list`, `add`, `update`, `delete`: error `invalid`, message `op "<op>" is not one of describe, get, list, add, update, delete` (also when `op` is empty).
3. `describe`: `versions` `[1],` `tracker` `backlog.md`, `fields` [] (present and empty), `can` with `comment`, `edit`, `state`, `add` and `delete` all true, `public` `unknown`. It reads no file and no setting, and answers the same with or without `target`.
4. `get`, `list`, `add`, `update`, `delete`: for now the error `unsupported` with the message `<op> is not built yet`. The next tasks replace this, one operation at a time.

`Encode`: `TrackerAnswer.Fields` has `omitempty`, so `json.Marshal` drops an empty `fields`. For a `describe` answer, marshal the answer, decode it into a `map[string]json.RawMessage`, set `"fields"` to `[]`, and marshal that. Other answers are `json.Marshal` of the answer. Use Gungnir's types only; define no protocol type of your own.

The program needs no credential: no code of it reads `YGG_TRACKER_TOKEN` or any environment variable (`os.Getenv`, `os.LookupEnv`, `os.Environ`), and none imports `os/exec`.

## bifrost-backlog-adapter-T002: get and list read items and their Stage: lines from `<scope>/backlog.md`

- **Acceptance criteria:**
  - [ ] On a copy of testdata/handwritten.md, get of B-001 answers ref and key B-001, title first, state ready and the body without its Stage line and edge empty lines; get of B-099 answers not_found.
  - [ ] get of B-003 answers invalid with the message `B-003 has no Stage: line` and no item; get of B-004 answers invalid with `B-004 has Stage: open, not one of triage, ready, active, review, done, dropped`.
  - [ ] On a file with three ready items, one with no Stage line and one with Stage: open, list of `["ready"]` answers the three in file order and `"left_out": 2`; list of `["frozen"]` answers unknown_state with the six states; a list that matches nothing answers `"items": []`.
  - [ ] get with no target answers invalid `the request has no target.scope`; get with a scope folder that holds no backlog.md answers invalid `<scope>/backlog.md does not exist`, and the folder stays empty.
- **Named test:** trackers/backlog/backlog_test.go: TestGetAndList
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-backlog-adapter-T001

### What the plan says

Read `<target.scope>/backlog.md` and build `get` and `list` in `Handle` (`trackers/backlog/backlog.go`), in place of their `unsupported` answer. `add`, `update` and `delete` keep it for now.

Files:

- `trackers/backlog/file.go` (new): `func parse(data []byte) *file`. The `file` keeps every byte of the input: split it into lines on `\n` only, so `\r`, tabs and control characters stay. It knows each item: key, number, title, the lines where its section starts and ends, its Stage lines, its Report lines and its body.
- `trackers/backlog/backlog.go`: `Handle`, and new functions `openFile`, `get` and `list`.
- `trackers/backlog/testdata/handwritten.md` (new): a hand-written backlog that this and later tests copy into a temporary folder. It has front matter (`title`, `status`, `date`), a line `# Backlog`, a paragraph, a line `Next id: B-010`, a part `## Open` with `### B-001: first` (line `- **Stage:** ready`, a body of two bullets and a paragraph), `### B-002: second` (line `Stage: active.`), `### B-003: no stage` (no Stage line), `### B-004: odd stage` (line `- **Stage:** open`), a heading `### Notes` with a paragraph, and a part `## Done` with `### B-005: finished` (line `- **Stage:** done`).

The file. For `get`, `list`, `add`, `update` and `delete`, before anything else:

- No `target`, or an empty `target.scope`: error `invalid`, message `the request has no target.scope`.
- The file is `filepath.Join(target.scope, "backlog.md")`; no other path or file name. When it does not exist: `invalid`, message `<path> does not exist`, for example `/work/ouroboric/backlog.md does not exist`. When it is a folder: `invalid`, `<path> is not a file`. Above 64 MiB: `invalid`, `<path> is larger than 64 MiB`. Nothing is created or changed.

Items. An item is a section that starts with a line `### B-<digits>: <title>` and runs to the line before the next line that starts with ` ### ` or ` ## `, or to the end of the file. Its key is `B-<digits>` as written (`B-001` stays `B-001`); its number is the digits as an integer. Its title is the text after ` : ` on the heading line. Its `ref` is its key. A line that starts with ` ### ` but is no item heading (such as `### Notes`) ends the item before it and starts none. Other lines belong to no item.

State. A Stage line is a line of the section that starts with ` - **Stage:** ` or ` Stage: `. Its word is the rest of the line without the spaces around it and without one final `.`. The six words are `triage`, `ready`, `active`, `review`, `done`, `dropped` (the order of `gungnir.AllTrackerStages()`). An item has a usable state when it has exactly one Stage line and its word is one of the six. Otherwise its reason is `<key> has no Stage: line`, `<key> has <n> Stage: lines`, or `<key> has Stage: <word>, not one of triage, ready, active, review, done, dropped`. Whether the item is under `## Open` or `## Done` means nothing.

Lines that later tasks write, read now: a Report line starts with ` - **Report:** ` or ` Report: `; an add-id line starts with ` <!-- ygg-add-id: `.

Body. When the section holds a line that is exactly `<!-- ygg-body -->` and after it a line that is exactly `<!-- /ygg-body -->`, the body is the bytes after the `\n` that ends the first line, up to and not including the `\n` before the second line, exactly. This is the form `add` and `update` will write; it keeps a final newline or its absence. Otherwise the body is the section's lines after the heading, without the Stage lines, Report lines and add-id lines, joined with `\n`, with the empty lines at its start and end left out (a line of only spaces and tabs counts as empty).

`get` with `key`: answers `item` with `ref`, `key`, `title`, `body` and `state` (the Stage word), and no optional field. An empty key: `invalid`, `get needs a key`. A key that no heading holds: `not_found`, `<key> is not in <path>`. An item with no usable state: `invalid` with its reason as the message, and no `item`.

`list` with `states`: a state that is not one of the six gets `unknown_state`, a message that names it, and `states` set to the six. Otherwise `items` holds each item with a usable state whose word is one of those asked for (with no `states`, every item with a usable state), in the order of the file, each as `get` gives it; `[]` when none matches (a non-nil empty slice). `left_out` (`TrackerAnswer.LeftOut`) is the number of items of the file with no usable state. Standard error does not carry the count.

Neither operation writes a file.

## bifrost-backlog-adapter-T003: add appends an item under ## Open and raises or writes the Next id: line

- **Acceptance criteria:**
  - [ ] On a file whose line says `Next id: B-600`, add creates B-600 at the end of `## Open` before `## Done`, the line becomes `Next id: B-601`, the answer equals get of B-600, and every other byte of the file is unchanged.
  - [ ] On a file with no Next id line whose highest item is B-563, add creates B-564 and writes `Next id: B-565` after the first ` # ` line with an empty line before and after; nothing else outside the new item changes; on a file with no item, add creates B-001.
  - [ ] After add with the conformance hostile body, and with the body `body` (no final newline), get returns each body byte for byte.
  - [ ] A second add with the same id answers the same item and leaves the file byte for byte; add with state frozen answers unknown_state with the six; `Next id: B-600` with an item B-612 answers invalid naming both numbers; a title with a line break or a body with a line `## x` answers invalid; each leaves the file byte for byte.
- **Named test:** trackers/backlog/add_test.go: TestAdd
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-backlog-adapter-T002

### What the plan says

Build `add` in `Handle` (`trackers/backlog/backlog.go`), in place of its `unsupported` answer, and the safe write of the file. Reuse `parse` of `trackers/backlog/file.go` and `openFile`.

Checks, in this order. Every error leaves the file byte for byte.

1. An empty `title`: `invalid`, `add needs a title`. An empty `state`: `invalid`, `add needs a state`.
2. A `state` that is not one of the six: `unknown_state`, `states` the six.
3. A `title` that holds `\n` or `\r`: `invalid`, `the title holds a line break`.
4. A `body` (nil counts as "") with a line (split on `\n`) that starts with ` ## ` or ` ### `, a Stage line, a Report line, or a line that holds `<!-- ygg-`: `invalid`, with a message that says which, for example ` the body holds a line that starts with ## `. Put this check in a function `checkBody` that `update` reuses.
5. An `id` that holds `\n`, `\r` or `--`: `invalid`, `the id holds a line break or --`.
6. With an `id`: when an item's section holds the line `<!-- ygg-add-id: <id> -->`, change nothing (the `Next id:` line neither) and answer that item as `get` gives it.
7. The number. The `Next id:` line is a line that reads exactly `Next id: B-<digits>`, before the first item heading. When it exists, the new number is its number; when an item heading holds that number or a higher one: `invalid` with a message that names both, for example `Next id: B-600 is not above B-612, the highest item`. When it does not exist, the new number is one above the highest item number, or 1 when the file has no item.

`labels`, `depends_on`, `type` and `parent` are not written.

The key is `B-` and the number with at least three digits: `B-007`, `B-600`, `B-1234`.

The new item is these lines: `### <key>: <title>`, an empty line, `- **Stage:** <state>`, with an id the line `<!-- ygg-add-id: <id> -->`, the line `<!-- ygg-body -->`, then the body bytes as sent followed by `\n`, the line `<!-- /ygg-body -->`, and one empty line. This is the body form that `get` already reads, so `get` returns the body byte for byte, with a final newline or without one, and an empty body too.

Where it goes: when the file has a line `## Open`, before the first line after it that starts with ` ## `; when no such line follows, or the file has no `## Open` line, at the end of the file. A file that does not end in `\n` gets one `\n` before the item.

The `Next id:` line. When it exists, only its digits change, to the number after the new one: `Next id: B-600` becomes `Next id: B-601`. When it does not exist, add the line `Next id: B-<new number + 1>` (at least three digits) directly after the first line that starts with ` # `, with an empty line before it and one after it: insert an empty line and the `Next id:` line after the heading, and one more empty line unless the line that followed the heading is already empty. With no ` # ` line, insert it as the first line after the front matter (a first line `---` up to the next line `---`), or as the first line of a file with no front matter. Example: a file with no `Next id:` line whose highest item is `B-563` gets item `B-564` and the line `Next id: B-565`.

The answer is `item` as `get` gives it for the new key.

The write: a new function `writeFile(path string, data []byte) error` in `trackers/backlog/backlog.go`. It writes to a temporary file in the same folder (`os.CreateTemp(dir, ".backlog.md.*")`), gives it the old file's mode, syncs and closes it, and renames it over `backlog.md`. On any error it removes the temporary file; `add` then answers `invalid` with the reason, and the old file stays whole. `update` and `delete` reuse `writeFile`.

Every byte that the add does not touch stays as it was: the test compares a copy of `trackers/backlog/testdata/handwritten.md` before and after.

## bifrost-backlog-adapter-T004: update changes title, body, Stage: and Report: lines, and answers moved

- **Acceptance criteria:**
  - [ ] update of B-600 with expected ready and state active, on an item whose line says `- **Stage:** review`, answers error moved with state review and leaves the file byte for byte; with expected review it sets the line to `- **Stage:** active`, and get answers active.
  - [ ] update with comment `started\nnow` and id c1 adds `- **Report:** started now <!-- ygg-comment-id: c1 -->` at the end of the section; a second update with id c1 and comment `done` leaves one Report line for c1, reading done, in the same place.
  - [ ] update with a title and the hostile body on B-001 of testdata/handwritten.md changes only its heading text and body lines; its Stage line, the other items and the `## Done` part stay byte for byte; get returns the new body byte for byte.
  - [ ] update with state frozen answers unknown_state with the six; update of B-999 answers not_found; update with only a key answers no error, and the file stays byte for byte.
- **Named test:** trackers/backlog/update_test.go: TestUpdate
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-backlog-adapter-T003

### What the plan says

Build `update` in `Handle` (`trackers/backlog/backlog.go`), in place of its `unsupported` answer. Reuse `parse` of `trackers/backlog/file.go`, `openFile`, `checkBody` and `writeFile`.

Checks, in this order. Every error leaves the file byte for byte.

1. An empty `key`: `invalid`, `update needs a key`. A key that no heading holds: `not_found`, `<key> is not in <path>`.
2. An item with no usable state: `invalid`, with the message `get` gives.
3. A `state` or an `expected` that is set and is not one of the six: `unknown_state`, `states` the six.
4. A `title` with `\n` or `\r`, a `body` that `checkBody` refuses, or an `id` with `\n`, `\r` or `--`: `invalid`, with the messages `add` uses.
5. An `expected` that is set and differs from the item's Stage word: error `moved`, `state` set to the current word, message for example `B-600 is in review, not ready`.

The program never answers `transition_refused`: any of the six states may follow any other.

Changes, only for what the request holds:

- `title` (not empty): replace the text after ` ### <key>: ` on the heading line.
- `state` (not empty): replace the Stage line with `- **Stage:** <state>`, whatever form it had.
- `body` (not nil; "" too): when the section holds the `<!-- ygg-body -->` ... `<!-- /ygg-body -->` block, replace the bytes inside it. Otherwise remove the body lines (the lines after the heading that are not Stage, Report or add-id lines, and not the empty lines at the end of the section) and put the block (`<!-- ygg-body -->`, the body bytes and `\n`, `<!-- /ygg-body -->`) where the first removed line was, or directly after the Stage line when there was no body line.
- `comment` (not empty): the line `- **Report:** <comment>`, with each `\r\n`, `\n` and `\r` of the comment turned into one space. With an `id` (here the comment's id), ` <!-- ygg-comment-id: <id> --> ` ends the line. When a Report line of the item already holds `<!-- ygg-comment-id: <id> -->`, replace that line where it is. Otherwise add the line after the last non-empty line of the section, before its empty lines at the end. A comment without an id always adds a line.

The answer holds only `version` and `op`. When the new content equals the old (for example an update with only `key`), do not write the file. Every line that the update does not change stays byte for byte.

Add to `trackers/backlog/file.go` the comments of an item: the text of each Report line in file order, after ` - **Report:** ` or ` Report: `, without ` <!-- ygg-comment-id: ... --> `. A later task's conformance setup reads it.

## bifrost-backlog-adapter-T005: delete removes an item; the program passes Gungnir's conformance suite

- **Acceptance criteria:**
  - [ ] delete of B-002 in a copy of testdata/handwritten.md removes only its section, leaves the `Next id:` line as it was, get of B-002 then answers not_found, and the next add takes B-010; delete of B-999 answers not_found and the file stays byte for byte.
  - [ ] `go test ./...` runs trackertest.Run against the built bifrost-backlog and reports no failed case; `go test -v ./...` names each skipped case with its reason.
  - [ ] TestNoGit finds the same HEAD, no new commit, and `git status --porcelain` holding only ` M backlog.md ` after every operation; TestNoExec finds no non-test file that imports os/exec.
  - [ ] docs/architecture.md no longer says that no adapter is built, and has a section bifrost-backlog naming the tracker type backlog.md, the file `<scope>/backlog.md`, the six Stage words, the Stage, Report, Next id and request-id lines, and where add puts an item.
- **Named test:** trackers/backlog/conformance_test.go: TestConformance
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-backlog-adapter-T004

### What the plan says

Build `delete` in `Handle` (`trackers/backlog/backlog.go`), in place of the last `unsupported` answer. Then prove the whole program with Gungnir's conformance suite and a git check, and describe it in `docs/architecture.md`.

`delete` with `key`: an empty key gets `invalid`, `delete needs a key`; a key that no heading holds gets `not_found`, `<key> is not in <path>`, and nothing changes. Otherwise remove the item's whole section, from its heading line to the line before the next line that starts with ` ### ` or ` ## `, or to the end of the file, write with `writeFile`, and answer only `version` and `op`. An item with no usable state may be deleted too. The `Next id:` line stays as it is, so the next `add` takes a number above the deleted one.

`trackers/backlog/delete_test.go` (new): on a copy of `testdata/handwritten.md`, delete `B-002`; only its section's lines are gone and the rest is byte for byte; `get` of `B-002` answers `not_found`; the next `add` takes `B-010`.

`trackers/backlog/conformance_test.go` (new, package `backlog`, so it may call `parse`):

- Build `./cmd/bifrost-backlog` once into a temporary folder with `go build -o <dir>/bifrost-backlog` (tests may use `os/exec`; the program may not).
- `TestConformance` calls `trackertest.Run(t, trackertest.Config{Program: <the binary>, Setup: <the setup>})` and fails when `Failed()` of the report is not empty.
- The setup implements `trackertest.Setup`. `Seed` makes a temporary folder and writes a `backlog.md` that holds `# Backlog`, a `Next id:` line, `## Open`, one item for each `SeedItem` in the form `add` writes (the state is `string(item.Stage)`), and `## Done`. With `ManyPages` it adds 30 more items in the first item's state. It returns `Keys` and `States` in that order, `Missing` (a key above all, for example `B-999`), `Target` `{Scope: <folder>}` with no `URL`, and a made-up `Token` such as `not-a-real-token-1234`. `Inspect` parses the file and returns the item's state, comments (oldest first), title and body; for a key that no heading holds it returns an error that is not `trackertest.ErrUnsupported`. `Fault` returns `trackertest.ErrUnsupported`. `Cleanup` removes the folders.
- Expected skips, each named with its reason by `go test -v ./...`: `write-refused`, `errors/credential_refused`, `errors/rate_limited`, `errors/unreachable` and `errors/transition_refused` (they need a fault), and `credential-redirect` (the target has no url).
- Run `go mod tidy` for the packages `trackertest` brings; Gungnir stays the one direct `require`.

`trackers/backlog/git_test.go` (new): `TestNoGit` skips when `git` is not on the path. It makes a git repository in a temporary folder, commits a copy of `testdata/handwritten.md` as `backlog.md` (with `git -c user.name=test -c user.email=test@example.com`), records `git rev-parse HEAD` and `git status --porcelain`, runs the built program once each for `describe`, `get`, `list`, `add`, `update` (title, state and comment) and `delete`, and then finds the same HEAD and `git status --porcelain` holding only ` M backlog.md `. `TestNoExec` parses each non-test `.go` file under `trackers/backlog` with `go/parser` and fails when one imports `os/exec`.

`docs/architecture.md`: in Â§Responsibilities, replace `None is built yet.` with: the first is `bifrost-backlog`, in `trackers/backlog/`; it adapts a `backlog.md` file in the operator's working copy (see Â§bifrost-backlog). In Â§Depends on, say that Bifrost's `go.mod` requires `github.com/ouroboric-dev/gungnir` for the protocol types and the conformance suite `trackertest`. Add a section `## bifrost-backlog` that says: the tracker type `backlog.md`; the file `<scope>/backlog.md`; the six Stage words; the lines `- **Stage:** <word>`, `- **Report:** <comment>` and `Next id: B-nnn`; the comments `<!-- ygg-add-id: -->`, `<!-- ygg-comment-id: -->` and the `<!-- ygg-body -->` block; that `add` puts an item at the end of `## Open`, or of the file when there is none; that the program never runs git, and a person commits. Keep the front matter, with `date` 2026-12-23. Do not change `guardrails.yaml` or anything under `.github/`.

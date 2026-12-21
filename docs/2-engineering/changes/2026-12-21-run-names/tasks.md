---
title: "Name a run so a person can find it tasks"
status: draft
date: 2026-12-21
related: ["proposal.md"]
---

## run-names-T001: Move Odin's pin on Gungnir to the commit that holds run_name

- **Acceptance criteria:**
  - [ ] go.mod requires github.com/ouroboric-dev/gungnir at a pseudo-version of commit ec080c0f94cbb2bf085b34627d3ef9727edd9391 (or a later merged commit that holds run_name)
  - [ ] A Go test compiles against schema.RunName, schema.Factory.RunName and schema.RunListEntry.Reference, Title and Name
  - [ ] go.sum is updated and `GOWORK=off go build ./... && GOWORK=off go test -race ./...` pass with no other file of the leaf changed
- **Named test:** internal/cli/gungnirpin_test.go: TestGungnirHoldsRunName
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** nothing

### What the plan says

Work in go.mod and go.sum only, plus the new test file internal/cli/gungnirpin_test.go (new). Do nothing else in this task.

The test (write it first) builds a schema.Factory value with RunName: &schema.RunName{Reference: schema.RunReference{Pattern: "^(B-[0-9]+)"}} and a schema.RunListEntry with Reference, Title and Name set to string pointers, and asserts they hold. On the current pin (v0.0.0-20261220191449-5102f046bdd8) this does not compile or the fields are missing; that is the failure.

Move the pin: `GOWORK=off go get github.com/ouroboric-dev/gungnir@ec080c0f94cbb2bf085b34627d3ef9727edd9391` (a pseudo-version of a github.com/ouroboric-dev/ module is allowed), then `go mod tidy`. Confirm the commit holds run_name: schema/factory.go has RunName and schema.RunListEntry has Reference, Title and Name. If that commit does not hold them, use the merged Gungnir commit that does and say so in the commit message. If the new pin breaks a build or a test of Odin, fix only what the pin forces and name it in the commit message. Do not edit guardrails.yaml or a guarded path.

## run-names-T002: Add the run-name rules as a pure package

- **Acceptance criteria:**
  - [ ] Heading returns the text of the first Markdown ATX heading line (1 to 6 #) of a brief, trimmed, and "" when the brief has none; it never falls back to another line
  - [ ] Reference applies a pattern with one capture group to the heading and returns the group; with pattern ^Change request from backlog item (B-[0-9]+) the heading 'Change request from backlog item B-499: x' gives B-499
  - [ ] Valid refuses a text that has a / or \, a leading ~, a drive prefix such as C:, a control character (including a line break), more than 80 characters, or the user name as a whole word (case-insensitive)
  - [ ] Shown returns the rename, else 'reference title' when a title is set, else the heading, else ""; a name that fails Valid is skipped to the next fallback
- **Named test:** internal/runname/runname_test.go: TestShownOrder
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-names-T001

### What the plan says

Create the new package internal/runname (new files runname.go and runname_test.go; module github.com/ouroboric-dev/odin). Standard library only.

Functions:

- Heading(brief string) string: first line that starts with 1 to 6 '#' then a space; return the text after them, trimmed. A brief with no such line gives "". No fallback to the first non-empty line.
- HeadingOfFile(path string) string: reads at most 64 KiB of a regular file (Lstat; a symlink, directory or unreadable file gives "") and returns Heading of it.
- Reference(pattern, heading string) string: compiles pattern (a Go regexp with exactly one capture group; any other pattern, an empty pattern or an empty heading gives "") and returns capture group 1 of the first match, "" when none.
- Valid(name, user string) bool: true only for a non-empty one-line text of at most 80 runes with no unicode control or line-break character, no '/' or '\\', not starting with '~', no drive prefix (a letter then ':' at the start), and not holding user as a whole word, case-insensitive (a word is bounded by non-letter and non-digit; an empty user matches nothing). The user is a parameter; the caller passes os/user's Username (and the part after a domain backslash).
- Shown(in Inputs, user string) string with Inputs{Rename, Reference, Title, Heading string}: Rename if Valid; else, when Title is not empty, the join of Reference and Title with one space (Title alone when Reference is empty) if the join and each part are Valid; else Heading if Valid; else "". "" means the caller shows the fallback of today (the date and the graph).
- Fallback(id, graph string) string: the text shown today, the run id's date (YYYY-MM-DD, from runindex.IDTime when it parses) and the graph, as 'DATE GRAPH'.

A reference alone is never shown. Decisions already made: a part that fails Valid sends the whole 'reference title' step to the next fallback; a join over 80 characters is dropped, not cut. Write the tests first, one per rule, with the hostile cases (path in a title, user name 'a' hides only the word a, '\u202e' and '\n' refused).

## run-names-T003: Record the reference and the rename in the run record

- **Acceptance criteria:**
  - [ ] State has optional fields Reference, Title and Name (json reference, title, name, all omitempty); a run.json written before them loads and saves unchanged
  - [ ] run.Start stores Reference when the factory config has run_name.reference.pattern and the brief's first heading matches and the reference is Valid
  - [ ] A brief with no heading, a config with no run_name, or an invalid reference leaves Reference empty and the run starts as before
  - [ ] The schema version of run.json is unchanged
- **Named test:** internal/run/runname_test.go: TestStartStoresReference
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-names-T002

### What the plan says

Files: internal/run/state.go (type State: add Reference, Title and Name string fields with json tags `reference,omitempty`, `title,omitempty`, `name,omitempty`, with comments; do not change the schema constant or any existing field; check decodeState and strictDecode accept them) and internal/run/run.go (Start, where the brief is read into setup.BriefText near the `if o.Brief != ""` block, and where the State literal with Brief and BriefSHA256 is built). New test file internal/run/runname_test.go.

In Start, when the loaded factory config (schema.Factory) has RunName != nil, compute ref := runname.Reference(RunName.Reference.Pattern, runname.Heading(BriefText)) and set State.Reference to it only when runname.Valid(ref, current user name) holds; the user name comes from os/user.Current() (empty on error). Add a small helper in internal/run, CurrentUser() string, for the other tasks to call. Nothing else in Start changes. A resume keeps what the record holds. Do not touch internal/engine/gates.go, land.go or any guarded path.

## run-names-T004: Store the proposal's title when the proposal step ends

- **Acceptance criteria:**
  - [ ] When the output of a ygg.proposal/v1 node is kept, State.Title is set to the proposal's title and run.json is saved with it
  - [ ] A title that fails runname.Valid is not stored and the step still ends as before
  - [ ] A later proposal attempt replaces the title; a node of another contract leaves Title as it is
- **Named test:** internal/engine/output_title_test.go: TestKeepOutputStoresProposalTitle
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** run-names-T003

### What the plan says

File: internal/engine/output.go, function keepOutput(r, node, c, raw, attempt). After the output is written and recorded in r.State.Outputs, and before the final r.Save(), when c == schema.ContractProposal, decode raw as schema.Proposal (field Title), trim it, and set r.State.Title when runname.Valid(title, run.CurrentUser()) holds, else set it to "". Then the existing r.Save() writes it. Add no other behaviour. New test file internal/engine/output_title_test.go (new), which calls keepOutput with a proposal document and with a different contract. A decode error leaves Title as it is and does not fail the step.

## run-names-T005: Carry reference, title and name in the run index lines

- **Acceptance criteria:**
  - [ ] runindex.Line has optional fields reference, title and name (omitempty) and Ref carries them; the last line of a run wins as before
  - [ ] An index file written before this change loads, and its runs have empty Reference, Title and Name
  - [ ] indexStart and indexEnd of internal/cli/runindex.go write the run's Reference, Title and Name from its run record; an end line keeps what the last line held when the record cannot be read
- **Named test:** internal/runindex/index_runname_test.go: TestLineKeepsRunNameFields
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** run-names-T003

### What the plan says

Files: internal/runindex/index.go (type Line: add Reference, Title and Name string fields with json tags `reference,omitempty`, `title,omitempty`, `name,omitempty`; type Ref: add the same three fields; fold and refs must copy them into Ref; check parse and rewrite keep them) and internal/cli/runindex.go (indexStart, indexFailedStart, indexEnd: after run.LoadStateToRead of the run's folder, copy s.Reference, s.Title and s.Name into the line; indexEnd's r.State has them directly). New test file internal/runindex/index_runname_test.go (new): a line with the fields round-trips through Append and All; a hand-written old line without them loads. Keep every name field out of the index when empty. Do not change Reindex's behaviour beyond what it needs to compile.

## run-names-T006: Add ygg runs rename

- **Acceptance criteria:**
  - [ ] `ygg runs rename <run-id> <name>` sets State.Name in the run's run.json, appends an index line with the name, and prints 'renamed `<run-id>`'
  - [ ] `ygg runs rename <run-id>` with no name or an empty name clears Name, and prints 'cleared `<run-id>`'
  - [ ] A name that fails runname.Valid exits with ExitRefused and an error on standard error, and changes nothing; a run that holds its lock (run.Locked) is refused the same way
  - [ ] The id is looked up in the run index like ygg runs rm, and --project `<dir>` picks the project when the id is in more than one; an unknown id is refused; ygg runs rm behaves as before
- **Named test:** internal/cli/runs_rename_test.go: TestRunsRename
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-names-T002, run-names-T003, run-names-T005

### What the plan says

File: internal/cli/runs.go. In runs(): accept args[0] == "rename" and call a new runsRename(args[1:]); update runsUsage to name rename (ygg runs: want rm ... | rename `<run-id>` `[<name>]` [--project `<dir>]`). runsRename parses with c.parse("runs rename", ...) like runsRm, takes one run id then an optional name (at most two positional arguments; more is refused) and the flag --project. Find the run folder through index() and idx.All(), the way runsRm does: an id found in more than one project needs --project; an id the index does not hold is refused; no run's path comes from an argument. Refuse when run.Locked(dir) holds. Load with run.LoadState(dir), set Name to the trimmed argument ("" clears), call s.Save(dir). A non-empty name must pass runname.Valid(name, run.CurrentUser()); otherwise return c.refuse(err) with a message that says why (path, user name, control character, or over 80 characters) and write nothing. Then append the index line: idx.Last(dir) with Name set (Event runindex.EventEnd or the last line's event, as indexEnd does), through c.indexAppend. Print 'renamed `<run-id>`' or 'cleared `<run-id>`' to c.out (the id through shown()). New test file internal/cli/runs_rename_test.go (new); use the helpers of the existing runs tests for the index and run folders.

## run-names-T007: Print the shown name in ygg status

- **Acceptance criteria:**
  - [ ] ygg status `<run-id>` prints a line `name:     <shown name>` right after the 'run:' line, and every other line is as before
  - [ ] Before the proposal step ends it prints the first heading of the brief; after it, 'reference title'; with a rename, the rename
  - [ ] A run with none of them prints the fallback 'DATE GRAPH'
- **Named test:** internal/cli/status_name_test.go: TestStatusPrintsName
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** run-names-T002, run-names-T003, run-names-T004

### What the plan says

File: internal/cli/cli.go, function printStatus. After the first Fprintf of 'run:', 'status:', 'mode:', 'graph:' and 'position:' lines, print a line 'name:     %s' (padded like the others). Add a function shownName(s *run.State) string in internal/cli (new file internal/cli/shownname.go, new) that calls runname.Shown with Rename: s.Name, Reference: s.Reference, Title: s.Title, Heading: runname.HeadingOfFile(s.Brief) and run.CurrentUser(), and falls back to runname.Fallback(s.ID, s.Graph); print it through metrics.Clean. The existing status tests that compare the whole output are updated only for the added line. Later tasks reuse shownName. New test file internal/cli/status_name_test.go (new).

## run-names-T008: Show the shown name in ygg board and ygg runs rm

- **Acceptance criteria:**
  - [ ] ygg board prints, for a card, the run id and the shown name of the run beside it, and has no search or new flag
  - [ ] ygg runs rm's plan lines ('run `<id>` (`<project>`), level ...') carry the shown name after the id; its decisions and flags are unchanged
  - [ ] A run whose run.json cannot be read shows the id alone and the command does not fail for that
- **Named test:** internal/tracker/board_name_test.go: TestBoardShowsRunName
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-names-T007

### What the plan says

Files: internal/tracker/local.go (Local.Board and WriteBoard) and internal/cli/runs.go (the plan print around the lines that start 'run %s (%s), level %s'; a helper that reads the name from run.LoadStateToRead). gungnir.Card has a Run field (the run id) and no name field, so do not change gungnir. Add a function ShownName(s *State) string in internal/run (new file internal/run/shownname.go) that holds the rule of task 7 (move it there; internal/cli's shownName calls it). In internal/tracker, change WriteBoard only through a new function WriteBoardNames(w, b, names map[string]string) that WriteBoard calls with nil, and add Local.RunNames() map[string]string (run id to shown name, from run.LoadStateToRead of each run id of the cards; an unreadable run has no entry). On the board line, put the run id and the name after the title only when the card has a run, cleaned with metrics.Clean and clipped. cli.board calls WriteBoardNames with Local.RunNames; --all does the same per project. In runs.go print the name next to the id of each plan line. Existing tests that pin the old board or plan text are updated only for the added text. New test file internal/tracker/board_name_test.go (new).

## run-names-T009: Give the run list entries their reference, title and shown name

- **Acceptance criteria:**
  - [ ] runview.ListRuns and List set RunListEntry.Reference and Title from run.json, and Name to the shown name (a rename, else 'reference title', else the first heading of the brief); when none of them exists Name is left out
  - [ ] The values are cleaned with metrics.Clean and an unsafe one (path, user name, over 80 characters) is not put in
  - [ ] A run.json written before this change lists as before, with no Reference, Title or Name
- **Named test:** internal/runview/list_runname_test.go: TestListEntryCarriesRunName
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-names-T002, run-names-T003

### What the plan says

File: internal/runview/list.go. type runRecord: add Brief, Reference, Title and Name string fields (json brief, reference, title, name). In listEntry(id, rec, lockPath): set e.Reference and e.Title (pointers) when non-empty and runname.Valid(.., run.CurrentUser()); set e.Name to runname.Shown(Inputs{Rename: rec.Name, Reference: rec.Reference, Title: rec.Title, Heading: runname.HeadingOfFile(rec.Brief)}, user) when it is not empty, else leave it nil. Reading the brief again on every list is not wanted: do it when readListed reads the run.json (the cache keeps the result with the record), so the brief is read only when run.json changed. A Brief path that is not an absolute path to a regular file gives no heading. Keep the existing Product, Leaf and Brief overrides in ListRuns. Check that internal/graphserve/dashboard.go's answerValid still validates the entries against the run-list schema. New test file internal/runview/list_runname_test.go (new), built on fixtures_test.go.

## run-names-T010: Show the name in the dashboard run list and search it by reference

- **Acceptance criteria:**
  - [ ] Each run row of the dashboard list shows entry.name when it has one, with the run id next to it; with no name the row shows what it shows today
  - [ ] A text filter in the run list matches a run by its reference (and by its name, title and id); two runs with the same reference are both listed, each with its own title and id
  - [ ] Names are set as text (textContent), never as HTML; there is no rename button
- **Named test:** internal/graphserve/runpage_runname_test.go: TestRunListShowsNameAndFindsByReference
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** run-names-T009

### What the plan says

Files in internal/graphserve/runpage/: page.js (function runItem builds each row: today it shows the id in span 'id' and the graph; show entry.name as the row's main text when present, with the run id next to it in the existing 'id' span, and keep the graph), runs.js (YggRuns: add a pure function match(entry, query) that is true when the lower-cased query is a substring of the entry's reference, name, title or id; an empty query matches all) and page.html (one labelled `<input type="search">` above the list; give it an aria-label). page.js applies YggRuns.match when it draws the list and keeps the filter text between refreshes. If the list has a search already, extend it instead of adding one; today page.js shows none. Every value reaches the page through make(...) and textContent. Add or extend the JS unit test beside internal/graphserve/testdata/runpage/ and the Go test file internal/graphserve/runpage_runname_test.go (new), following runpage_test.go and runpage_safety_test.go (which also check that an HTML name stays text). Do not edit tokens.css or page.css beyond a rule for the input that uses existing tokens.

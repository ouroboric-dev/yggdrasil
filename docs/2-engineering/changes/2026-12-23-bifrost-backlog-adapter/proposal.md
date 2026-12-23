---
title: "A tracker adapter for backlog.md: bifrost-backlog proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The accepted tracker adapters design puts every tracker behind one protocol and one adapter program. It names three adapters, and `backlog.md` comes first, because Ouroboric keeps its own work there (design §5.3, §5.6, order of work step 2). Today Bifrost holds no adapter: its architecture page says none is built yet, and the leaf has only a package comment. Gungnir already holds the protocol and the conformance suite, and Odin already has `ygg backlog`. Without `bifrost-backlog`, `ygg backlog` and `ygg run --item` have nothing to talk to for a `backlog.md` file. Backlog item B-529 asks for it.

## What changes

- A new program, `bifrost-backlog`, lives in `trackers/backlog/` of Bifrost. It reads one JSON request on standard input, writes one JSON answer on standard output, and exits, as the tracker adapter protocol (version 1) says.
- `describe` says the protocol version, the tracker type, which optional fields it fills, what it can do (comment, edit, change state, add, delete) and whether the tracker is public.
- `get` returns one item of the backlog file by its key, such as `B-529`. An item with no `Stage:` line is refused.
- `list` returns the items whose `Stage:` line holds one of the states asked for. It leaves out items with no `Stage:` line and says how many it left out.
- `add` appends a new item. Its key is the number on the file's `Next id: B-nnn` line, and the line is raised by one.
- When the file has no `Next id:` line, the first `add` writes one near the top, one above the highest item number in the file, and uses that number.
- `update` changes what the request holds: the title, the body, the `Stage:` line, and a `Report:` line for a comment. With an expected state, it changes nothing if the item is no longer in that state, and answers `moved`.
- `delete` removes the item's section and leaves the `Next id:` line as it is, so a deleted item's number is never given again.
- The program edits the file in the operator's working copy only. It never runs git; a person commits.
- The program passes Gungnir's tracker adapter conformance suite, run with `go test ./...` in Bifrost.
- Bifrost's architecture page stops saying that no adapter is built, and names `bifrost-backlog`.

## What does not change

- No other leaf changes: not Gungnir's item, protocol, schemas or conformance suite, and not Odin's `ygg backlog` or `ygg run --item`.
- The tracker adapter protocol stays version 1, with its operations, fields and nine error kinds as Gungnir defines them.
- Ouroboric's own `docs/2-engineering/backlog.md` is not edited by this change. Its `Stage:` lines and its `Next id:` line are a separate change, made by hand.
- The text of an item that a request does not touch stays byte for byte as it was, and so does the rest of the file.
- Bifrost's `guardrails.yaml` and the path it guards, `.github/workflows/**`, do not change.
- `go test ./...` and `go vet ./...` stay the leaf's build, test and lint commands, and they pass.
- No credential appears in any output of the program; the adapter for a local file needs none.
- Interfaces stay in Gungnir, never in Bifrost (the leaf's AGENTS.md).

## Leaves

The leaves the change expects to touch:

- integrations/bifrost

## Success criteria

- A test written before the program exists fails because there is no `bifrost-backlog`, and passes once it is built.
- Gungnir's conformance suite, run against `bifrost-backlog` with `go test ./...` in Bifrost, reports no failed case, and each skipped case is named.
- `add` on a file whose `Next id:` line says `B-600` creates item `B-600` and leaves the line saying `B-601`.
- `add` on a file with no `Next id:` line whose highest item is `B-563` creates item `B-564` and writes a `Next id: B-565` line near the top.
- After `delete` of an item, the `Next id:` line is unchanged and the next `add` does not reuse the deleted number.
- `get` of an item with no `Stage:` line answers an error and does not return the item.
- `list` leaves out items with no `Stage:` line and says how many it left out.
- `update` with an expected state that no longer matches the item's `Stage:` line changes nothing in the file and answers `moved` with the item's current state.
- Running any operation does not create a git commit or change the git index of the working copy.
- `go vet ./...` passes in Bifrost.
- No file outside `integrations/bifrost` is changed.

## Risks

- Bifrost's module has no dependency today. Using Gungnir's protocol types and conformance suite needs one, and the change's rules forbid a new module dependency unless the item asks for one (see q1).
- The request does not say how the program finds the file. The design says the operator's `scope` names the folder of the working copy, but not which file in it (see q2). A wrong guess makes the adapter unusable for Ouroboric.
- Odin refuses an adapter whose `describe` names a tracker type that differs from the project's `tracker.type`. If the word chosen here differs from what operators write, every request is refused (see q3).
- Writing the file can damage a hand-written backlog: a partial write, or a regex that cuts the wrong section. Ouroboric's backlog has over 500 items in two parts, Open and Done.
- Two branches that both `add` conflict on the `Next id:` line. The design accepts this; a person resolves it.
- B-525, B-526 and B-533 are marked open in the backlog, but their code is in Gungnir. If that code is not final, the adapter may need to follow later changes to the protocol or the suite.
- Ouroboric's backlog has no `Stage:` lines yet, so until the separate hand change lands, `get` refuses every item and `list` returns none from it.

## Decisions

- **Decided 2026-12-23:** The backlog file holds one `Next id: B-nnn` line near its top. `add` takes that number and raises the line; `delete` leaves it.
  So a deleted item's number is never given again. The request states it, after design §5.6.
- **Decided 2026-12-23:** A file with no `Next id:` line gets one from the first `add`, one above its highest item number.
  The request states it, so existing files work without a hand edit first.
- **Decided 2026-12-23:** The change touches only the leaf `integrations/bifrost`, and the `Stage:` and `Next id:` lines of Ouroboric's own backlog are left to a separate hand change.
  The request's rules say so.

## Open questions

- **q1:** May Bifrost add a module dependency on Gungnir, for the protocol types and the conformance suite? The item depends on B-525 and B-526, and the architecture page says Bifrost depends on Gungnir, but the item does not ask for the dependency in words, and the rules forbid one it does not ask for.
  (Who can answer: The founder, as owner of the backlog item.)
- **q2:** How does the program find the backlog file? Is the request's `scope` the path of the file itself, or the folder of the working copy (as design §5.4 says), and if a folder, which file in it (for Ouroboric, `docs/2-engineering/backlog.md`)?
  (Who can answer: The founder, or the author of the tracker adapters design.)
- **q3:** Which tracker type word does `describe` answer, and so the project writes in `umbrella.yaml` `tracker.type`: `backlog`, `backlog.md` or another?
  (Who can answer: The founder.)
- **q4:** Which state words may a `Stage:` line hold? Any word, with the project's stage map deciding, or a fixed set such as the six stage names? This decides when `update` answers `unknown_state`.
  (Who can answer: The founder, or the author of the tracker adapters design.)
- **q5:** Where does `add` put a new item: at the end of the file, or at the end of the Open part, as the backlog's own rules say for a person? And does an item's place (Open or Done) have any meaning for the adapter, or only its `Stage:` line?
  (Who can answer: The founder.)
- **q6:** How does the file keep the request ids that make `add` and comments idempotent (the same id twice leaves one item, or one `Report:` line edited in place)? A visible marker in the item, or something else?
  (Who can answer: The founder.)
- **q7:** What does `describe` say about whether the tracker is public: `unknown` (which counts as public, so private projects send less), or something the operator sets?
  (Who can answer: The founder.)
- **q8:** Which optional fields does the adapter fill (for example `url`, `depends_on`, from the item's `Depends on` text), and what is an item's permanent `ref`, given that a key is the only identity a `backlog.md` item has?
  (Who can answer: The founder, or the author of the tracker adapters design.)

## Notes

- The leaf `integrations/bifrost` holds only `doc.go`, `go.mod` (no dependencies), docs and `guardrails.yaml` today. There is no `trackers/` folder.
- The backlog marks B-525, B-526 and B-533 as open, but Gungnir already holds the tracker protocol (with `target`, `add`, `update`, `delete`) and the `trackertest` conformance suite, and B-544, B-527 and B-528 are marked done. The statuses look out of date; this proposal does not change them.
- The guarded path of Bifrost, `.github/workflows/**`, is not expected to change. If running the conformance suite in CI needs a workflow change, that stops for a person.
- The adapter needs no credential for a local file, but Odin still passes one variable, `YGG_TRACKER_TOKEN`, if the operator names one. The adapter ignores it.

---
title: Tasks for the run view's usage and write routes
status: draft
date: 2026-12-19
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the data and the writes the new run view needs

How every task works: it starts from its repository's `origin/main`, on a branch stacked on the open ones of that
repository; it writes its named test first and sees it fail; it runs the whole suite and pre-commit; it ends with one
pull request opened with `scripts/pr-open.sh`. A change to `gungnir/schema` stops at `guardrail-change`: the founder
approves it.

```text
DD-T01 ── DD-T02 ── DD-T03 ──┐
                             ├─ DD-T06
DD-T04 ── DD-T05 ────────────┘
```

## Task DD-T01: a node for a loop's implementer and checks (B-484 part 2)

Layer `gungnir`, `odin`. Size M. Depends on: nothing.

- [ ] **Test first:** a running loop's view has `<loop>-implementer` and `<loop>-checks` with their own state and time.
- [ ] Commit: `run view: a node for a loop's implementer and checks (DD-T01)`.

## Task DD-T02: `usage` in the contract

Layer `gungnir`. Size S. Depends on: nothing.

- [ ] **Test first:** a view with a `usage` on a node, an item, a run and a task validates; one without it validates;
  a negative figure is refused.
- [ ] Commit: `schema: usage on the run view's runs, nodes, items and tasks (DD-T02)`.

## Task DD-T03: the reader sums the ledger's usage

Layer `odin`. Size M. Depends on: DD-T01, DD-T02.

- [ ] **Test first:** two stages each get their own usage and the parts add up to `run.usage` with `unplaced`; a session
  replayed by a resume counts once; a local session reads cost 0 and `local_sessions` 1; a row with no session has
  no `usage`.
- [ ] Commit: `runview: usage for each run, node, item and task (DD-T03)`.

## Task DD-T04: the write routes

Layer `odin`. Size M. Depends on: nothing.

- [ ] **Test first:** a reject with no reason gets 422 and starts nothing; an approve at the pending gate starts one
  process; a gate other than the pending one, a run with no gate waiting and a held lock each get 409; a second
  answer while the first runs starts no second process; another origin gets 403; the routes that write are exactly
  these two.
- [ ] Commit: `graphserve: approve and reject routes (DD-T04)`.

## Task DD-T05: the answer's output

Layer `odin`. Size S. Depends on: DD-T04.

- [ ] **Test first:** a command that fails before its first ledger line leaves its words in the run's folder, and the
  run view shows them under the decide box.
- [ ] Commit: `runview: what an approve or reject printed (DD-T05)`.

## Task DD-T06: the page

Layer `odin`. Size S. Depends on: DD-T03, DD-T05.

- [ ] **Test first:** the Cost cell shows `money(usage)` for a row with usage, `~` for an estimate, and a dash for a row
  with none; Approve and Reject send the POSTs, Reject only with a reason; `DESIGN.md` no longer says the cost of
  a node is always a dash.
- [ ] Commit: `runpage: the Cost cell and the decide box send their answers (DD-T06)`.

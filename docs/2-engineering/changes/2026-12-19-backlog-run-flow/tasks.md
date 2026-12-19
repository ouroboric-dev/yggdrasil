---
title: Tasks for a backlog item to a merged change
status: draft
date: 2026-12-19
related: [proposal.md]
style: spec
---

# Tasks: a backlog item to a merged change

How every task works: it starts from `origin/main` of its repository, on a branch stacked on the founder's open ones in
that repository; it writes its named test first and sees it fail; it runs the whole suite and pre-commit; it ends with
one pull request opened with `scripts/pr-open.sh`. Every script has a header that says what it does, a test in
`scripts/tests/` with a fake `ygg`, `gh` and `as-bot.sh`, and a line in the table of the umbrella's `AGENTS.md`.

```text
BR-T01 ── BR-T02 ──┐
        └─ BR-T03 ── BR-T04 ── BR-T05 ── BR-T06 (founder's yes)
```

## Task BR-T01: `backlog-brief.sh`

Layer `ouroboric`. Size M. Depends on: nothing.

- [ ] **Test first:** an item is cut at its heading and the next; the brief holds the item verbatim and the preamble;
  an item with `Status: done` is refused; a `Where` that matches no leaf, or two, is refused with the leaves named;
  `--list` prints the open items that pass, each with its leaf, and the count it refused.
- [ ] The leaf of a `Where` is found by looking each path token up in `git ls-files` of the umbrella's leaves.
- [ ] Commit: `backlog-brief.sh: a change request from a backlog item (BR-T01)`.

## Task BR-T02: `ygg-backlog-run.sh`

Layer `ouroboric`. Size M. Depends on: BR-T01.

- [ ] **Test first:** it refuses a `ygg` whose build facts do not name the released commits; it makes a fresh clone at
  the pin and never touches the working copy; it starts `ygg run --graph voluspa/change` with the brief and the
  config, `--dry-run` starts nothing; it prints the stop and the command to approve, and approves nothing.
- [ ] Commit: `ygg-backlog-run.sh: a run on one backlog item (BR-T02)`.

## Task BR-T03: `ygg-run-prs.sh`, phase 1

Layer `ouroboric`. Size L. Depends on: BR-T01.

- [ ] **Test first:** from a finished run folder it pushes the leaf's commits as a branch and opens one pull request on
  the leaf through `pr-open.sh`; the body holds the proposal, the checks, the findings and the cost, and each
  `guardrail-change` approval with its paths and note; a run that is not done is refused; a second pull request in
  the same repo is stacked on the first.
- [ ] Commit: `ygg-run-prs.sh: the leaf's pull request (BR-T03)`.

## Task BR-T04: `ygg-run-prs.sh --after-merge`

Layer `ouroboric`. Size M. Depends on: BR-T03.

- [ ] **Test first:** it refuses while the leaf's pull request is open; once it is merged it opens the umbrella's
  pull request with the change folder's documents and the pointer at the leaf's merged `origin/main`, never at a
  commit of the run.
- [ ] Commit: `ygg-run-prs.sh: the umbrella's pull request after the merge (BR-T04)`.

## Task BR-T05: the free smoke through the scripts

Layer `ouroboric`. Size M. Depends on: BR-T02, BR-T04.

- [ ] The change smoke's fixture runs through `ygg-backlog-run.sh` and both phases of `ygg-run-prs.sh`, with local bare
  remotes and a fake `gh`, on a real engine. It ends with the pointer at the remote leaf's `main`.
- [ ] Commit: `the backlog smoke (BR-T05)`.

## Task BR-T06 (founder): the pilot

Depends on: BR-T05, and the founder's yes.

- [ ] **founder:** pick an item from `backlog-brief.sh --list`, the smallest one.
- [ ] Run it on the local models, then read the proposal and plan gates, and merge the pull requests.
- [ ] Write what the pilot showed in the journal, and fix the scripts or the graph before a second item.

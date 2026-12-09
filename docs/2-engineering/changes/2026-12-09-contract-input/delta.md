---
title: Delta for the web leaf's API contract input
status: accepted
date: 2026-12-09
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §4.2, §9.4 and §9.5

Every requirement here follows the recommendation of its question in the proposal (Q1 to Q7). The founder chose
the change on 2026-12-09. The v0 spec holds this delta once CI-T07 folds it.

## §4.2 The web realm graph

**Modified**, **typed nodes**: the built-in sources gain `api_contract` (the contract of the leaf that the task's
leaf consumes, below; for a loop node and its reviewers).

**Added**, **the API's contract**:

- A loop node and its reviewers MAY declare the input source `api_contract`. No other node MAY declare it. The
  `software` graph declares it for the task loop's implementer only (Q5).
- Odin MUST fill it, for a session of a leaf whose realm keeps a copy of a consumed leaf's contract
  (`leaf.contract_copy`, §9.4), from the one leaf that the task's leaf consumes (its `consumes` in the project's
  umbrella) whose realm owns a contract (`leaf.contract`, §9.4).
- Odin MUST read that file at the commit that the project's umbrella records for the consumed leaf: the commit the
  acceptance snapshot takes it at. It MUST NOT read the leaf's working copy or the run's branch (Q1).
- Odin MUST NOT give a link, a folder or a file over 4 MiB.
- Odin MUST write the file to `.ygg-inputs/api_contract/openapi.yaml` in the session's leaf, MUST NOT commit it, and
  MUST remove it after the session, as it does for the other inputs in a leaf. The prompt MUST NOT hold the
  contract's text.
- The section MUST name the consumed leaf, its file, the recorded commit and the path of the leaf's copy, and MUST
  say to copy the file whole over the copy and never to retype it.
- When there is no contract to give, the section MUST say so and why, and Odin MUST write no file: the leaf's realm
  keeps no copy; the leaf consumes no leaf whose realm owns a contract, or more than one (Q4); or the recorded commit
  holds no regular file at that path (Q6). The node MUST NOT fail for any of these.

## §9.4 Pack layout

**Added**, **the contract and the copy**:

- A build realm's `pack.yaml` MAY name in `leaf.contract` the contract file that its leaf owns, relative to the
  leaf. `helheim-go` names `openapi.yaml`.
- A build realm's `pack.yaml` MAY name in `leaf.contract_copy` the copy that its leaf keeps of a consumed leaf's
  contract (`path`, relative to the leaf) and the check of its ladder that compares the copy with that contract
  (`check`). `midgard-react` names `contracts/api.openapi.yaml` and `contract`.
- Each path MUST be inside the leaf and MUST be a regular file of the realm's template. The check MUST be in
  `leaf.checks`. A pack that breaks one of these MUST NOT load.
- The implementer prompt of a realm that keeps a copy MUST say to copy the file of the input `api_contract` whole
  over the copy when the input names one, and never to retype it.

## §9.5 The check ladder

**Modified**, **rung 3, contract**: OpenAPI lint; for a leaf that keeps a copy of a consumed leaf's contract, the
copy compared with that contract (below); generated client up to date; `oasdiff` breaking-change detection (feeds
the impact index and `pointer-contract`).

**Added**, **the copy compared with the contract it follows** (Q2, Q7):

- Before the command of the check that `leaf.contract_copy.check` names, Odin MUST empty the leaf's input folder and
  write the file of §4.2 to `.ygg-inputs/api_contract/openapi.yaml`, and MUST remove the folder after the command.
  When §4.2 gives no file, Odin MUST write none.
- When the file is there, the check MUST run the acceptance run's comparison: `oasdiff breaking` with the copy as
  the old contract and the file as the new one, failing on an error.
- A break MUST fail the check with the acceptance run's message, with the paths of the leaf: the API's contract
  breaks what the web app's copy of it promises; copy the file to the copy, run `npm run gen:api`, and fix what it
  breaks. The failure MUST carry the last 3000 bytes of oasdiff's report, the bound of a check's log in a finding
  (`checks.TailBytes`); the log MUST hold the whole report.
- When the file is not there, the check MUST say that it has nothing to compare with, and MUST NOT fail for it. The
  acceptance run of the pointer move compares as before.

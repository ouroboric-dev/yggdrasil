---
title: The web leaf gets the API's contract as an input
status: accepted
date: 2026-12-09
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-08-review-loop/proposal.md]
style: direction
---

# Change proposal: the web leaf gets the API's contract as an input

## Bottom line

A web task's implementer cannot see the API leaf's contract, so it retypes its copy of it, and only the acceptance
run of the pointer move finds a copy that promises more than the API keeps. This change gives the web leaf the
API's contract as an input:

1. **Odin copies the API leaf's contract into the web leaf's input folder**, as the project records it: for the
   implementer's session, which declares the new input `api_contract`, and for the contract rung of the ladder.
2. **The web leaf's contract rung compares the copy with that file**, with the same oasdiff comparison and the same
   message as the acceptance run. A broken copy fails in the loop, at rung 3, not after the last review.
3. **The web implementer's prompt says to copy the file, never to retype it.**
4. **The realms say which file is the contract and which is the copy** (`leaf.contract` and `leaf.contract_copy` in
   `pack.yaml`); the project's `consumes` says which leaf the web leaf reads. Odin hard-codes no path of a realm.

A project with no API leaf works as before: the web leaf gets no contract, the section of the input says why, and
the rung compares nothing, as the acceptance run skips its oasdiff step.

**The founder chose this change on 2026-12-09** after the paid rebuild of that night. Seven sub-decisions came up
in the build. Each is a question at the end, with the recommendation that was built. No sandbox rule, approval
point or write access changes: Odin copies a committed, read-only file into a folder it already writes for the
session and removes after it.

## Why

The facts are from task T016 of the paid rebuild `20261209-014714-8f75c8`, as the operator read its ledger, and
from the code of `odin`, `midgard-react` and `helheim-go`.

- **The web sandbox holds the web leaf only.** The API's contract is `repos/api/openapi.yaml`. The web leaf keeps a
  copy at `repos/web/contracts/api.openapi.yaml` and generates its types from it (`npm run gen:api`). The
  implementer's prompt says to copy the task's contract text into the copy; it has no way to see the API's file.
- **T016 retyped the copy, and the copy lost a rule.** The copy lost `minLength: 8` on the `password` of
  `POST /api/auth/signup`. The API kept it, so the copy promised the browser that a shorter password is accepted.
- **The loop's contract rung could not see the break.** `web-contract.sh` lints the copy, checks the generated
  types and lists the copy's changes since the task started. It has no API contract to compare with.
- **Only the acceptance run compares the two.** `accept-e2e.sh` holds every leaf in a snapshot and runs
  `oasdiff breaking` with the copy as the old contract and the API's file as the new one. In T016 it ran after 12
  checks and 3 reviews, refused the pointer move, and the task then spent 6 attempts on the refusal without the
  file it had to match.

## The design

### The input

- A new built-in source, `api_contract` (gungnir). Only a loop and its reviewers may declare it, as with
  `screens`: it is a file in the leaf.
- The `software` graph declares it for the task loop's implementer. The reviewers do not declare it (Q5).
- Odin fills it for a session of a leaf whose realm keeps a copy (`leaf.contract_copy`):
  - The leaf is the task's leaf. The leaves it consumes are its `consumes` in the project's umbrella, which the
    spec stage writes (`repos/web` consumes `repos/api`).
  - The contract is the file that the consumed leaf's realm names in `leaf.contract` (`helheim-go`:
    `openapi.yaml`). Exactly one consumed leaf must own a contract (Q4).
  - Odin reads the file at the commit that the project's umbrella records for that leaf: the commit the acceptance
    snapshot takes it at, never the API leaf's working copy or the run's branch (Q1). It refuses a link, a folder
    and a file over 4 MiB.
  - Odin writes it to `.ygg-inputs/api_contract/openapi.yaml` in the leaf, the folder that the leaf's git ignores
    and that Odin empties before and removes after the session (as for `ui-design` and `screens`). The section
    names the consumed leaf, its file, the commit and the copy, and says to copy the file whole and never retype
    it. The contract's text is not in the prompt.
- With no contract, the section says why, in one line: the realm keeps no copy; the leaf consumes no leaf whose
  realm owns a contract, or more than one; or the recorded commit holds no such file (Q6).

### The rung

- The realm names the rung that compares: `leaf.contract_copy.check` (`midgard-react`: `contract`).
- Before that rung's command, Odin empties the leaf's input folder and writes the same file to
  `.ygg-inputs/api_contract/openapi.yaml`, and removes the folder after the command, as it does with the prototype
  pages for the capture rung (Q2). A file the implementer left there is gone before the rung starts.
- `web-contract.sh`, after the lint and before the generated types, runs
  `oasdiff breaking contracts/api.openapi.yaml .ygg-inputs/api_contract/openapi.yaml --fail-on ERR` when the file is
  there. A break fails the rung with the acceptance run's words, adapted to the leaf: "the API's contract breaks
  what the web app's copy of it promises. Change the web app to the API's contract: copy
  .ygg-inputs/api_contract/openapi.yaml to contracts/api.openapi.yaml, run npm run gen:api, and fix what it
  breaks." The failure carries the last 3000 bytes of oasdiff's report under those words, the bound Odin gives a
  check's log in a finding (Q7); the log holds the whole report.
- With no file, the rung prints that it has no API contract to compare with and goes on as before.

### The realms

- `helheim-go`: `leaf.contract: openapi.yaml`.
- `midgard-react`: `leaf.contract_copy: {path: contracts/api.openapi.yaml, check: contract}`, the rung above, and
  one paragraph of the implementer's prompt: when `api_contract` names a file, copy it whole over the copy, never
  retype it, then `npm run gen:api`; the task's contract text says which operations the task uses.
- gungnir checks each path: a path inside the leaf and a regular file of the realm's template; and the check: a
  rung of `leaf.checks`.

## What does not change

- The acceptance run of a pointer move, its oasdiff step and its message. It stays the last word.
- The sandbox: no new mount, no new write access for any session. The web session does not see the API leaf. Odin
  reads a committed file of the API leaf on the host and copies it into the web leaf's ignored input folder, as it
  copies the UI design and the screens' pictures today.
- No approval point, gate, cap or mode. The pointer-contract gate and the impact index are as they were.
- `helheim-go`'s checks, and the API implementer's prompt. The API leaf is never written.
- A project with no API leaf, and a web leaf whose task does not touch the contract.

## How it is proved

- Every repository proves its part with scripted sessions and stand-in tools, for free (`tasks.md`).
- The engine test runs an API loop that changes its working copy and a web loop: the web implementer, its reviewer
  and its contract rung each find the API's recorded file, not the API task's change, and nothing of it is
  committed. A second test gives a web leaf with no API leaf, and one whose API leaf has no contract yet, no file,
  even when its implementer planted one.
- Then a rebuild on a replay of the same plan (paid: the founder's yes and a cap when it is due, CI-T09). Wanted: no
  acceptance refusal for a copy that lost a rule, and a contract failure, when one comes, at rung 3 of the task's
  first attempt.

## Questions for the founder

The founder chose the change on 2026-12-09. These came up while it was built; each holds the recommendation that
was built. **The founder accepted every recommendation in the review of this pull request.** Q4 and Q5 each get a
follow-up (`tasks.md`), and Q7 a cap: the finding carries the last 3000 bytes of oasdiff's report.

- **Q1. Which version of the API's contract?** Recommended and built: the file at the commit the project's umbrella
  records for the API leaf, which is what the acceptance run compares with. Other way: the API leaf's working copy or
  the run's branch, which may hold a task not yet accepted.
- **Q2. How does the rung find the file?** Recommended and built: a fixed path in the leaf's input folder,
  `.ygg-inputs/api_contract/openapi.yaml`, written for that command alone. It works with and without a sandbox.
  Other way: a variable that names the file (as `YGG_SCREENS` does), which a command run on the host cannot get.
- **Q3. Where is the mapping of contract and copy?** Recommended and built: in the realms' packs (`leaf.contract`,
  `leaf.contract_copy`) and the project's `consumes`. Other ways: the impact index, whose copy edges are guesses by
  title; or the paths that `accept-e2e.sh` hard-codes (`repos/api`, `repos/web`), written into Odin.
- **Q4. A web leaf that consumes two leaves that own a contract?** Recommended and built: no input, with the reason
  in the section; the acceptance run still compares. Other way: the node fails, which would stop a product that
  works today. The `software` graph allows only `repos/web` and `repos/api`, so neither happens there yet.
- **Q5. Do the reviewers get the file?** Recommended and built: not yet. The source allows it; the graph declares it
  for the implementer only. The rung's result reaches the reviewers already.
- **Q6. A recorded commit with no contract file (the API's first task has not landed)?** Recommended and built: no
  input, with the reason; the rung compares nothing. Other way: the node fails.
- **Q7. One failure with the acceptance run's words, or one failure for each break?** Recommended and built: one
  failure that holds the words and oasdiff's report under them, so the instruction reaches the implementer as its
  finding. The acceptance run's typed result keeps one failure for each break.

## Size

Five pull requests, one in each of `gungnir`, `odin`, `voluspa`, `helheim-go` and `midgard-react`, and this one:
four small and one medium (`odin`). The four after `gungnir` pin `gungnir` to its branch commit and wait as drafts
until `gungnir` merges; each then moves its pin to `gungnir`'s main. One paid run at the end, with its own yes and
cap.

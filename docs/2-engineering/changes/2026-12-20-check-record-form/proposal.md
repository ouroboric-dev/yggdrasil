---
title: "Check records carry their form proposal"
status: draft
date: 2026-12-20
related: []
---

## Why

The scoped checks design runs a check in a scoped form on most attempts. Today a check record has no form. A land with recheck: changed would take a scoped pass for a full one and skip the full run. Also, the record of a full pass is dropped when the next commit is checked, so the full pass is lost. Nothing reports how often a scoped pass was later refused by a full run. This change closes those three gaps before any scoped form exists.

## What changes

- A check record names the form the check ran in: full or scoped. A record with no form reads as full, so runs saved before the change load as they were.
- The loop writes the form of each record from the form the check ran in. Every check runs full until a later item sets the scope, so every new record is full.
- A land with recheck: changed keeps only records of form full. When the only record of a check is scoped, the land runs that check.
- A record of form full stays with its commit until the run ends. It stays beside the latest record kept for the check, and the check of the next commit does not drop it.
- The check_result event's note names the form the check ran in.
- ygg metrics prints the number of attempts whose check passed in a scoped form and was refused by a full run of the same leaf later in the run. It prints 0 when the run has no scoped run.

## What does not change

- A run with only full forms behaves as before: the same checks run, the same records are kept for a land, and the same lands happen.
- A run saved before the change loads, and its records read as full.
- The conditions under which a land keeps a record stay as they are: same commit, same main, same realm, design, contract and bound variables, and the recheck time limit.
- The approval points, the hard stops of a land and every other guardrail stay as they are. No guardrail is weakened.
- The other figures that ygg metrics prints, and its JSON output for them, stay as they are.
- No other leaf, library, realm or the umbrella changes. No module dependency is added.
- The scoped checks design itself does not change, and no scoped form is introduced. A later item sets the scope.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A check record has a form, and a record with no form is read as full.
- A test shows a land with recheck: changed runs its checks when the only record is scoped, and that test failed before the change for that reason.
- A test shows a full record of one commit is still held after the check of the next commit.
- A land with recheck: changed keeps a full record as before and does not run that check again.
- The check_result event's note names the form.
- ygg metrics prints the count of scoped passes later refused by a full run of the same leaf, and prints 0 for a run with no scoped run.
- The existing tests of odin pass unchanged, which shows a run with only full forms behaves as before.
- No file outside the odin leaf is edited.

## Risks

- The land step (internal/engine/land.go) is a path the leaf's guardrails guard. The change to which records a land accepts must stop the run for a person. The proposal does not plan around that stop.
- Tests pin the old behaviour of keeping only the latest commit's records, for example in the run and engine checked tests. They will need to change, and the change must not weaken what they guard.
- Holding full records beside the latest ones grows the run record. An old run's file must still load.
- Keeping full records for older commits could let a land accept one by mistake. The land must still require the head commit, main and inputs to match.
- The new metrics figure depends on a scoped form that does not exist yet. It can only be tested with records made by hand, and may be wrong when a real scoped form arrives.

## Decisions

- **Decided 2026-12-20:** The proposal touches the odin leaf only.
  The request names three files in odin, and its rules say to change that one leaf.
- **Decided 2026-12-20:** A record with no form reads as full, and every new record is full for now.
  The request says absent reads as full and that every check runs full until a later item sets the scope.
- **Decided 2026-12-20:** The land accepts only full records.
  The request says a scoped pass must not stand for a full one, as the scoped checks design says in its section 5.5.

## Open questions

- **q1:** The land step is a guarded path, so a change there stops the run for a person. Who approves that change, and may the run continue after approval?
  (Who can answer: The owner of the odin leaf)
- **q2:** How many full records may be held for older commits? The request says until the run ends, so the count grows with each commit checked. Is that bound acceptable?
  (Who can answer: The owner of the odin leaf)
- **q3:** Where does ygg metrics print the new figure, and what does it call it: in the text output only, or in the JSON record and the comparison between runs too?
  (Who can answer: The requester of B-494)

## Notes

- The code map of 2026-12-20 that the request cites was not looked for. The claims were read in the files named by the request: state.go, loop.go, land.go and the scoped checks design, section 5.5.
- The design also says the ledger records each full-form run and that the pull request script refuses a run with no full record. The request does not ask for these, so this proposal leaves them out.

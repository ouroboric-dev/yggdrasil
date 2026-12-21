---
title: "Name a run so a person can find it proposal"
status: draft
date: 2026-12-21
related: []
---

## Why

Today the dashboard lists a run by its id, its graph and the first characters of its brief. Every change-graph brief begins the same way, so runs look alike and a person cannot find one. This is Odin's part of backlog item B-499. Gungnir's part (the factory configuration's run_name field and the optional reference, title and name in the run list and the run record) is already merged. Odin must now read those fields, store them, and show a name.

## What changes

- Odin's pin on Gungnir moves to the merged Gungnir commit that holds run_name. This is the first task, done alone, with no other work.
- A run gets a name made of a reference and a title. The reference comes from applying the operator's run_name.reference.pattern (one capture group) to the first heading of the brief. The title is the proposal's title.
- One shown name is used everywhere: a person's rename; else 'reference title' once the proposal step has ended (or the one that exists); else the first heading of the brief; else what is shown today (the date and the graph).
- A name is one line of plain text, at most 80 characters, with no control character. A reference, title or rename that holds a path (a / or \, a leading ~, a drive prefix such as C:) or the operator's user name is not kept in the name, and the run shows the next fallback.
- The run record keeps optional reference (stored when the run starts), title (stored when the proposal step ends) and name (a person's rename). The run index lines carry them as optional fields.
- The dashboard run list shows the shown name with the run id next to it. Its search also finds a run by its reference. Two runs with the same reference are both listed, each with its own title and id.
- ygg status `<run-id>` prints a new line `name: <shown name>`. ygg runs and ygg board show the shown name too. The board shows it beside the run id and is not searchable.
- A new command, ygg runs rename `<run-id>` `[<name>]` [--project `<dir>]`, sets a person's name. It prints 'renamed `<run-id>`'. An empty name clears it, brings back the computed name, and prints 'cleared `<run-id>`'.

## What does not change

- The run record's schema version and all its existing fields stay. The new fields are optional. Runs already recorded still load and work.
- A run index line without the new fields still loads and shows the fallback name.
- ygg runs keeps only rm and the new rename. It gets no new list form. Its rm behaviour is unchanged. All other lines of ygg status stay.
- The dashboard gets no rename button. The board gets no search.
- A brief with no heading gives no reference. There is no fallback to the first non-empty line.
- No other leaf, library, realm or the umbrella is edited. No module dependency is added.
- No guardrail is weakened: the approval points, sandbox settings, policies, rulesets and security tests stay. Paths that the leaf's guardrails.yaml guards (for example the gates, the ledger, the lock and the land code) are not planned to change.
- The factory configuration and the run list formats owned by Gungnir stay as merged.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- Odin's go.mod pins the merged Gungnir commit that holds run_name, and this move is a separate first task with no other change.
- With the pattern ^Change request from backlog item (B-[0-9]+), a run whose brief begins 'Change request from backlog item B-499: ...' has the reference B-499.
- Before the proposal step ends, the dashboard, ygg status, ygg runs and ygg board show the first heading of the brief for that run.
- After the proposal step ends, they show 'reference title'.
- A rename makes all four show the person's name, and ygg runs rename with an empty name restores the computed name.
- ygg runs rename prints 'renamed `<run-id>`' or 'cleared `<run-id>`' as it applies.
- A name with a / or \, a leading ~, a drive prefix, the process's user name, a control character or more than 80 characters is refused or not kept, and the next fallback is shown.
- ygg status `<run-id>` prints a 'name: ...' line and its other lines are as before.
- The dashboard search finds a run by its reference, and two runs with the same reference are both listed with their own title and id.
- A run index file written before this change loads, and its runs show the fallback name.
- Each new test was seen to fail for the reason the item gives before the code was written, and the whole test suite passes.

## Risks

- Moving the Gungnir pin may bring other Gungnir changes between the old and the new commit, and may break builds or tests in Odin.
- Existing tests may pin the old list text, the old status output or the old board text, and must be updated only as the request needs.
- Other code may read the run index lines or run records strictly, and may reject the new optional fields.
- A name shown in the dashboard comes from a brief or a proposal, so it must be escaped as untrusted text.
- The run record code or the status code may sit near a guarded path. A change to a guarded path stops the run for a person.
- A user name that is very short (for example 'a') could hide many names if matched as a substring.

## Decisions

- **Decided 2026-12-21:** Odin's part is done in the leaf engine/odin only, with the pin move first and alone.
  The request fixes the scope and the order of the work.
- **Decided 2026-12-21:** The reference comes only from the first heading of the brief, with no other field.
  The founder decided that it is enough.
- **Decided 2026-12-21:** Renaming is only by ygg runs rename, with no dashboard button, and the board is not searchable.
  The founder decided so for this change.

## Open questions

- **q1:** How is the operator's name matched in a name: as a whole word, or anywhere in the text, case-sensitive or not?
  (Who can answer: The founder)
- **q2:** When a rename is refused (path, user name, control character, over 80 characters), should the command fail with an error, or keep it silently out of the name? The request says 'not kept'.
  (Who can answer: The founder)
- **q3:** If a reference or title is too long (over 80 characters together), is the name cut or dropped to the next fallback?
  (Who can answer: The founder)

## Notes

- I read only parts of engine/odin (go.mod, guardrails.yaml, the layout of internal/cli and runindex) and found Gungnir's run_name tests in engine/gungnir. I did not check the exact Gungnir commit to pin; the project lists engine/gungnir at ec080c0f94cbb2bf085b34627d3ef9727edd9391, and the later task should confirm it holds run_name.
- Odin's go.mod now pins Gungnir at v0.0.0-20261220191449-5102f046bdd8.

---
title: "Odin's comments name the new ygg commands proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

B-538 and B-539 renamed the ygg commands. For example, `ygg approve` became `ygg run approve` and `ygg status` became `ygg view status`. The table is in docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md. B-539 fixed every message, help text and doc a person reads. Odin's Go comments still name the old commands. A person or an agent who follows such a comment runs a command that no longer exists. Today odin's old-names test (TestNoTextNamesAnOldCommand in internal/cli) reads string literals, the page files and four docs. It does not read comments, so nothing stops an old name from coming back in one.

## What changes

- Each Go comment in odin's internal/ and cmd/ folders, test files included, that names an old command now names its new one. Examples: `ygg status` becomes `ygg view status`, `ygg approve` becomes `ygg run approve`, `ygg runs rm` becomes `ygg run rm`, `ygg pin` becomes `ygg library pin`, `ygg starter` becomes `ygg project init`, `ygg deps` becomes `ygg project deps bump`, and a bare `ygg dashboard` becomes `ygg dashboard serve`.
- Odin's old-names check also reads Go comments in internal/ and cmd/, test files included. It now fails when a comment names an old command, and the leaf's test run reports it.
- Today about 30 comments in internal/cli (for example board.go, doctor.go, leftovers.go, score.go and runview_test.go), plus one comment each in internal/run/prepare.go and internal/services/services.go, name old commands. After the change, none do.

## What does not change

- Every message, help text, string literal and doc that B-539 already fixed stays as it is.
- The tests that check old names are refused or absent keep their old-name strings as data: internal/cli/oldnames_test.go, the alias cases in internal/cli/cli_test.go, internal/engine/gates_test.go and internal/runclean/plan_test.go.
- `ygg runs rename` is still a command. Comments that name `ygg runs` for it stay, and so do comments where `ygg` means the program, not a command (for example "a killed ygg" or "ygg runs one command" for the test helper).
- The dated records under .impeccable/records and the plans stay as they are, because they are history.
- The fixture waiting-contract-gate (versions 1 and 2) under testdata/impeccable/fixtures stays byte for byte as it is. Its run.json pins the sha256 of its graph.yaml. Its gate files are a recorded run's output, and no test compares their text.
- No code behaviour, command, flag, exit code or output changes. Only comments and the old-names test change.
- No file that odin's guardrails.yaml guards is edited. The old names found are in internal/cli, internal/run and internal/services, and none of these is guarded.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- The extended old-names test fails on odin as it was before the change and names at least one comment that holds an old command, such as `ygg status` in internal/cli/runview_test.go.
- After the change, `go test -run '^TestNoTextNamesAnOldCommand$' ./internal/cli/` passes in engine/odin.
- After the change, `go test` passes in every package whose files changed, and so does `go vet ./...` in engine/odin.
- No Go comment in engine/odin/internal or engine/odin/cmd matches the old-names pattern of internal/cli/oldnames_test.go.
- The diff touches only Go files under engine/odin, and only their comments, except for the test change in internal/cli/oldnames_test.go.
- No file under engine/odin/testdata or engine/odin/.impeccable/records is changed.

## Risks

- Comments in test files hold the old names on purpose next to the tests that check them, for example a comment that explains a refusal. The extended check could flag them. Each such comment must be reworded so it still makes sense, and the check must not be weakened to let it pass.
- The old-names pattern does not catch every old form. `ygg run <graph>` was the old way to start a run (now `ygg run start`), and `ygg run` is also the new group name, so a pattern cannot tell the two apart. Comments with this form can stay wrong.
- If the waiting-contract-gate fixture's graph.yaml were edited, its sha256 would no longer match the graph_sha256 pinned in the fixture's run.json, and the fixture would break.
- internal/cli is a large package. AGENTS.md asks that every new top-level test calls t.Parallel(), or internal/testguard fails the unit check.

## Decisions

- **Decided 2026-12-23:** The change stays in the leaf engine/odin and edits only comments and the old-names test.
  The request names one module and says to do the item and nothing else.
- **Decided 2026-12-23:** The failing test comes first. Odin's existing old-names check is extended to Go comments, and it fails on the old comments before they change.
  The request says to write the failing test first and to see it fail on the old name.
- **Decided 2026-12-23:** The fixtures under testdata stay unchanged.
  The request says to change a fixture only with the test that compares it, and to leave the rest. No test compares the old names in waiting-contract-gate, and the sha256 in its run.json pins its graph.yaml.
- **Decided 2026-12-23:** Dated records under .impeccable/records and plans stay unchanged.
  The request calls them history.

## Open questions

- **q1:** The fixture waiting-contract-gate (versions 1 and 2) holds gate files that say `ygg approve` and `ygg reject`, and a graph.yaml comment that says `ygg review`. The engine now writes `ygg run approve` in a gate file. Should the fixture be captured again, with a new version that shows the new names, or should it stay as a recording of an older run? This proposal leaves it as it is.
  (Who can answer: The owner of odin's Impeccable fixtures (the graph editor's maintainer).)
- **q2:** Should comments that use `ygg run <graph>` for starting a run be changed to `ygg run start`? The old-names check cannot catch them, so this proposal does not include them.
  (Who can answer: The owner of odin, or whoever owns backlog item B-555.)

## Notes

- The request names internal/engine and internal/runclean. In the copy, their Go comments name no old command. The old names there are string literals in gates_test.go and plan_test.go, and those tests check that the old names are absent. So these two packages may need no change.
- Old names were found only in comments under internal/cli, internal/run (prepare.go) and internal/services (services.go). The list in this proposal comes from a search of the copy at engine/odin commit 9a357cc.
- The old-names check today skips testdata folders and .impeccable/records. The extended check keeps both skips.

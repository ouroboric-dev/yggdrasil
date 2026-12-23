---
title: "Gungnir names the new ygg commands in its comments, schema text and docs proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

B-538 moved the callers to the new ygg command groups, and B-539 removed the old names from ygg. Gungnir's own text still names the old commands: `ygg retry`, `ygg score`, `ygg deps bump`, `ygg metrics`, `ygg status` and `ygg review`. A person or an agent who follows that text runs a command that no longer exists. The new names are in the table of the proposal docs/2-engineering/changes/2026-12-21-ygg-commands-from-scripts/proposal.md.

## What changes

- The comment on the event `task_retried` in event.go says `ygg run retry` instead of `ygg retry`.
- The comment on the event `deps_bump` in event.go says `ygg project deps bump` instead of `ygg deps bump`.
- The comment on the event `judged` in event.go says `ygg run score` instead of `ygg score`.
- The comment in schema/decisions.go on the judgement Odin writes says `ygg run score` instead of `ygg score`.
- The comment in schema/event_test.go on a given-up task taken up again says `ygg run retry` instead of `ygg retry`.
- Two descriptions in schema/run-record.schema.json (the record's top-level description and the 'Null when there are none' description) say `ygg view metrics --json` instead of `ygg metrics --json`.
- The comment on `RunViewLoop` in schema/run_view.go says `ygg view status` instead of `ygg status`.
- docs/architecture.md says the ledger fields are what `ygg view metrics` reads, instead of `ygg metrics`.
- The comment above the test of what metrics reads in docs_test.go says `ygg view metrics` instead of `ygg metrics`.
- The comment in the graph fixture schema/testdata/parts/graph.yaml says `ygg run review` shows the screens, instead of `ygg review`.
- A new test in gungnir fails when one of these files names an old command. It is written first and fails on the old names before the text is changed.

## What does not change

- The event names and their values (`task_retried`, `deps_bump`, `judged` and the rest) stay as they are.
- The fields, types, required lists and bounds of run-record.schema.json stay as they are. Only description text changes.
- The graph fixture schema/testdata/parts/graph.yaml keeps its nodes, edges and every key. Only the one comment changes, so the test that resolves it to itself still passes.
- docs/architecture.md still names everything the existing docs tests ask for: `dispute_ignored`, `ygg.finding.origin`, `ygg.routing.bench`, `ygg.routing.baseline`, `ygg.routing.threshold`, `ygg.factory.version` and the rest.
- Dated records under .impeccable/records and the plans stay as they are. They are history.
- Prose that already reads right, such as 'when ygg run runs' in the process package, stays as it is.
- No other leaf, library, realm or the umbrella changes. No module dependency is added.
- The guardrails in gungnir's guardrails.yaml stay as they are.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A search of gungnir's files, outside .impeccable/records and plans, finds none of `ygg retry`, `ygg score`, `ygg deps bump`, `ygg metrics`, `ygg status` or `ygg review` used as a command name.
- Each place listed under Changes names the new command from the table in the 2026-12-21 ygg-commands-from-scripts proposal.
- The new test failed on the old names before the text changed, and passes after.
- Gungnir's checks pass, with the tests that already exist among them.
- The diff touches only files in engine/gungnir, and in run-record.schema.json it changes only description strings.

## Risks

- schema/decisions.go, schema/event_test.go, schema/run-record.schema.json, schema/run_view.go and schema/testdata/parts/graph.yaml are under `schema/**`, which gungnir's guardrails.yaml guards. The run stops for a person to approve those edits. That stop is expected.
- The graph fixture is a copy of the voluspa software graph. Odin's graphserve views and impeccable fixtures carry the same 'ygg review shows them' comment. After this change the fixture's comment no longer matches those copies. If a check compares the comment text, it will fail.
- run-record.schema.json is a published contract. Odin may embed it or compare it in a parity test. A description change is expected to be safe, but a byte-for-byte comparison elsewhere would see it.
- A test that searches for old names could catch text that only looks like an old name, such as 'ygg run runs'. It must match command names only.

## Decisions

- **Decided 2026-12-23:** Change only the leaf engine/gungnir, and only the text that names old commands.
  The change request limits the change to that one leaf and to the item.
- **Decided 2026-12-23:** Leave the dated records under .impeccable/records and the plans as they are.
  The item says they are history and stay.
- **Decided 2026-12-23:** Take the new names from the table in the 2026-12-21 ygg-commands-from-scripts proposal: retry and score and review under `ygg run`, metrics and status under `ygg view`, deps bump under `ygg project`.
  The item names that table as the source of the new names.
- **Decided 2026-12-23:** Write a failing test first that names the old commands.
  The rules of the change ask for a failing test first. No test checks these names today, so a new one is needed.

## Open questions

- **q1:** The item's list of places does not name `ygg review`. The graph fixture's only old name is `ygg review` (now `ygg run review`). Should it change too? This proposal assumes yes, because the item names the fixture.
  (Who can answer: The backlog owner of B-542.)
- **q2:** Which files should the new test search: only the eight the item lists, or all of gungnir's text outside the records and plans? Wider protects more, but it widens the change.
  (Who can answer: The gungnir maintainer.)
- **q3:** Odin's graphserve views, its impeccable fixtures and the voluspa graph still say 'ygg review shows them'. They are outside this leaf. Should they get their own backlog item?
  (Who can answer: The backlog owner.)

## Notes

- libraries/voluspa is empty in the copy, so I could not see whether the voluspa software graph also says `ygg review`.
- Matches of 'ygg run runs' in gungnir/process are prose ('when ygg run runs'), not old command names. They stay.
- README.md and AGENTS.md in gungnir name no old command.

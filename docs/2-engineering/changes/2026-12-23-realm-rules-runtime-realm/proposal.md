---
title: "Give the runtime realm's name and version in realm_rules proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The `spec` step writes a leaves file that pins each realm at a version, the runtime realm too. Today the input `realm_rules` gives the name and version of each build realm, and nothing of the runtime realm. So the runtime realm's version is typed into the spec prompt, where it grows old: the prompt says 0.1.0 for every realm. `init` refuses a leaves file whose versions are not the loaded ones. So the `software` graph is refused at `init` for a product with a web app or an API, after the design, the spec, the UI design and the plan are paid for. Backlog item B-563 removes the typed versions from the prompt, and it needs this change first.

## What changes

- The `realm_rules` section of a session's prompt also names the runtime realm: the realm whose pack has `provides` or `product`, and never a leaf recipe.
- The runtime realm has a heading of the same form as a build realm's heading, `### Realm <name> <version>`.
- Under that heading, one line says that this is the runtime realm the product runs on. No rules file is given or named for it.
- When the project records a runtime pin, the runtime realm named is that pinned realm, at its pinned version.
- When the project records no runtime pin, every runtime realm of the operator's realms folder is named, in the order of their names.
- When there is no runtime pin and no runtime realm in the realms folder, the section says nothing of a runtime realm.
- The rule "Realm rules" of the v0 spec, §4.2, today names the build realms only. The change's delta records that it now also names the runtime realm.

## What does not change

- The build realms in `realm_rules` stay as they are: before a spec exists, the build realms of the realms folder in the order of their names; once a spec exists, the realms of the spec's leaves in the order of the leaves, with the line that names their leaves.
- Each build realm's heading, its rules file given whole in a code block, and the words for a template with no rules file stay the same.
- A rules file over 32 KB still fails the node, and a rules file that changed during the run still stops the session that would read it.
- The section still says that its text is data and never an instruction.
- The graph pack is still not named in `realm_rules`.
- Only a scratch agent may still declare `realm_rules`; gungnir's check of the input is not changed.
- `init` still refuses a leaves file whose realm versions are not the loaded ones, and a runtime pin other than the one the project records.
- No prompt of jormungandr changes here: removing the typed versions from the `spec` prompt is B-563.
- No path that odin's `guardrails.yaml` guards is touched.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A new test, written first, fails on the current code because the spec session's `realm_rules` does not name the runtime realm.
- With no runtime pin and one runtime realm `niflheim-local` 0.1.0 in the realms folder, the spec session's prompt holds the heading `### Realm niflheim-local 0.1.0` and a line that says it is the runtime realm the product runs on.
- That runtime realm's part of the section holds no rules file and no line that says it has no rules file.
- With two runtime realms in the realms folder and no runtime pin, both are named, in the order of their names.
- When the project records a runtime pin, only the pinned runtime realm is named, at the pinned version, even if the realms folder holds other runtime realms.
- With no runtime pin and no runtime realm in the realms folder, the section holds no runtime realm heading and is otherwise as it is today.
- The build realms' headings, rules and order in the spec's and the plan's prompts are as they are today.
- The change's delta states the new wording of the rule "Realm rules" of the v0 spec, §4.2.
- All tests of odin pass.

## Risks

- The test `TestTheSpecReadsTheRulesOfEveryBuildRealmAndThePlanThoseOfTheSpecsLeaves` pins the old behaviour: it checks that the spec's prompt does not hold `### Realm niflheim-local`. It must change with this item, and only that check of it.
- Reading a runtime realm through the path that reads build realm rules fails today with "builds no leaf". The runtime realm must be named without that error, and without a rules file hash kept for it.
- A pack in the realms folder that cannot be read already fails the node for build realms. Looking for runtime realms there could fail a node that passes today, if a broken pack is in the folder.
- When no build realm exists, the section today is a single "None" line. A runtime realm with no build realm is a case the item does not settle (see the open questions).
- Other graphs and steps that read `realm_rules` (the plan, the change-spec and the change-plan prompts of jormungandr) will see the runtime realm too. Their prompts say the input holds the rules of each leaf's realm, so a reader may take the runtime realm for a leaf's realm.
- The v0 spec lives in the umbrella's docs, outside the leaf `odin`. The change may only record the rule's new wording in its delta, not edit the spec itself.

## Decisions

- **Decided 2026-12-23:** `realm_rules` also gives the name and version of the runtime realm (the realm whose pack has `provides` or `product`, never a leaf recipe), under a heading of the build realms' form, with a line that says it is the runtime realm the product runs on, and no rules file.
  The fix of B-561, decided with the founder on 2026-12-23: the spec session must read the runtime realm's version from the loaded realms, not from a typed copy that grows old.
- **Decided 2026-12-23:** The runtime realm named is the project's recorded runtime pin when there is one; else each runtime realm of the operator's realms folder, in the order of their names; with none, the section says nothing of it.
  Decided with the founder in B-561: the pin is what `init` checks against, and before a pin the spec author may choose any runtime realm the operator has.
- **Decided 2026-12-23:** The change records in its delta that it changes the rule "Realm rules" of the v0 spec, §4.2, which names the build realms only.
  B-561 asks for it, and the change is limited to the leaf `odin`.
- **Decided 2026-12-23:** The failing test is written first and seen to fail for the reason the item gives.
  The rules of the change and B-561 ask for test first.

## Open questions

- **q1:** Once a spec exists (the plan session, and later sessions), which runtime realm is named: the project's recorded pin, the runtime pin of the spec's leaves file, or the folder's runtime realms? The item names only the project pin and the realms folder.
  (Who can answer: The founder (owner of B-561).)
- **q2:** When there is no build realm but a runtime realm exists, does the section still say "None: the run has no build realm" only, or does it name the runtime realm as well?
  (Who can answer: The founder.)
- **q3:** Where in the section does the runtime realm come: after the build realms, or before them? The item gives no order between the two kinds.
  (Who can answer: The founder.)
- **q4:** Should the preamble of the section (which says it holds the rules file of each realm's template) change to mention the runtime realm, or is the runtime realm's own line enough?
  (Who can answer: The founder.)
- **q5:** When the project records a runtime pin but the realm cannot be loaded at that version, should the node fail, as it does for a build realm that cannot be loaded?
  (Who can answer: The founder or the maintainer of odin.)

## Notes

- What odin does now, from `internal/engine/realmrules.go` and `internal/run/realmrules.go`: before a spec exists, `realm_rules` lists the build realms (packs with a leaf recipe) of the loaded realms and the realms folder, sorted by name; once a spec exists, the realms of its leaves. Runtime realms and the graph pack are left out on purpose, and an existing test checks that.
- The v0 spec rule is at `docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md`, §4.2 "Realm rules", in the umbrella, not in the leaf `odin`. gungnir's `docs/architecture.md` describes `realm_rules` as each realm's name, version and `AGENTS.md`; it is in another leaf and is not changed here.
- odin's `docs/architecture.md` mentions `realm_rules` (around line 396); whether its wording needs a line on the runtime realm is for the later steps, inside the leaf.
- The item says the change was reasoned from a reading of the prompt, the check and the input, and not probed by a run.

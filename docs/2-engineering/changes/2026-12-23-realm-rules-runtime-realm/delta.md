---
title: "Give the runtime realm's name and version in realm_rules delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in v0 spec §4.2, Typed nodes, Realm rules
  - Will read: For each build realm it MUST give the realm's name, its version and the text of the rules file of the realm's template (`AGENTS.md` in the folder the realm's `template` names), under a heading with the realm's name. The heading reads `### Realm <name> <version>`, as today.
  - Reads now: For each realm it MUST give the realm's name, its version and the text of the rules file of the realm's
        template (`AGENTS.md` in the folder the realm's `template` names), under a heading with the realm's name.
- **R2** (added), in v0 spec §4.2, Typed nodes, Realm rules
  - Will read: The section MUST also name the runtime realm: a realm whose pack has `provides` or `product` and no leaf recipe (`leaf`). It comes after the build realms, under a heading of the build realms' form, `### Realm <name> <version>` (for example `### Realm niflheim-local 0.1.0`). Under the heading comes exactly one line: `This is the runtime realm the product runs on. No leaf is built from it, and it has no rules here.` The runtime realm's part MUST hold no rules file, no code block, no line `Its leaves in this product: ...` and no line that says its template has no rules file (`This realm's template has no rules file ...`). The preamble, the scope line (`No spec names the product's leaves yet, ...` or `These are the realms of the leaves the spec names, ...`) and every build realm's heading, leaves line, rules and order MUST stay as they are today.
- **R3** (added), in v0 spec §4.2, Typed nodes, Realm rules
  - Will read: The runtime realm named MUST come from the same two sources in every session that declares `realm_rules`, before and after a spec exists (the spec session, the plan session and the change-spec and change-plan sessions alike): (a) when the project records a runtime pin, only that pinned realm, at its pinned version, even if the realms folder holds other runtime realms; (b) when the project records no runtime pin, every runtime realm of the operator's realms folder, each once, in the order of their names (with `niflheim-a` and `niflheim-b` in the folder, `### Realm niflheim-a ...` comes before `### Realm niflheim-b ...`); (c) when there is no runtime pin and no runtime realm in the realms folder, the section MUST hold no runtime realm heading and MUST be byte for byte what it is today. Odin MUST NOT read the runtime pin of the spec's leaves file for this. The graph pack MUST still not be named.
- **R4** (added), in v0 spec §4.2, Typed nodes, Realm rules
  - Will read: When the run has no build realm but a runtime realm is named, the section MUST keep the line `None: the run has no build realm, loaded or in the realms folder, so there are no rules to read.` as it is today, and put the runtime realm's heading and line after it, with no preamble and no scope line.
- **R5** (added), in v0 spec §4.2, Typed nodes, Realm rules
  - Will read: Naming a runtime realm MUST NOT read its rules file, MUST NOT keep a rules file hash for it, and MUST NOT fail with the error that a realm "builds no leaf". When the project records a runtime pin and that realm cannot be loaded at the pinned version, the node MUST fail before its session starts, with a message that names the realm (for example `node spec needs realm_rules: ... niflheim-local ...`), as for a build realm that cannot be loaded; Odin MUST NOT drop it from the section silently. A pack of the realms folder that cannot be read fails the node, as it does today for build realms.
- **R6** (added), in v0 spec §4.2, Typed nodes, Realm rules
  - Will read: Odin's tests MUST show the new behaviour, with the failing test written first: a new test fails on the current code because the spec session's `realm_rules` does not name the runtime realm. The test `TestTheSpecReadsTheRulesOfEveryBuildRealmAndThePlanThoseOfTheSpecsLeaves` changes only its check that the spec's prompt does not hold `### Realm niflheim-local`; its checks of the build realms stay. Tests cover: no pin and one runtime realm `niflheim-local` 0.1.0 in the folder (heading and line present, no rules file); two runtime realms and no pin (both, in name order); a pin with other runtime realms in the folder (only the pinned one, at its version); no pin and no runtime realm (no runtime heading, section as today); no build realm with a runtime realm (R4); a pinned runtime realm that cannot be loaded (R5). All tests of odin pass (`go test -race ./...`).

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- Decisions cited: R1-R2 come from the proposal's decision of 2026-12-23 (runtime realm under a build-realm heading, with its own line and no rules file) and from q4 (preamble and scope lines unchanged; the line says it is the runtime realm the product runs on, that no leaf is built from it, and that it has no rules here). R2's place after the build realms is q3. R3 is the proposal's second decision and q1 (the same two sources in every session; the spec's leaves file's runtime pin is not read). R4 is q2. R5's failure for a pinned realm that cannot be loaded is q5. R6's test first is the proposal's fourth decision. The delta recording the new wording of §4.2 is the proposal's third decision.
- The v0 spec lives in the umbrella's docs (`docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md`), outside the leaf `engine/odin`. Per the proposal, this delta records the rule's new wording (R1-R5); the spec file itself is not edited by this change, so no umbrella path is a leaf here.
- The exact line of R2 is my wording of q4, fixed so that a test can check it word for word. The plan may not change it without a new delta.
- The project's recorded runtime pin is what odin loads as `Setup.Runtime` today (internal/run/run.go, from the project's pins). The runtime realms of the folder are found like `buildPacks` finds build realms, but keep packs with `provides` or `product` and no `leaf`.
- Unchanged and not touched: gungnir's check of `realm_rules` (only a scratch agent may declare it), the 32 KB limit, the stop on a rules file that changed during the run, `init`'s refusal of stale realm versions and of another runtime pin, every jormungandr prompt (B-563 removes the typed versions), and every path odin's `guardrails.yaml` guards.
- Risk the proposal names: the plan, change-spec and change-plan prompts say the input holds the rules of each leaf's realm, so a reader may take the runtime realm for a leaf's realm. R2's line says no leaf is built from it, which answers it inside odin; any prompt wording is B-563's or a later item's.
- odin's `docs/architecture.md` mentions `realm_rules` (around line 396). Whether it needs a line on the runtime realm is for the plan, inside the leaf; no requirement asks for it.

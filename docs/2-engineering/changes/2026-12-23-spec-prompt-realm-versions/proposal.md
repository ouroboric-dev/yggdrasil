---
title: "The spec prompt takes realm versions from realm_rules proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The `spec` step writes the leaves file, and that file pins each realm at a version, the runtime realm too. Today the step's prompt names `helheim-go`, `midgard-react`, `nidavellir-go` and `niflheim-local` at 0.1.0, says to use only these versions, and its example leaves file pins 0.1.0. The realms have moved on. `checkLeaves` and the realm store check refuse a leaves file that names another version than the loaded one. So a product with a web app or an API is refused at `init`, after the design, the spec, the UI design and the plan are paid for (as B-561 says). B-561 is done: the input `realm_rules` now gives a heading `### Realm <name> <version>` for each build realm and for the runtime realm. This change, B-563, lets the prompt rely on those headings and stop typing versions that grow old.

## What changes

- The `spec` prompt (`steps/spec/prompt.md` in jormungandr) no longer writes any realm version.
- The prompt tells the spec author to take each realm's version, the runtime realm's too, from the headings of the input `realm_rules`.
- The example leaves file in the prompt shows a placeholder in place of each `realm_version`, one that cannot pass for a version.
- The prompt still says which realm does what: `helheim-go` is a Go HTTP API with Postgres and object storage, `midgard-react` a React web app, `nidavellir-go` a Go command-line or desktop tool, and `niflheim-local` the only runtime realm.
- A new test in jormungandr fails when the `spec` prompt holds a version of a realm.
- The tests of jormungandr that pin the old text of the `spec` prompt are updated to the new text: the string check for "`nidavellir-go` 0.1.0" and the prompt's pinned sha256.

## What does not change

- The rest of the `spec` prompt stays word for word: its inputs, the parts of the spec, the rules on leaves (`repos/web` and `repos/api`, an API alone, a tool alone, "Never add a web app only to pass a check"), and the facts on how the product runs.
- The `spec` step's manifest (`steps/spec/step.yaml`) and its inputs stay the same; `realm_rules` is already one of them.
- The shape of the leaves file stays the same: an optional `runtime` with `realm` and `realm_version`, and `leaves` mapping each path to `realm`, `realm_version`, `description` and `consumes`.
- No other prompt of jormungandr changes, including the `contract` and `scenarios` prompts, whose 0.1.0 is an API or page version and not a realm version.
- The `ygg.spec/v1` contract and the leaves check in odin stay as they are: `init` still refuses a leaves file whose versions are not the loaded ones.
- The `realm_rules` input, built by odin, is not changed here.
- No other leaf, library, realm or the umbrella is edited, and no module dependency is added.
- No guardrail is weakened, and no path a `guardrails.yaml` guards is touched.

## Leaves

The leaves the change expects to touch:

- engine/jormungandr

## Success criteria

- A new test, written first, fails on the current prompt because the prompt holds the realm version 0.1.0.
- After the change, `steps/spec/prompt.md` holds no realm version: neither `realm_version: 0.1.0` nor a realm name followed by a version.
- The prompt says to take each realm's version, the runtime realm's too, from the headings of the input `realm_rules`.
- The example leaves file in the prompt shows a placeholder in each `realm_version` field, and that placeholder does not look like a version number.
- The prompt still names `helheim-go`, `midgard-react`, `nidavellir-go` and `niflheim-local`, each with what it is for.
- `TestTheSpecPromptAllowsAProductWithNoWebApp` passes, checking the realm's purpose without a version.
- `TestEachPromptIsTheLegacyPromptByteForByte` passes with the new sha256 of the `spec` prompt.
- All tests of jormungandr pass.

## Risks

- `TestEachPromptIsTheLegacyPromptByteForByte` pins the `spec` prompt's sha256, and says the legacy copy `voluspa/software/prompts/spec.md` holds the same bytes and voluspa's own test pins the same hash. Changing the prompt in jormungandr alone breaks that pairing: voluspa's CI or the byte-for-byte promise fails until voluspa changes too. The rules of this change forbid editing another library.
- `TestTheSpecPromptAllowsAProductWithNoWebApp` checks the exact string "`nidavellir-go` 0.1.0 (a Go command-line or desktop tool)". It pins the old behaviour and must change with this item.
- A spec author could copy the placeholder into the leaves file. `init` would then refuse it; the placeholder must read plainly as a thing to replace.
- B-561 says `realm_rules` may name no runtime realm (none pinned and none in the realms folder), or several (several in the folder). The prompt must still give the author a clear rule in those cases, or the author may guess a version.
- A test that looks for "a version of a realm" too widely could fail on unrelated text, or too narrowly could miss one; the test needs a clear meaning of what it rejects.
- The item was reasoned from a reading of the prompt and the check, not probed by a run.

## Decisions

- **Decided 2026-12-23:** The `spec` prompt writes no realm version, and says to take each version, the runtime realm's too, from the headings of the input `realm_rules`.
  The fix of B-563, decided with the founder on 2026-12-23: typed versions grow old and the leaves check refuses them.
- **Decided 2026-12-23:** The example leaves file shows a placeholder that cannot pass for a version, and the prompt still says which realm does what.
  Part of the fix of B-563, decided with the founder on 2026-12-23.
- **Decided 2026-12-23:** A test fails when the `spec` prompt holds a version of a realm, and it is written first and seen to fail on the current prompt.
  B-563 asks for the test, and the rules of the change ask for test first.
- **Decided 2026-12-23:** The change is made after B-561 and relies on it: `realm_rules` gives the runtime realm's heading.
  B-563 says "after B-561"; B-561 is done (odin#270), and odin's `realmrules.go` writes a `### Realm <name> <version>` heading for the runtime realm.

## Open questions

- **q1:** The `spec` prompt's sha256 is pinned both in jormungandr and, per the test's comment, in voluspa next to a legacy copy `voluspa/software/prompts/spec.md`. This change may edit jormungandr only. Is the legacy copy still there, and if so, who changes it and voluspa's hash in step: a paired change in voluspa, or does this change only update jormungandr's pin and leave voluspa's CI red until then? If the pair must change together in one change, this item cannot be done in jormungandr alone.
  (Who can answer: The founder, or the maintainer of the voluspa library (the backlog says to tell the library session first when a prompt with a legacy mirror changes).)
- **q2:** What should the prompt tell the spec author when `realm_rules` names no runtime realm, or names more than one (B-561 allows both, when no runtime pin is recorded)?
  (Who can answer: The founder (owner of B-561 and B-563).)
- **q3:** What exactly counts as "a version of a realm" for the new test: only `0.1.0`, any `N.N.N` next to a realm name or a `realm_version` key, or any version-shaped string anywhere in the prompt?
  (Who can answer: The founder or the maintainer of jormungandr.)
- **q4:** Should the prompt still say "Use only these" realms, now without versions, so the list of four realm names stays a closed list, or should the closed list come from `realm_rules` too?
  (Who can answer: The founder.)

## Notes

- What the prompt says now (`engine/jormungandr/steps/spec/prompt.md`): an example `runtime: {realm: niflheim-local, realm_version: 0.1.0}` with `repos/api` on `helheim-go` 0.1.0 and `repos/web` on `midgard-react` 0.1.0; then "`helheim-go` 0.1.0 ..., `midgard-react` 0.1.0 ... and `nidavellir-go` 0.1.0 ... Use only these, at these versions"; and "`niflheim-local` 0.1.0 (the only runtime realm). Write it as shown."
- What odin gives now (`engine/odin/internal/engine/realmrules.go`): a heading `### Realm <name> <version>` for each build realm and for each runtime realm, with the runtime realm's line "This is the runtime realm the product runs on. No leaf is built from it, and it has no rules here."
- The voluspa library and the realms are empty folders in the copy, so I could not see the legacy prompt copy, voluspa's hash test, or the realms' current versions.
- The `contract` prompt (`version: 0.1.0`) and the `scenarios` prompt ("Version 0.1.0") hold 0.1.0 as an example API or page version, not a realm version; the item does not ask to change them.
- B-103 (a) speaks of a hard-coded `midgard-react` 0.1.0 in voluspa's `spec.md`; that legacy copy is outside this leaf.

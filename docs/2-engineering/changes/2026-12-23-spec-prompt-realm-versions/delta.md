---
title: "The spec prompt takes realm versions from realm_rules delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: The spec prompt (`steps/spec/prompt.md` in jormungandr) MUST hold no realm version. It holds no realm name followed by a version number (such as "`helheim-go` 0.1.0" or "`niflheim-local` 0.1.0"), and no `realm_version` key with a numeric value (such as `realm_version: 0.1.0`). Other version-shaped text is allowed.
- **R2** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: The spec prompt MUST say: take each realm's version, the runtime realm's too, from its heading `### Realm <name> <version>` in the input `realm_rules`, and write that version as the `realm_version`, never another. For example, with the heading `### Realm helheim-go 0.3.0`, the leaf `repos/api` on `helheim-go` gets `realm_version: 0.3.0`. The bullet reads: "Take each realm's version from its heading in your input `realm_rules`, `### Realm <name> <version>`, and write it as `realm_version`. Write no other version."
- **R3** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: The spec prompt's bullet on the `runtime` line MUST say: the `runtime` line pins the realm the product runs on, `niflheim-local` (the only runtime realm); take its name and version from the heading of the runtime realm in `realm_rules` (the realm whose one line says it is the runtime realm the product runs on). It MUST say what to do in the two other cases: when `realm_rules` names no runtime realm, the leaves file has no `runtime` line; when it names several, the author chooses the one that fits the design and writes the choice as a Decision. The words "Write it as shown." go. The rule that a product with only tool leaves has no `runtime` line stays.
- **R4** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: The example leaves file in the spec prompt MUST show the placeholder `<version from realm_rules>` in each of its three `realm_version` fields: `runtime: {realm: niflheim-local, realm_version: <version from realm_rules>}`, and `realm_version: <version from realm_rules>` under `repos/api` and under `repos/web`. The placeholder holds no digit, so it cannot pass for a version. Every other line of the example (the realms, paths, descriptions and `consumes: [repos/api]`) stays as it is.
- **R5** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: The spec prompt MUST still name the four realms, each with what it is for, as a closed list without versions. The bullet reads: "The realms you may use: `helheim-go` (a Go HTTP API with Postgres and object storage), `midgard-react` (a React web app) and `nidavellir-go` (a Go command-line or desktop tool). Use only these." The runtime bullet names "`niflheim-local` (the only runtime realm)".
- **R6** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: Apart from R1 to R5, the spec prompt stays word for word: its inputs, the parts of the spec, the rules on leaves ("A product with a web app has two leaves", "A product that has no screens has the API leaf alone", "Never add a web app only to pass a check", "`repos/web` and `repos/api`, and no other"), the facts on how the product runs, and the Rules section. No other file under `steps/` changes: not `steps/spec/step.yaml`, and not the `contract` or `scenarios` prompts, whose 0.1.0 is an API or page version.
- **R7** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: Jormungandr MUST have a new test (in `prompts_test.go`, for example `TestTheSpecPromptHoldsNoRealmVersion`) that reads `steps/spec/prompt.md` and fails when it holds a realm version. It fails when one of `helheim-go`, `midgard-react`, `nidavellir-go` or `niflheim-local`, with or without backticks, is followed (after spaces, a line break, a backtick or a colon) by a version number such as `0.1.0` or `v0.2.0`; and when a `realm_version` key (in YAML `realm_version: 0.1.0` or JSON `"realm_version": "0.1.0"`) has a value that starts with a digit or with `v` and a digit. Its failure message names the text it found. It does not fail on other version-shaped text (such as `Postgres 18` or `version: 0.1.0`). The test is committed first and seen to fail on the current prompt, which holds `realm_version: 0.1.0` and "`helheim-go` 0.1.0"; after R1 to R5 it passes.
- **R8** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: `TestTheSpecPromptAllowsAProductWithNoWebApp` in jormungandr's `prompts_test.go` checks "`nidavellir-go` (a Go command-line or desktop tool)" in place of "`nidavellir-go` 0.1.0 (a Go command-line or desktop tool)". Its other four strings and its check that the prompt does not say "Every product has two leaves" stay. It passes on the new prompt.
- **R9** (added), in process library spec §3.12, `software` as parts (slice 1)
  - Will read: The `spec` entry of `promptHashes` in jormungandr's `prompts_test.go` pins the sha256 of the new `steps/spec/prompt.md` in place of `5cbcebd89d81e73994fc25a75c8031ad1c859c22eb8d7f238a3f2223f15ddd1b`, and `TestEachPromptIsTheLegacyPromptByteForByte` passes. The other eleven hashes and the test's comment and message stay. The change edits no file of voluspa: the legacy copy `voluspa/software/prompts/spec.md` and voluspa's hash get the same bytes in a separate pull request made by hand.
- **R10** (added), in v0 spec §9.4, Since 2026-12-08 (§4.2, Realm rules; §7.2)
  - Will read: After the change, `go test ./...` and `go vet ./...` pass in jormungandr. The change touches no leaf but jormungandr, adds no module dependency, and edits no path that a `guardrails.yaml` guards.

## Leaves

The leaves the change touches:

- engine/jormungandr

## Notes

- R1, R2: decision 2026-12-23 (B-563 fix: no realm version; versions from the headings of `realm_rules`). R2 and R3 rely on B-561 (odin#270), per the fourth 2026-12-23 decision: odin's `realm_rules` already gives `### Realm <name> <version>` for each build realm and for the runtime realm (v0 spec §4.2, Realm rules).
- R3: owner decision q2 (no runtime heading: no runtime line; several: choose the one that fits the design and record a Decision).
- R4, R5: decision 2026-12-23 (placeholder that cannot pass for a version; the prompt still says which realm does what), and owner decision q4 (keep "Use only these" for the four realms, without versions).
- R7: decision 2026-12-23 (test first, seen to fail) and owner decision q3 (reject a realm name followed by a version number and any numeric value of a `realm_version` key; nothing else).
- R9: owner decision q1. The jormungandr pin changes here; voluspa's legacy copy and its hash change by hand in a separate pull request. Until then voluspa's copy and jormungandr's differ, which process library spec §3.12 ('byte for byte') expects to be closed by that pull request; §3.12 itself is not changed.
- The wording quoted in R2, R3 and R5 is the intended text; the builder may adjust it only as far as the strings that R5 and R8 check stay, and the meaning of R2 and R3 holds.
- Not in the proposal, so no requirement: the prompt does not say what to do when a realm the design needs has no heading in `realm_rules`. Odin's `init` still refuses such a leaves file. A later change may add a rule for it.
- The odin leaves check and `ygg.spec/v1` stay unchanged: `init` still refuses a leaves file whose versions are not the loaded ones, including the placeholder if an author copies it.

---
title: "The spec prompt takes realm versions from realm_rules tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## spec-prompt-realm-versions-T001: The spec prompt takes each realm's version from realm_rules

- **Acceptance criteria:**
  - [ ] `TestTheSpecPromptHoldsNoRealmVersion` fails on the current `steps/spec/prompt.md` with a message that names `realm_version: 0.1.0` or "`helheim-go` 0.1.0", and passes after the edit.
  - [ ] The edited prompt says: "Take each realm's version from its heading in your input `realm_rules`, `### Realm <name> <version>`, and write it as `realm_version`. Write no other version." and its example leaves file shows `<version from realm_rules>` in all three `realm_version` fields.
  - [ ] The runtime bullet names "`niflheim-local` (the only runtime realm)", says to take its name and version from the runtime realm's heading, says no `runtime` line when `realm_rules` names no runtime realm, and says to choose one and write a Decision when it names several; "Write it as shown." is gone.
  - [ ] `TestTheSpecPromptAllowsAProductWithNoWebApp` checks "`nidavellir-go` (a Go command-line or desktop tool)" and passes; `TestEachPromptIsTheLegacyPromptByteForByte` passes with the new sha256 of the `spec` entry.
  - [ ] `go test ./...` and `go vet ./...` pass; no file under `steps/` other than `steps/spec/prompt.md` changes.
- **Named test:** prompts_test.go: TestTheSpecPromptHoldsNoRealmVersion
- **Layer:** engine/jormungandr
- **Size:** S
- **Depends on:** nothing

### What the plan says

Files: `prompts_test.go` (new test `TestTheSpecPromptHoldsNoRealmVersion`; change `TestTheSpecPromptAllowsAProductWithNoWebApp` and the `spec` entry of `promptHashes`) and `steps/spec/prompt.md`. No other file changes: not `steps/spec/step.yaml`, not the `contract` or `scenarios` prompts (their 0.1.0 is an API or page version), and no file outside this repo. Add no module dependency.

1. Test first. Add `TestTheSpecPromptHoldsNoRealmVersion` to `prompts_test.go`. It reads `steps/spec/prompt.md` with `readFile` and fails (t.Errorf naming the matched text) when:
   - one of `helheim-go`, `midgard-react`, `nidavellir-go`, `niflheim-local`, with or without backticks, is followed (after any mix of spaces, line breaks, backticks or a colon) by a version number such as `0.1.0` or `v0.2.0` (a regexp like `(helheim-go|midgard-react|nidavellir-go|niflheim-local)` + `[`\s:]*` + ``v?[0-9]+(\.[0-9]+)+``);
   - a `realm_version` key has a value that starts with a digit or with `v` and a digit: YAML `realm_version: 0.1.0` and JSON `"realm_version": "0.1.0"` (for example `"?realm_version"?\s*:\s*"?v?[0-9]`).

   It does not fail on other version-shaped text such as `Postgres 18`, `version: 0.1.0`, or `realm_version: <version from realm_rules>`. Put the matching in a small helper and cover it with table cases in the same test (subtests) for the forms above that must match and must not match. Run it and see it fail on the current prompt, which holds `realm_version: 0.1.0` and "`helheim-go` 0.1.0".

2. Edit `steps/spec/prompt.md`, section "### 2. The leaves", and nothing else in the file:
   - In the YAML example, replace each of the three `0.1.0` values: `runtime: {realm: niflheim-local, realm_version: <version from realm_rules>}`, and `realm_version: <version from realm_rules>` under `repos/api` and under `repos/web`. Every other line of the example stays.
   - Replace the realms bullet with: "The realms you may use: `helheim-go` (a Go HTTP API with Postgres and object storage), `midgard-react` (a React web app) and `nidavellir-go` (a Go command-line or desktop tool). Use only these."
   - Add a bullet right after it: "Take each realm's version from its heading in your input `realm_rules`, `### Realm <name> <version>`, and write it as `realm_version`. Write no other version."
   - Replace the runtime bullet with: "The `runtime` line pins the realm the product runs on: `niflheim-local` (the only runtime realm). Take its name and version from the heading of the runtime realm in `realm_rules`, the realm whose one line says it is the runtime realm the product runs on. When `realm_rules` names no runtime realm, write no `runtime` line. When it names several, choose the one that fits the design and write the choice as a Decision." The words "Write it as shown." go.
   - Keep word for word the rest: the inputs, the parts of the spec, "A product with a web app has two leaves", "A product that has no screens has the API leaf alone", "Never add a web app only to pass a check", "`repos/web` and `repos/api`, and no other", the bullet "A product with only tool leaves has no `runtime` line ...", the facts on how the product runs, and the Rules section.

3. In `TestTheSpecPromptAllowsAProductWithNoWebApp`, replace the string "`nidavellir-go` 0.1.0 (a Go command-line or desktop tool)" with "`nidavellir-go` (a Go command-line or desktop tool)". Its other four strings and its "Every product has two leaves" check stay.

4. In `promptHashes`, replace the `spec` sha256 `5cbcebd89d81e73994fc25a75c8031ad1c859c22eb8d7f238a3f2223f15ddd1b` with the sha256 of the new `steps/spec/prompt.md` (`sha256sum steps/spec/prompt.md`). The other eleven hashes, the comment and the message of `TestEachPromptIsTheLegacyPromptByteForByte` stay. Voluspa's legacy copy changes in a separate pull request made by hand; say so in the commit message.

Then `go test ./...` and `go vet ./...` pass.

---
title: "Give the runtime realm's name and version in realm_rules tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## realm-rules-runtime-realm-T001: realm_rules names the runtime realms of the realms folder after the build realms

- **Acceptance criteria:**
  - [ ] With no runtime pin and the runtime realm niflheim-local 0.1.0 in the realms folder, the spec session's prompt holds `\n### Realm niflheim-local 0.1.0\n\nThis is the runtime realm the product runs on. No leaf is built from it, and it has no rules here.\n` after every build realm. The runtime part holds no code block, no `Its leaves in this product`, no `has no rules file`, and no hash key `niflheim-local:` in run.json.
  - [ ] With runtime realms niflheim-a and niflheim-b in the folder and no pin, both are named once, niflheim-a first. The plan session (which has a spec) names them too, after the spec's leaves' realms.
  - [ ] With no pin and no runtime realm in the folder, the section is byte for byte what it is today.
  - [ ] With no build realm and one runtime realm, the section is the None line, then the runtime realm's heading and line, with no preamble and no scope line.
  - [ ] `go test -race ./...` passes in engine/odin. The existing test changes only its check for `### Realm niflheim-local`.
- **Named test:** internal/engine/realmrules_test.go: TestTheSpecNamesTheRuntimeRealmsOfTheRealmsFolderAfterTheBuildRealms
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Behaviour. The `realm_rules` section (built by `realmRulesBody` in `internal/engine/realmrules.go`) also names runtime realms. A runtime realm is a realm whose pack has no `leaf` and has `provides` (non-empty) or `product`. The graph pack has neither, so it is never named. In this task the project records no runtime pin (see the next task for the pin). The runtime realms named are those the run loaded plus those of the operator's realms folder, each once, sorted by name. The same sources apply in every session that declares `realm_rules`, with or without a spec among its inputs. Never read the runtime pin of the spec's leaves file.

Layout. After the last build realm's part (or after the None line when there is no build realm), each runtime realm writes, using `mdsafe.Line` for name and version as the build realms do:
`\n### Realm <name> <version>\n\nThis is the runtime realm the product runs on. No leaf is built from it, and it has no rules here.\n`
Add that sentence as a constant beside `noBuildRealm`. With no build realm, keep `noBuildRealm` exactly and add only the runtime parts after it: no `rulesPreamble`, no scope line. With no runtime realm, the section is unchanged, byte for byte. The preamble, the scope lines, and every build realm's heading, leaves line, rules and order stay as they are.

Code, `internal/run/realmrules.go`. Generalise `buildPacks` into a scan that takes a filter, for example `packsWhere(keep func(*schema.Pack) bool)`. Keep its rules exactly: loaded realms first, then the folders of `s.store.Dir` with a valid realm name and a pack of the same name, with a missing pack skipped and an unreadable pack returned as an error. `buildPacks` keeps `p.Leaf != nil`. Add `type RuntimeRealm struct{ Name, Version string }` and `func (s *Setup) RuntimeRealms() ([]RuntimeRealm, error)`, which returns the runtime realms sorted by name. Each realm's version is its pack's version (`schema.Pack` version field, or `realm.Realm.Version` for a loaded one). Do not call `Run.RealmRules` for a runtime realm. It would fail with "builds no leaf" and keep a hash: a runtime realm gets no rules file read and no hash in `PromptSHA256`. `internal/run/scenarios.go` calls `buildPacks` and must keep working unchanged.

Code, `internal/engine/realmrules.go`. Call `r.Setup.RuntimeRealms()` in `realmRulesBody` before writing anything. On an error, return it through `fail`, so the node fails before its session starts with `node <id> needs realm_rules: ...`. Update the comment of `realmRulesBody`.

Tests, written first, in `internal/engine/realmrules_test.go`. `rulesRun` already puts `runtimeFiles("niflheim-local", "0.1.0", "postgres", "s3")` in the store with no pin. Give the helper a way to pass other runtime realms or none. (1) The named test: the spec-1 prompt holds the exact runtime part after the last build realm's rules, without the forbidden pieces in the criteria, and run.json has no `niflheim-local:` key. It fails on the current code. (2) niflheim-b and niflheim-a in the store: both in the spec-1 and plan-1 prompts, a before b. (3) No runtime realm: the `## Input: realm_rules` section of spec-1 is what today's code gives (compare to an expected string built from the constants and the realm rules). (4) No build realm with niflheim-local: the spec-1 section starts with the None line, followed by the runtime part, and holds no preamble or scope line. Check only spec-1's prompt: the plan may fail because the scripted spec names helheim-go. In `TestTheSpecReadsTheRulesOfEveryBuildRealmAndThePlanThoseOfTheSpecsLeaves`, remove only `"### Realm niflheim-local"` from the list of strings the spec's prompt must not hold, and fix its comment. Keep `### Realm voluspa-toy` and every check of the build realms.

Docs. In `docs/architecture.md`, in the `realm_rules` paragraph (near line 396), replace "A runtime realm and a graph pack with no recipe build no leaf and are not listed." with: the runtime realms come after the build realms, each with its heading and the fixed line and no rules file; the sources are the project's runtime pin, else the folder's runtime realms by name; a graph pack is not listed.

## realm-rules-runtime-realm-T002: realm_rules names only the project's pinned runtime realm, and fails the node when it cannot be loaded

- **Acceptance criteria:**
  - [ ] With the project's runtime pin on niflheim-local 0.1.0 and niflheim-other 0.1.0 also in the realms folder, the spec and plan prompts hold `### Realm niflheim-local 0.1.0` with the runtime line, and no `### Realm niflheim-other`.
  - [ ] A pinned runtime realm that cannot be loaded at its pinned version fails the spec node before its session starts. The error holds `node spec needs realm_rules` and `niflheim-local`, and no transcript `spec-1.json` exists.
  - [ ] The runtime realm named comes from the project's umbrella pin, never from the spec's leaves file: a plan session after a spec that pins another runtime realm still names the project's pin.
  - [ ] `go test -race ./...` passes in engine/odin.
- **Named test:** internal/engine/realmrules_test.go: TestAPinnedRuntimeRealmIsTheOnlyOneNamedAtItsVersion
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** realm-rules-runtime-realm-T001

### What the plan says

Behaviour. When the project records a runtime pin (`r.Setup.Project.Umbrella` is not nil and `Umbrella.RuntimePin()` returns ok), `realm_rules` names only that realm, at the pinned version, even if the realms folder holds other runtime realms. Without a pin, the folder rule of the previous task applies unchanged. Read the pin from the project's umbrella only. Do not use `r.Setup.Runtime`: after `init`, `AddRealms` sets it from the spec's leaves file, which is not a source here.

Code, `internal/run/realmrules.go`, in `Setup.RuntimeRealms`. If the umbrella has a runtime pin, load the realm with `s.loadRealm(pin.Realm)`, which uses the loaded realms, then the recorded folders, then the store. On an error, return `fmt.Errorf("the realm %s can't be loaded: %w", name, err)`, the build realms' wording. If the loaded realm's version differs from the pin's version, return `the realm <name> can't be loaded: the pin names version <pinned>, the realm is at <version>`. Return the single `RuntimeRealm{Name, Version}` with the pinned version. Do not scan the realms folder in this case, so a broken pack there does not matter. Read no rules file and keep no hash. `realmRulesBody` already fails the node through `fail`, so the message reads `node spec needs realm_rules: the realm niflheim-local can't be loaded: ...`. Never drop the realm silently.

Tests, written first, in `internal/engine/realmrules_test.go`. Use `realmsSetup.runtime` (see `startRealms` in `internal/engine/realms_test.go`), which pins the project's runtime realm at its version in the store. (1) The named test: the store holds niflheim-local 0.1.0 (pinned) and niflheim-other 0.1.0, plus a build realm. The spec-1 and plan-1 prompts name niflheim-local only. It fails before this task because the folder rule names both. (2) Cannot be loaded: start the pinned run, then remove `niflheim-local` from `r.Setup.Realms.Realms` and delete its folder in the store (`realmDir`) before `Advance`. Expect `run.StatusFailed`, an error holding `node spec needs realm_rules` and `niflheim-local`, and no `transcripts/spec-1.json`. (3) The scripted spec's leaves pin another runtime realm (niflheim-other): the plan-1 prompt still names niflheim-local and not niflheim-other. If that spec cannot be expressed with the scripted spec, assert it by unit test of `RuntimeRealms` with a `Setup.Runtime` that differs from the umbrella pin.

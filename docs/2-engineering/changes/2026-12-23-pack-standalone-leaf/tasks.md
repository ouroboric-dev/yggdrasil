---
title: "A realm's pack can describe a standalone leaf tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## pack-standalone-leaf-T001: pack.yaml accepts leaf.standalone, and the load checks its template

- **Acceptance criteria:**
  - [ ] A pack whose `leaf.standalone` is `{template: templates/site, settings: {PORT: {value: "3000"}}, checks: [lint, prerender], commands: {prerender: [/opt/ygg/checks/prerender.sh]}}` loads, and `p.Leaf.Standalone` holds those values.
  - [ ] `standalone: {tmplate: templates/site}` fails with an error that names `tmplate`; a block with no `template` fails with an error that names `template`; `commands: {lint: []}` and `commands: {lint: [""]}` fail, naming `lint`.
  - [ ] `template: ../x`, a template path that does not exist, and a template path that is a file each fail with an error that names `leaf.standalone.template`; a template missing a file of `leaf.first_commit` fails with an error that names `first_commit` and the file.
  - [ ] A block in a `leaf` that has `contract` fails with an error that names `leaf.contract` and `leaf.standalone`; with `leaf.contract_copy` set, a template without the copy's file loads.
  - [ ] `go test ./...` passes with no existing test changed.
- **Named test:** schema/pack_standalone_test.go: TestPackStandaloneBlockLoads
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** nothing

### What the plan says

Add an optional block `standalone` to `leaf` of `pack.yaml`. It describes the leaf as it is when it consumes no other leaf.

Files:

- `schema/pack.schema.json`: under `properties.leaf.properties`, add `standalone`: an object with `additionalProperties: false`, `required: ["template"]`, and the properties `template` (string, minLength 1), `needs` (as the top-level `needs`: `{"$ref": "#/properties/needs"}`), `settings` (`{"$ref": "#/properties/settings"}`), `make` (`{"$ref": "#/properties/leaf/properties/make"}`: `lint` and `test` both required), `checks` (an array, minItems 1, of strings matching `^[a-z][a-z0-9-]*$`) and `commands` (`{"$ref": "#/properties/checks"}`: keys match `^[a-z][a-z0-9-]*$`, each value an array of at least one non-empty string). Give it a `description` in the style of its neighbours. Change no other part of the schema.
- `schema/pack.go`: add to `PackRecipe` the field `` Standalone *PackStandalone `yaml:"standalone"` `` with a doc comment. Add the type `PackStandalone` with the fields `` Template string `yaml:"template"` ``, `` Needs []string `yaml:"needs"` ``, `` Settings map[string]PackSetting `yaml:"settings"` ``, `` Make *PackMake `yaml:"make"` ``, `` Checks []string `yaml:"checks"` `` and `` Commands map[string][]string `yaml:"commands"` ``, each commented.
- `schema/pack.go`: add a method `(p *Pack) checkStandalone(file, dir string) error`, called from `checkRecipe` at the end of the `if r := p.Leaf; r != nil` block, after every existing check of `leaf` and only when `r.Standalone != nil`. Do not change any existing check or error text. In this task it refuses, in this order:
  1. `leaf.contract` set: `<file>: leaf.standalone cannot go with leaf.contract: a leaf whose contract others copy cannot be standalone`.
  2. A template that is not local (`filepath.IsLocal`) or is not a directory (`os.Stat` fails or is not a dir) under `dir`: `<file>: leaf.standalone.template %q must be a directory inside the realm`.
  3. For each file `f` of `leaf.first_commit` that is not a regular file at `dir/<standalone.template>/f` (`os.Lstat`): `<file>: leaf.standalone.template: leaf.first_commit file <template>/<f> must be a regular file`.
- The template need not hold `leaf.contract_copy.path`: do not check it there.

The unknown key, missing `template` and empty command refusals come from the schema; check that the error the load returns names the key (`tmplate`, `template`, `lint`).

Tests, in the new file `schema/pack_standalone_test.go`, written first. Build realms with a helper like `recipeRealm` in `schema/pack_recipe_test.go` that also writes `templates/site/LICENSE`. `TestPackStandaloneBlockLoads` loads the pack of the first criterion (top-level `checks` defines `lint`; `first_commit: [LICENSE]`) and checks `Template`, `Settings["PORT"].Value == "3000"` with form `SettingValue`, `Checks` and `Commands["prerender"]`. Add a table test `TestPackStandaloneTemplateRefused` for each refusal above, checking the words each error must hold, and a case with `contract_copy: {path: contracts/api.openapi.yaml, check: lint}` and no such file in `templates/site` that loads.

## pack-standalone-leaf-T002: The load checks the standalone needs, settings, make and ladder

- **Acceptance criteria:**
  - [ ] `needs: [redis]` fails naming `redis` and the valid needs; `needs: [s3, s3]` fails naming `s3` and saying `twice`; `needs: [s3]` on a pack with no top-level `needs` loads.
  - [ ] `settings: {S3_BUCKET: {need: s3, format: "{host}"}}` without `s3` in `leaf.standalone.needs` fails naming `settings`, `S3_BUCKET` and `s3`, even with `s3` in the top-level `needs`; a `consumes` setting fails naming the setting and saying `consumes no leaf`; a format with `{path}` fails.
  - [ ] `make: {lint: "a\nb", test: t}` fails naming `leaf.standalone.make.lint` and saying `one command line`.
  - [ ] `checks: [nope]` fails naming `nope`; `checks: [lint, lint]` fails naming `lint` and `twice`; a ladder check defined only in `commands` loads, and an unused command loads.
  - [ ] With `leaf.captures` set, a standalone ladder without it fails naming `captures`; with `leaf.contract_copy` set, one without its check fails naming `contract_copy`; with `leaf.renders` set, one that holds it fails naming `renders`; with none of them set, no such refusal.
- **Named test:** schema/pack_standalone_test.go: TestPackStandaloneShapeRefused
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** pack-standalone-leaf-T001

### What the plan says

Extend `(p *Pack) checkStandalone(file, dir string)` in `schema/pack.go` (added by T001) with the checks below, after the template checks. Do not change any existing check of `checkRecipe` or any existing error text: a pack without `leaf.standalone` loads and fails exactly as before. Let `s := p.Leaf.Standalone`.

1. Needs, on their own (a need need not be in the top-level `needs`): for each `n` of `s.Needs`, not `gungnir.ValidNeed(n)`: `<file>: leaf.standalone.needs names %q, which is not a need (<needNames()>)`; named twice: `<file>: leaf.standalone.needs names %q twice`.
2. Settings, in `sortedKeys(s.Settings)` order: call the existing `PackSetting.check` with the file argument `file + ": leaf.standalone"`, so its text reads `<file>: leaf.standalone: settings.<NAME>.format ...`. Then a setting with `Consumes != ""`: `<file>: leaf.standalone.settings.<NAME> has consumes: a standalone leaf consumes no leaf`. A setting with `Need != ""` not in `s.Needs`: `<file>: leaf.standalone.settings.<NAME> names need %q, which is not in leaf.standalone.needs`.
3. Make: when `s.Make != nil`, each of `lint` and `test` must match `oneCommandLine`, or `<file>: leaf.standalone.make.<lint|test> must be one command line`.
4. Ladder: the standalone ladder is `s.Checks`, or `p.Leaf.Checks` when `s.Checks` is empty. For each name of `s.Checks`: defined when `p.Checks` or `s.Commands` has it, else `<file>: leaf.standalone.checks names %q, which neither the pack's checks nor leaf.standalone.commands define`; named twice: `<file>: leaf.standalone.checks names %q twice`. A key of `s.Commands` the ladder does not use is not refused.
5. Against the leaf's fields, on the standalone ladder: `leaf.captures` set and not in it: `<file>: leaf.captures names %q, which is not in the standalone ladder`; `leaf.contract_copy` set and its `check` not in it: `<file>: leaf.contract_copy.check names %q, which is not in the standalone ladder`; `leaf.renders` set and in it: `<file>: leaf.renders names %q, which is in the standalone ladder: the check that draws prototype pages is not a rung of the ladder`. With the field unset, no refusal.

Tests first, in `schema/pack_standalone_test.go`: the table test `TestPackStandaloneShapeRefused` has one case for each refusal in the criteria and checks that the error holds the named words; add a test that the loading cases of the criteria load. Each case fails before this task because T001 loads such a block.

## pack-standalone-leaf-T003: Pack.Standalone returns the pack as a standalone leaf sees it

- **Acceptance criteria:**
  - [ ] On a pack with `needs: [s3]`, a setting `S3_BUCKET` and a block with no `make` and no `checks`, `p.Standalone()` has no needs, no `S3_BUCKET` setting, `Leaf.Template` the block's, `Leaf.Checks` equal to `leaf.checks`, `Leaf.Make` equal to `leaf.make`, and `Leaf.Standalone` nil.
  - [ ] With a block whose `commands` replaces `lint` and adds `prerender`, the view's `Checks["lint"]` is the block's command, `Checks["prerender"]` exists, and the pack's `Checks["lint"]` is its own command with no `prerender` key.
  - [ ] After the test sets and deletes keys of the view's `Checks` and `Settings` and changes an element of the view's `Leaf.Checks` and `Needs`, the loaded pack's `Checks`, `Settings`, `Needs`, `Leaf.Checks` and `Leaf.Standalone` are unchanged.
  - [ ] On a pack without `leaf.standalone`, and on a pack without `leaf`, `p.Standalone() == p`.
- **Named test:** schema/pack_standalone_test.go: TestPackStandaloneView
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** pack-standalone-leaf-T002

### What the plan says

Add `func (p *Pack) Standalone() *Pack` to `schema/pack.go`, with a doc comment.

- When `p.Leaf == nil` or `p.Leaf.Standalone == nil`, return `p` itself.
- Else return a new `Pack`: a shallow copy of `*p`, then:
  - `Needs`: a copy of the block's `Needs` (nil or empty when the block names none; nothing from the pack's top-level `needs`).
  - `Settings`: a new map with the block's settings (empty when the block names none; nothing from the pack's `settings`).
  - `Checks`: a new map holding a copy of each command slice of the pack's `checks`, then each entry of the block's `commands` (copied) set over it, replacing or adding by name.
  - `Leaf`: a new `PackRecipe`, a copy of `*p.Leaf` with `Template` the block's, `Make` a copy of the block's `Make`, or of `leaf.make` when the block has none, `Checks` a copy of the block's ladder, or of `leaf.checks` when the block names none, `FirstCommit` copied, and `Standalone` nil. `ContractCopy` and every other field stay as in the pack.
- The view shares no slice and no map with the pack: copy with `slices.Clone` and `maps.Clone` (or loops). Never change the loaded pack.

Tests first, in `schema/pack_standalone_test.go`: `TestPackStandaloneView` loads packs through `LoadPack` in a temp realm and checks each criterion, including the mutation of the view's maps and slices and then the loaded pack against the values it had before.

## pack-standalone-leaf-T004: docs/architecture.md describes leaf.standalone and the standalone view

- **Acceptance criteria:**
  - [ ] `docs/architecture.md` names `leaf.standalone`, its keys `template`, `needs`, `settings`, `make`, `checks` and `commands`, and `Pack.Standalone`.
  - [ ] The new text sits beside the item that describes `leaf.contract` and `leaf.contract_copy`, and no other line of the page changes.
  - [ ] `go test ./...` passes, `docs_test.go` included.
- **Named test:** docs_test.go: TestArchitectureNamesThePackStandaloneBlock
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** pack-standalone-leaf-T003

### What the plan says

Add a short description of the block `leaf.standalone` and the view `Pack.Standalone` to `docs/architecture.md`, as a new item right after the item that begins `- The source \`api_contract\`` (the one that describes `leaf.contract` and `leaf.contract_copy`). Change nothing else in the page.

Say, in short sentences:

- `pack.yaml` `leaf.standalone` describes the leaf when it consumes no other leaf. Its keys: `template` (required: a folder of the realm that holds every file of `leaf.first_commit`; it need not hold `leaf.contract_copy.path`), `needs`, `settings`, `make`, `checks` (the ladder) and `commands` (check commands by name).
- What the load refuses: an unknown key; a template outside the realm, not a folder, or missing a first-commit file; an unknown or repeated need; a setting whose need is not in `leaf.standalone.needs`, or with `consumes` (a standalone leaf consumes no leaf); a make command that is not one command line; a ladder check that neither the pack's `checks` nor `commands` defines, or one named twice; an empty command; a ladder without the `leaf.captures` or `leaf.contract_copy` check when those are set, or with the `leaf.renders` check; the block beside `leaf.contract`.
- `Pack.Standalone` returns the pack as a standalone leaf sees it: the block's own needs and settings, nothing inherited; the block's template; the pack's checks with `commands` laid over them; `make` and the ladder from `leaf` when the block names none. It shares no slice or map with the pack. On a pack without the block it returns the pack itself.

Test first: add `TestArchitectureNamesThePackStandaloneBlock` to `docs_test.go`, in the style of the tests there: it reads `docs/architecture.md` and reports each of `leaf.standalone`, `Pack.Standalone` and `commands` that the page does not mention. Do not change the existing tests.

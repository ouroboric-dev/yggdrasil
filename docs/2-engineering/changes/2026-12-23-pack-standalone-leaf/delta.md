---
title: "A realm's pack can describe a standalone leaf delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in gungnir schema/pack.schema.json, leaf.standalone
  - Will read: `leaf` in `pack.yaml` takes an optional object `standalone`. It describes the leaf as it is when it consumes no other leaf. Its keys are `template` (required, a non-empty string), `needs` (a list of need names), `settings` (runtime settings by name, in the forms of the pack's top-level `settings`), `make` (`lint` and `test`, both required, as `leaf.make`), `checks` (the ladder: a list of check names matching `^[a-z][a-z0-9-]*$`) and `commands` (an object: each key a check name matching `^[a-z][a-z0-9-]*$`, each value a list of at least one non-empty string, as the pack's `checks`). In Go, `PackRecipe` gains the field `Standalone *PackStandalone` (`yaml:"standalone"`), and `PackStandalone` holds `Template`, `Needs`, `Settings`, `Make`, `Checks` and `Commands`.
- **R2** (added), in gungnir schema/pack.go, LoadPack
  - Will read: A pack whose `leaf.standalone` is `{template: templates/site, settings: {PORT: {value: "3000"}}, checks: [lint, prerender], commands: {prerender: [/opt/ygg/checks/prerender.sh]}}`, in a realm where `templates/site` is a folder that holds every file of `leaf.first_commit` and the pack defines `lint` under `checks`, loads with no error. `p.Leaf.Standalone.Template` is `templates/site`, `p.Leaf.Standalone.Settings["PORT"]` is the fixed value `3000`, `p.Leaf.Standalone.Checks` is `[lint, prerender]` and `p.Leaf.Standalone.Commands["prerender"]` is `[/opt/ygg/checks/prerender.sh]`.
- **R3** (added), in gungnir schema/pack.schema.json, leaf.standalone
  - Will read: The load refuses an unknown key in `leaf.standalone`, as it refuses one in `leaf`. Example: `standalone: {tmplate: templates/site}` fails, and the error names `tmplate`. A block with no `template` fails, and the error names `template`.
- **R4** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load refuses a `leaf.standalone.template` that is not a folder inside the realm. `template: ../x` fails, and the error names `leaf.standalone.template`. A path inside the realm that is not a folder, or does not exist, fails with an error that names `leaf.standalone.template` too.
- **R5** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load refuses a `leaf.standalone.template` folder that lacks a file `leaf.first_commit` names, or holds it as other than a regular file. Example: with `first_commit: [LICENSE]` and no `templates/site/LICENSE`, the load fails, and the error names `first_commit` and the missing file.
- **R6** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load checks `leaf.standalone.needs` as it checks the pack's `needs`, on their own: a need need not be in the pack's top-level `needs` (decision q4). `needs: [redis]` fails with an error that names `redis` and the valid needs; `needs: [s3, s3]` fails with an error that names `s3` and says `twice`. `needs: [s3]` on a pack with no top-level `needs` loads.
- **R7** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load checks each setting of `leaf.standalone.settings` as it checks a setting of the pack's `settings` (`PackSetting.check`: one form, and only the `{host}` and `{port}` placeholders). A setting in the need form whose need is not in `leaf.standalone.needs` fails, and the error names `settings`, the setting and the need. Example: `settings: {S3_BUCKET: {need: s3, format: "{host}"}}` with no `needs` fails, even when the pack's top-level `needs` holds `s3`.
- **R8** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load refuses a setting of `leaf.standalone.settings` in the `consumes` form, because a standalone leaf consumes no leaf. Example: `settings: {API_URL: {consumes: api, format: "http://{host}:{port}"}}` fails, and the error names the setting and says `consumes no leaf`.
- **R9** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load refuses a `leaf.standalone.make` whose `lint` or `test` is not one command line, as it refuses one in `leaf.make`. Example: `make: {lint: "a\nb", test: t}` fails, and the error names `leaf.standalone.make.lint` and says `one command line`.
- **R10** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load checks the ladder `leaf.standalone.checks` as it checks `leaf.checks`, except that a check is defined when the pack's `checks` or `leaf.standalone.commands` defines it (decision q2). `checks: [nope]`, with `nope` in neither, fails with an error that names `nope`; `checks: [lint, lint]` fails with an error that names `lint` and says `twice`. A name in `commands` that the ladder does not use is not refused (decision q2).
- **R11** (added), in gungnir schema/pack.schema.json, leaf.standalone
  - Will read: The load refuses a command of `leaf.standalone.commands` that is empty. Example: `commands: {lint: []}` fails, and the error names `lint`. A command list with an empty string fails too.
- **R12** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load checks the standalone ladder against the leaf's capture, render and contract-copy checks, as it checks `leaf.checks` (decision q1). The standalone ladder is `leaf.standalone.checks`, or `leaf.checks` when the block names none. With `leaf.captures` set, a standalone ladder without that check fails, and the error names `captures`. With `leaf.contract_copy` set, a standalone ladder without `leaf.contract_copy.check` fails, and the error names `contract_copy`. With `leaf.renders` set, a standalone ladder that holds that check fails, and the error names `renders`. With `leaf.captures` or `leaf.contract_copy` unset, the ladder need not hold such a check.
- **R13** (added), in gungnir schema/pack.go, LoadPack
  - Will read: The load refuses `leaf.standalone` in a `leaf` that has `contract`: a leaf whose contract others copy cannot be standalone. The error names `leaf.contract` and `leaf.standalone`.
- **R14** (added), in gungnir schema/pack.go, LoadPack
  - Will read: With `leaf.contract_copy` set, the standalone template need not hold the file at `leaf.contract_copy.path`. Example: with `contract_copy: {path: contracts/api.openapi.yaml, check: contract}` and a standalone template with no `contracts/api.openapi.yaml`, the pack loads (when the ladder holds `contract`, as R12 asks).
- **R15** (added), in gungnir schema/pack.go, Pack.Standalone
  - Will read: `(*Pack).Standalone() *Pack` returns the pack as a standalone leaf sees it. On a pack with `leaf.standalone`, it returns a new `Pack` in which `Needs` and `Settings` are the block's own (nothing inherited from the pack: empty when the block names none); `Checks` is the pack's `checks` with the block's `commands` laid over them (a name in `commands` replaces the pack's command of that name or adds one); `Leaf` is a new `PackRecipe` with `Template` the block's, `Make` the block's or `leaf.make` when the block names none, `Checks` the block's ladder or `leaf.checks` when the block names none, and `Standalone` nil; every other field, `Leaf.ContractCopy` included, is as in the pack. Example: on a pack with `needs: [s3]`, a setting `S3_BUCKET` and a block with no `make` and no `checks`, the view has no needs, no `S3_BUCKET` setting, the block's template, and `leaf.checks` and `leaf.make`.
- **R16** (added), in gungnir schema/pack.go, Pack.Standalone
  - Will read: The view shares no slice and no map with the loaded pack. With a block whose `commands` replaces `lint`, the view's `Checks["lint"]` is the block's command and the pack's `Checks["lint"]` is its own command. After a caller sets or deletes a key of the view's `Checks` or `Settings`, or changes an element of the view's `Leaf.Checks` or `Needs`, the loaded pack's `Checks`, `Settings`, `Needs`, `Leaf.Checks` and `Leaf.Standalone` are unchanged.
- **R17** (added), in gungnir schema/pack.go, Pack.Standalone
  - Will read: On a pack without `leaf.standalone` (and on a pack without `leaf`), `p.Standalone()` returns `p` itself: `p.Standalone() == p`.
- **R18** (added), in gungnir schema/pack.go, LoadPack
  - Will read: A `pack.yaml` without `leaf.standalone` loads, is refused and behaves exactly as before, with the same error texts. The meaning of the pack's top-level `needs`, `settings` and `checks` and of every other `leaf` key is unchanged, and the loaded pack's `checks` never take a command from `standalone.commands`. `go test ./...` in `engine/gungnir` passes, with no existing test changed.
- **R19** (added), in gungnir docs/architecture.md, the item on what a realm and a project say about each other
  - Will read: `docs/architecture.md` describes, beside the other `leaf` keys, the block `leaf.standalone` (its keys `template`, `needs`, `settings`, `make`, `checks` and `commands`, and what the load refuses in it) and the standalone view `Pack.Standalone` (own needs and settings, the block's template, the pack's checks with `commands` over them, and `make` and the ladder inherited when the block names none). It changes nothing else in the page, and `docs_test.go` passes (decision q3).

## Leaves

The leaves the change touches:

- engine/gungnir

## Notes

- Decisions: q1 sets R12 (the captures and contract-copy refusals apply only when the leaf sets the field); q2 sets R10 (the ladder may name a check that only `standalone.commands` defines, and an unused command is not refused); q3 sets R19 (gungnir's docs/architecture.md describes the block and the view); q4 sets R6 and R7 (standalone needs are their own, and a standalone setting's need must be in `standalone.needs`).
- `schema/pack.schema.json` and `schema/pack.go` are under `schema/**`, which `engine/gungnir/guardrails.yaml` guards; the run stops for a person at that change, as the proposal expects.
- The error texts the requirements name for the block (such as `leaf.standalone.template`, `consumes no leaf`) are new texts. Reusing today's checks for the block must not change any error text of the existing checks (R18).
- The umbrella's v0 spec §9.4 is not changed: the proposal edits no file outside `engine/gungnir`. The `where` of each requirement names the gungnir file that carries it.
- The steps web-only-T001 (R1-R14) and web-only-T002 (R15-R17) in docs/2-engineering/changes/2026-12-23-web-only-product/tasks.md match this delta; R19 is not in those tasks yet and needs a step of its own or a line in one of them.

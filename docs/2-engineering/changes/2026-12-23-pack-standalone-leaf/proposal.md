---
title: "A realm's pack can describe a standalone leaf proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

Today a build realm's `pack.yaml` describes one shape of its leaf. `leaf` names one template, one make block and one check ladder, and the pack's top-level `needs` and `settings` apply to every leaf of the realm. A web leaf of `midgard-react` that consumes no API leaf needs a second shape: another template, no store, only `PORT` and `HOST`, and some checks of its own. This is backlog item B-572, the first step of B-566 (the web-only product). Odin and the web realm build on it, and they cannot start until the pack format can say what the second shape is.

## What changes

- `leaf` in `pack.yaml` takes an optional block `standalone` that describes the leaf as it is when it consumes no other leaf.
- The block holds `template` (required), `needs`, `settings`, `make`, `checks` (the ladder) and `commands` (check commands by name, which replace or add to the pack's `checks` for this shape only).
- `standalone.template` must be a folder inside the realm that holds the files `leaf.first_commit` names; the load refuses it otherwise.
- The load refuses an unknown key in the block, as it refuses one in `leaf`.
- The load checks the block's needs, settings, make commands and ladder as it checks the pack's needs and settings and the leaf's make commands and ladder: an unknown need, a need named twice, a setting that names a need the block lacks, a make command that is not one command line, an undefined check or a check named twice is refused.
- The load refuses a standalone setting with `consumes`, because a standalone leaf consumes no leaf.
- The load refuses a standalone ladder that lacks the check `leaf.captures` names, that lacks the check `leaf.contract_copy` names, or that holds the check `leaf.renders` names.
- The load refuses the block in a `leaf` that has `contract`: a leaf whose contract others copy cannot be standalone.
- With `leaf.contract_copy`, the standalone template need not hold the copy's file.
- A pack offers a view of itself as a standalone leaf sees it: the block's own `needs` and `settings` (nothing inherited from the pack), the block's template, the pack's check commands with the block's `commands` laid over them, and the block's `make` and ladder, or the leaf's where the block names none.
- On a pack without the block, that view is the pack itself.
- A change made to the view does not change the loaded pack.

## What does not change

- A `pack.yaml` without `leaf.standalone` loads, is refused and behaves exactly as today, and every existing pack test passes unchanged.
- The meaning of the pack's top-level `needs`, `settings` and `checks`, and of `leaf.template`, `leaf.make`, `leaf.checks`, `leaf.captures`, `leaf.renders`, `leaf.contract` and `leaf.contract_copy`, for a leaf that consumes another leaf.
- A check that `standalone.commands` replaces keeps its pack command for a leaf with an API: the loaded pack's `checks` do not change.
- The leaves file (`leaves.yaml`) gains no field: nothing in it says a leaf is standalone.
- The rules of a runtime realm's pack (`provides`, `product`, `compose_version`) and the refusals that keep a runtime realm from holding a leaf.
- The other pack blocks: `leaves`, `services`, `sandbox`, `routing`, `scenarios`, `design_input`.
- No other leaf, library, realm or the umbrella is edited; Odin and `midgard-react` keep reading the pack as today until their own steps of B-566.
- No guardrail, approval point, sandbox setting or security test is weakened, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test written before the change fails on the parent commit because the pack has no standalone block, and passes after it.
- A pack whose `leaf.standalone` names a template, a `PORT` setting, a ladder and a replaced check command loads, and the loaded pack holds those values.
- Each refusal the item lists (no template, a template outside the realm, a template missing a first-commit file, a misspelled key, an unknown or repeated need, a setting naming a missing need, a setting with `consumes`, a make command over two lines, an undefined or repeated check, an empty command, a ladder without the captures check, a ladder with the renders check, a ladder without the contract-copy check, and the block beside `leaf.contract`) makes the load fail with an error that names the fault.
- With `leaf.contract_copy` set, a standalone template that has no file at the copy's path loads.
- On a pack with `needs: [s3]`, an `S3_BUCKET` setting and a block that names no `make` and no `checks`, the standalone view has no needs, no `S3_BUCKET`, the block's template, and the leaf's ladder and make commands.
- With a block that replaces the `lint` command, the view's `lint` is the block's command and the pack's `lint` is unchanged.
- After a caller changes the view's checks, ladder or settings, the loaded pack is unchanged.
- On a pack without the block, the standalone view is the same pack.
- `go test ./...` in `engine/gungnir` passes with no existing test changed.

## Risks

- `schema/**` is guarded by `engine/gungnir/guardrails.yaml` (every contract and file format). Both files the item names are under it, so the run stops for a person at that guarded change. This is expected and must not be planned around.
- Odin, `midgard-react` and other callers read the pack's fields directly. If the view shared slices or maps with the pack, a caller that changes the view would silently change the pack for leaves with an API.
- A loose schema for the block would let a misspelled key pass and be ignored, so a realm would believe it set something it did not.
- A standalone ladder that drops the captures check would let screens of a UI leaf go unphotographed; a ladder that drops the contract-copy check would let a copied contract go unchecked. The load must refuse both.
- Reusing today's checks of needs, settings, make and ladder for the block could change the wording of an existing error, which a test or a caller may match on.
- Gungnir's `docs/architecture.md` describes the pack's `leaf` keys and is pinned by `docs_test.go` for some words; it will not describe the new block unless that is asked for (see the open questions).

## Decisions

- **Decided 2026-12-23:** The second shape is a block `standalone` inside `leaf` of the realm's own `pack.yaml`, not a new realm.
  The founder chose option A, a second shape inside `midgard-react`, in the web-only product proposal, and the item builds on it.
- **Decided 2026-12-23:** The block inherits `make` and the ladder from `leaf` when it names none, and inherits no `needs` and no `settings`.
  The item says so: a standalone leaf needs no store and no setting wired from another leaf, so it must not get them by default.
- **Decided 2026-12-23:** Both parts, the block with its load checks and the standalone view, are done in this change, test first, in `engine/gungnir` alone.
  The item asks for both parts in one item and limits the change to the leaf `gungnir`.

## Open questions

- **q1:** Should the ladder refusals apply only when the leaf sets the field: refuse a missing captures check only when `leaf.captures` is set, and a missing contract-copy check only when `leaf.contract_copy` is set? The item states them without that condition; the proposal reads them with it.
  (Who can answer: The founder, or the author of B-572.)
- **q2:** Should the load refuse a name in `standalone.commands` that the standalone ladder does not use, or a block whose ladder names a check defined only in `standalone.commands`? The item says `commands` may add checks but not whether the ladder may name them.
  (Who can answer: The founder, or the author of B-572.)
- **q3:** Should gungnir's `docs/architecture.md` describe the new `leaf.standalone` block and the standalone view? The item names only `schema/pack.go` and `schema/pack.schema.json`.
  (Who can answer: The owner of `engine/gungnir`.)
- **q4:** Must each need of `standalone.needs` also be in the pack's top-level `needs`, or may the standalone shape name a need the leaf with an API does not have?
  (Who can answer: The founder, or the author of B-572.)

## Notes

- Today the pack's `needs` and `settings` sit at the top of `pack.yaml`, not inside `leaf`; `template`, `make` and `checks` sit inside `leaf`. The standalone view replaces the top-level `needs` and `settings` and the leaf's `template`, `make` and `checks`.
- No pack in `realms/` uses the block yet; `midgard-react` gains it in a later step of B-566.
- The steps of this change are already written in `docs/2-engineering/changes/2026-12-23-web-only-product/tasks.md` as web-only-T001 and web-only-T002.

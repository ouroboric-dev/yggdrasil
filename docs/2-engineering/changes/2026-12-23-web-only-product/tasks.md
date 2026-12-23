---
title: "A product that is only a web app tasks"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or
> superpowers:executing-plans to implement these tasks. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** a build realm's pack can describe a second, standalone shape of its leaf.

**Architecture:** `leaf.standalone` in `pack.yaml` names what differs. `(*Pack).Standalone()` returns the pack as a
standalone leaf sees it, so Odin's code keeps reading the same fields and only chooses which pack view to read.

**Tech stack:** Go, the JSON schema of `pack.yaml`.

**Spec:** [the proposal](proposal.md).

This plan covers step 1 of the proposal's "Leaves", `engine/gungnir`. Each later step gets its tasks here after the
one before is merged and its pin has moved, because its code builds on what merged.

## Global constraints

- Test first. Each new test fails on the parent commit for the reason its step gives.
- A pack with no `leaf.standalone` loads and behaves as before. Every existing test passes unchanged.
- `standalone` inherits `make` and the check ladder when it names none. It inherits no `needs` and no `settings`.
- A standalone leaf consumes no leaf.
- Work in `engine/gungnir`, on a branch.

## Review focus

- A realm's `standalone` block with a misspelled key: the load must refuse it, never ignore it.
- A check that `standalone.commands` replaces must not change the command of the same name for a leaf with an API.
- A caller that changes a slice or map of the view returned by `Standalone()` must not change the loaded pack.
- A ladder that drops `captures` while `ui` is true: the load must refuse it, or screens are never photographed.
- A `contract_copy` check that the standalone ladder does not hold: the load must refuse it.

## web-only-T001: the pack format has `leaf.standalone`

- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** nothing
- **Named test:** `schema/pack_standalone_test.go: TestPackStandalone`

**Files:**

- Modify: `schema/pack.go` (`PackRecipe`, `checkRecipe`, `checkContracts`)
- Modify: `schema/pack.schema.json` (`leaf.properties.standalone`)
- Test: `schema/pack_standalone_test.go` (new)

**Produces:**

```go
// in PackRecipe
Standalone *PackStandalone `yaml:"standalone"`

// PackStandalone is the shape of a leaf that consumes no leaf.
type PackStandalone struct {
    Template string                 `yaml:"template"` // required
    Needs    []string               `yaml:"needs"`
    Settings map[string]PackSetting `yaml:"settings"`
    Make     *PackMake              `yaml:"make"`     // nil: leaf.make
    Checks   []string               `yaml:"checks"`   // the ladder; empty: leaf.checks
    Commands map[string][]string    `yaml:"commands"` // by check name: replaces or adds to the pack's checks
}
```

- [ ] **Step 1: Write the failing tests** in `schema/pack_standalone_test.go`, with a realm folder made as
  `recipeRealm` in `pack_recipe_test.go` makes one, plus `templates/site/LICENSE`.

  `TestPackStandalone`: a pack whose `leaf.standalone` is
  `{template: templates/site, settings: {PORT: {value: "3000"}}, checks: [lint, prerender], commands: {prerender: [/opt/ygg/checks/prerender.sh]}}`
  loads, and `p.Leaf.Standalone` holds those values.

  `TestPackStandaloneRefused`, one subtest per row. Each load fails, and the error holds the text in quotes:

  | `standalone` | error holds |
  | --- | --- |
  | no `template` | `template` |
  | `template: ../x` | `leaf.standalone.template` |
  | a template without the `first_commit` file | `first_commit` |
  | `tmplate: templates/site` | `tmplate` |
  | `needs: [redis]` | `redis` |
  | `needs: [s3, s3]` | `twice` |
  | a setting with `need: s3` and no such need | `settings` |
  | a setting with `consumes: api` | `consumes no leaf` |
  | `make` with a newline in `lint` | `one command line` |
  | `checks: [nope]` | `nope` |
  | `checks: [lint, lint]` | `twice` |
  | `commands: {lint: []}` | `lint` |
  | a ladder without `leaf.captures` | `captures` |
  | a ladder with `leaf.renders` | `renders` |
  | a ladder without `leaf.contract_copy.check` | `contract_copy` |
  | any block beside `leaf.contract` | `leaf.contract` |

  `TestPackStandaloneKeepsNoContractFile`: with `contract_copy` set, a standalone template that has no file at
  `contract_copy.path` loads.

- [ ] **Step 2: Run the tests and see them fail.** `go test ./schema/ -run PackStandalone` fails to compile:
  `p.Leaf.Standalone undefined`.
- [ ] **Step 3: Implement** the type, the schema block (`additionalProperties: false`, `required: ["template"]`) and
  a `checkStandalone(file, dir string) error` that `checkRecipe` calls when the block is there. Reuse the checks of
  needs, settings, make and ladder that `checkRecipe` has; give them their prefix as a parameter.
- [ ] **Step 4: Run** `go test ./...`. All pass.
- [ ] **Step 5: Commit** `schema/pack.go`, `schema/pack.schema.json` and the test:
  `a pack can describe a standalone leaf (B-566)`.

## web-only-T002: the pack as a standalone leaf sees it

- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** web-only-T001
- **Named test:** `schema/pack_standalone_test.go: TestStandaloneView`

**Files:**

- Modify: `schema/pack.go`
- Test: `schema/pack_standalone_test.go`

**Consumes:** `PackStandalone` of T001.

**Produces:** `func (p *Pack) Standalone() *Pack`. It returns `p` itself when the pack has no `leaf.standalone`.
Otherwise it returns a copy in which:

- `Needs` and `Settings` are the block's;
- `Checks` is the pack's checks with `commands` laid over them;
- `Leaf` is a copy with `Template`, `Make` and `Checks` of the block (or the leaf's own where the block names none),
  and `Standalone` nil;
- every other field, `Leaf.ContractCopy` included, is as in `p`.

- [ ] **Step 1: Write the failing tests.** `TestStandaloneView`: on a pack with `needs: [s3]`, an `S3_BUCKET`
  setting and a block that names none of `make` and `checks`, the view has no needs, no `S3_BUCKET`, the block's
  template, and the leaf's ladder and make. With a block that replaces `lint`, the view's `Checks["lint"]` is the
  block's command and `p.Checks["lint"]` is unchanged. After a test changes `v.Checks`, `v.Leaf.Checks` and
  `v.Settings`, `p` is unchanged. `TestStandaloneViewOfAPackWithoutOne`: `p.Standalone() == p`.
- [ ] **Step 2: Run** `go test ./schema/ -run StandaloneView`. It fails: `p.Standalone undefined`.
- [ ] **Step 3: Implement** with `maps.Clone` and `slices.Clone`.
- [ ] **Step 4: Run** `go test ./...`. All pass.
- [ ] **Step 5: Commit** both files: `the standalone view of a pack (B-566)`.

## Step 2: `engine/odin` (B-573)

The item [B-573](../../backlog.md) holds the step. The run of the change graph plans its tasks from it. The review
focus of the step:

- A project with a standalone web leaf and a web leaf with an API of one realm: each leaf gets its own shape, and the
  needs of both are checked.
- A resumed run reads the same shape as the run that started it.
- A leaf that a run creates and a leaf the project already has get the same shape for the same `consumes`.
- The rules of both shapes, given before the leaves file exists, must not be mistaken for two realms.

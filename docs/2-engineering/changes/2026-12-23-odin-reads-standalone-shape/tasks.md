---
title: "Odin reads the standalone shape of a realm's leaf tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## odin-reads-standalone-shape-T001: A realm gives a leaf its shape, with gungnir at its main

- **Acceptance criteria:**
  - [ ] `ForLeaf(nil)` on a realm whose pack has `leaf.standalone` returns a realm with `Standalone` true, `Pack.Leaf.Template` the standalone template, and `Pack.Needs`, `Pack.Settings` and `Pack.Leaf.Checks` of the standalone block.
  - [ ] `ForLeaf([]string{"services/api"})` on the same realm, and `ForLeaf(nil)` on a realm with no block, return the realm itself, with `Standalone` false.
  - [ ] The shaped copy keeps the realm's `Name`, `Version`, `Dir`, `Hash`, `Stack` and `Acceptance`, and the original realm's pack is unchanged.
  - [ ] `go.mod` requires gungnir at the pseudo-version of `27a569af`, `go.sum` matches, no other module is added, and `GOWORK=off go build ./...` passes.
- **Named test:** internal/realm/shape_test.go TestALeafThatConsumesNoLeafGetsTheStandaloneShape
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** nothing

### What the plan says

Move gungnir and add the one helper that gives a leaf its shape.

1. `go.mod`: replace `github.com/ouroboric-dev/gungnir v0.0.0-20261223101921-18d844deef89` with the pseudo-version of gungnir commit `27a569af9137c26dabdd89fc875f07da2e8d7daf` (on gungnir's main; it has `schema.Pack.Standalone()`). Get it with `GOWORK=off go get github.com/ouroboric-dev/gungnir@27a569af9137`, then `GOWORK=off go mod tidy`. No other module enters `require`. Edit nothing else for the move.

2. `internal/realm/realm.go`: add to `type Realm` a field `Standalone bool` (this realm value is the standalone shape of its realm's leaf). Add the method `func (r *Realm) ForLeaf(consumes []string) *Realm`:

   - When `r.Pack.Leaf` is nil, or `r.Pack.Leaf.Standalone` is nil, or `len(consumes) > 0`, it returns `r` itself.
   - Otherwise it returns a new `*Realm` that copies `r` (Name, Version, Dir, Hash, Stack, Acceptance) with `Pack: r.Pack.Standalone()` and `Standalone: true`. It does not change `r` or its pack.

   Only `consumes` decides; the leaf's path, name and files and the pack's `ui` decide nothing. Document the method in the file's comment style.

3. New test file `internal/realm/shape_test.go`. Build a realm in a temporary folder whose `pack.yaml` has top-level `needs: [postgres]`, a `leaf.template` of `templates/api` and a `leaf.standalone` with `template: templates/site`, `needs: [s3]`, a fixed `PORT` setting of `3000`, `checks: [lint, prerender]` and `commands: {prerender: [/opt/ygg/checks/prerender.sh]}`; both templates hold the `first_commit` file. Load it with `realm.Load` and check the criteria. The test fails on the parent commit because `ForLeaf` does not exist.

## odin-reads-standalone-shape-T002: A task on a standalone leaf runs the standalone check ladder

- **Acceptance criteria:**
  - [ ] `Setup.RealmOf("apps/site")` for a leaf with `consumes: []` in `umbrella.yaml`, of a realm with the block, returns the standalone shape; for `apps/web` with `consumes: [services/api]` of the same realm it returns the shape with an API.
  - [ ] `Setup.NodeRealm` of a loop node that names the realm and works in `apps/site` returns the standalone shape.
  - [ ] The recipe the plan is given for `apps/site` (`Setup.recipeOf`) names the ladder `[lint, prerender]`; for `apps/web` it names `leaf.checks`.
  - [ ] A task loop on `apps/site` runs `lint` with the pack's command, then `prerender` with `/opt/ygg/checks/prerender.sh`, and its check results name those two checks; a task on `apps/web` runs `leaf.checks` with the pack's commands.
  - [ ] A node on a leaf that the run creates passes the run-start check when the check it names is defined by either shape of its realm.
- **Named test:** internal/run/shape_test.go TestAStandaloneLeafIsReadFromTheStandaloneShape
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** odin-reads-standalone-shape-T001

### What the plan says

Make the run's realm lookup give each leaf its shape, so the checks, captures, the plan's recipe and the run-start check follow it.

`internal/run/run.go`:

- `Setup.RealmOf(repo)`: when the umbrella has a child at `repo`, return the loaded realm (or the graph pack, in its branch) through `ForLeaf(u.Children[repo].Consumes)` (the helper `(*realm.Realm).ForLeaf` of `internal/realm/realm.go`). A leaf the umbrella does not hold keeps today's answer.
- `Setup.NodeRealm(n)`: when `n.Realm` names a loaded realm, return it through `ForLeaf` with the consumes of `n.Repo` in the umbrella. The errors stay word for word.
- `Setup.recipeOf` and `realmRecipe` then name the shaped `leaf.checks`; change nothing else there.
- The run-start check of a node's checks (in the function that builds `s.Create`, around the loop `for _, c := range n.Checks`): for a node whose repo is in `s.Create` (the run creates it, so its consumes is not known yet), accept a check that `rl.Pack.Checks` or `rl.Pack.Standalone().Checks` defines. Its error stays word for word.

`internal/engine/loop.go` (`loopSteps.Check`, `captureSpec`) and `internal/engine/engine.go` read `NodeRealm`; they need no change, and the capture rung (`leaf.captures`) then takes the shaped command. Do not edit `internal/engine/gates.go` or `internal/engine/land.go`: they take the checks the loop chose.

Tests, written first:

- New `internal/run/shape_test.go`: a project whose `umbrella.yaml` has `apps/site` (`consumes: []`) and `apps/web` (`consumes: [services/api]`) pinned to a test realm whose pack has `leaf.checks: [lint]`, top-level `checks: {lint: [...], prerender: [...]}`, and `leaf.standalone` with `checks: [lint, prerender]` and `commands: {prerender: [/opt/ygg/checks/prerender.sh]}`. Check `RealmOf`, `NodeRealm` and `recipeOf` as the criteria say.
- New `internal/engine/standalone_loop_test.go`: with the same realm (built as a `realmFiles`, like the helpers of `internal/engine/realms_test.go`), a task loop on the standalone leaf records check results for `lint` and `prerender` and runs `prerender` with the standalone command; a loop on the leaf with an API runs `lint` only, with the pack's command.

A realm with no `leaf.standalone` behaves as today; every existing test passes unedited.

## odin-reads-standalone-shape-T003: Sandboxes and needs checks ask the needs of each leaf's shape

- **Acceptance criteria:**
  - [ ] With top-level `needs: [postgres, s3]` and standalone `needs: [s3]`, the sandbox of a standalone leaf starts `s3` and not `postgres`; with standalone `needs: []` it starts no runtime service.
  - [ ] The sandbox of a leaf with an API still starts the providers of its realm's top-level needs and of the shapes of the leaves it consumes.
  - [ ] With top-level `needs: [postgres]`, standalone `needs: [s3]`, one leaf of each shape and a runtime realm that provides only `postgres`, `Setup.CheckNeeds` fails with today's message naming `s3` and the realm; with a runtime realm that provides both, it passes.
  - [ ] A project whose leaves of a realm with the block are all standalone is asked only the standalone needs: top-level `needs: [s3]`, standalone `needs: []` and a runtime realm that provides nothing pass the check.
- **Named test:** internal/services/services_test.go TestForStartsTheNeedsOfTheStandaloneShape
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** odin-reads-standalone-shape-T002

### What the plan says

Count each shape a project holds where its needs are asked.

`internal/services/services.go`, `For`: the loader's `Leaf(repo)` now returns the leaf's shape (the run's loader calls `Setup.RealmOf`). Today `For` keeps one realm per name; keep one per name and shape instead (`x.Name == r.Name && x.Standalone == r.Standalone`), so a sandbox that holds both shapes of one realm asks the needs of both. The realm's own services (`Pack.ServiceList()`) are alike in both shapes and are added as today. `Provider` and its messages do not change.

`internal/run/prepare.go`: add `func (s *Setup) leafShapes(extra []*realm.Realm) ([]*realm.Realm, error)`: the realms of `s.projectLeaves()` through `RealmOf` (shaped), the graph pack when `s.Create` is not empty, and `extra`, one entry per realm name and shape, sorted by name with the shape with an API first. `CheckNeedsWith` iterates `leafShapes(extra)` instead of `leafRealms(extra)`; its message stays word for word. Leave `leafRealms` as it is: `ScenariosRealm` and `acceptanceRealms` keep one entry per realm name.

Tests, written first: in `internal/services/services_test.go` add `TestForStartsTheNeedsOfTheStandaloneShape` with the file's `loader`, `niflheim` and a realm built with `leaf.standalone` (shape it with `ForLeaf`), covering the first two criteria. In new `internal/run/shape_needs_test.go`, cover the last two criteria through `Setup.CheckNeeds` on a project with leaves of the test realm.

## odin-reads-standalone-shape-T004: init creates a standalone leaf from the standalone template

- **Acceptance criteria:**
  - [ ] `init` on a leaves file with `apps/site` (`consumes: []`) of a realm with the block creates the leaf whose first commit holds `leaf.first_commit` read from `templates/site`, and whose template commit holds `site.txt` and no `api-only.txt`.
  - [ ] `init` with `apps/web` consuming a leaf of the same realm creates it from `leaf.template`: it holds `api-only.txt` and no `site.txt`, with today's two commits.
  - [ ] Top-level `needs: [s3]`, standalone `needs: []`, one standalone leaf and a runtime realm that provides nothing: `init` passes the needs check and creates the leaf; an unmet standalone need fails with today's message and creates no leaf.
  - [ ] A standalone template with no `Containerfile` is refused before any leaf is created, with today's message; a leaf with an API of the same realm is checked against `leaf.template`.
  - [ ] A leaves file that changes what an existing leaf consumes is still refused with `rewiring a leaf that exists is not something a run does`.
- **Named test:** internal/engine/init_standalone_test.go TestInitCreatesAStandaloneLeafFromTheStandaloneTemplate
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** odin-reads-standalone-shape-T003

### What the plan says

Make `init` read a new leaf's shape from the leaves file (`docs/leaves.yaml`): its `consumes` there selects it.

`internal/engine/init.go`:

- `planLeafRealms`: the `leaves` it returns are `set.Realms[spec.Leaves[p].Realm].ForLeaf(spec.Leaves[p].Consumes)`, one per leaf, so `CheckAcceptance`, `CheckNeedsWith` (which now counts each shape once) and `CheckRealmPrompts` get the shapes.
- `checkStarterRealms`: for each leaf, read the realm through `ForLeaf` with its consumes (the umbrella's for a leaf the project has, the leaves file's for a new one) before it checks `Pack.Leaf.Make`, the template's `Containerfile` and its dev container. Its messages stay word for word.
- `initLeaf`: take `rl := s.Realms.Realms[l.Realm].ForLeaf(l.Consumes)` and `recipe := rl.Pack.Leaf`, so the first commit reads `recipe.FirstCommit` from the shaped template and the template commit (`copyTemplate(filepath.Join(rl.Dir, recipe.Template), ...)`, subject `ygg: run <run>, node <node>: the <realm> template`) copies the standalone template.
- `checkLeaves` keeps refusing a changed `consumes` of an existing leaf with today's message; add no other rule.

Tests, written first, in new `internal/engine/init_standalone_test.go`: a `realmFiles` helper `standaloneRealm()` for the test realm `vanaheim-toy` 0.1.0, whose pack has `leaf.template: templates/api` (with `LICENSE`, `api-only.txt`, `AGENTS.md`, `Containerfile`, `.devcontainer/devcontainer.json`), `leaf.first_commit: [LICENSE]`, `leaf.make`, top-level `needs` and `settings`, and `leaf.standalone` with `template: templates/site` (with `LICENSE`, `site.txt`, its own `AGENTS.md`, `Containerfile`, `.devcontainer/devcontainer.json`), its own `needs`, `settings`, `make`, `checks` and `commands`. Use the runtime helpers of `internal/engine/init_runtime_test.go` (`runtimeFiles`, `writeLeaves`, `unmetIn`). Cover every criterion. The tests fail on the parent commit because init reads `leaf.template` for every leaf.

## odin-reads-standalone-shape-T005: Starter files of a standalone leaf use the standalone shape

- **Acceptance criteria:**
  - [ ] For a standalone leaf, the rendered starter model's service depends only on the providers of `leaf.standalone.needs`.
  - [ ] Its environment holds the resolved `leaf.standalone.settings` and none of the pack's top-level settings that the block does not name.
  - [ ] Its make commands are `leaf.standalone.make`, or `leaf.make` when the block names none, and its `Containerfile` is the standalone template's.
  - [ ] A leaf with an API of the same realm in the same umbrella gets today's starter files.
- **Named test:** internal/starter/starter_test.go TestAStandaloneLeafGetsTheStarterFilesOfItsShape
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** odin-reads-standalone-shape-T004

### What the plan says

Make the starter files (written by `init` and by `ygg starter`, both through `internal/starter`) read each leaf's shape from its `consumes` in `umbrella.yaml`.

`internal/starter/starter.go`:

- `Product.leaf(dir, c)`: after it finds `r := p.Realms[c.Realm]` and checks it, use `r = r.ForLeaf(c.Consumes)` for the `leaf` it returns, so `PORT`, and in `modelLeaf` the make commands, `ui`, needs and settings, come from the shape. The error messages stay word for word.
- `Product.Plan`: where it copies `LeafFiles` (`Containerfile`, `.dockerignore`) from `r.Pack.Leaf.Template`, take the realm through `ForLeaf` with the consumes of `p.Umbrella.Children[l.Dir]`, so a standalone leaf gets the standalone template's files.

`init` calls `starter.Product` after the leaves exist, so it needs no change here.

Test, written first: `TestAStandaloneLeafGetsTheStarterFilesOfItsShape` in `internal/starter/starter_test.go`, with an umbrella holding a standalone leaf and a leaf with an API of a realm with the block (top-level `needs: [postgres]` and a `DATABASE_URL` setting; standalone `needs: [s3]`, a `S3_ENDPOINT` setting, its own `make` and a `Containerfile` whose text differs from the API template's), and a runtime realm with starter templates that provides both needs, like the file's existing fixtures. Check `Product.Model()` and `Product.Plan()` as the criteria say.

## odin-reads-standalone-shape-T006: The realm rules give the rules of each shape under its own heading

- **Acceptance criteria:**
  - [ ] A `plan` session before `init`, with a spec leaf `apps/site` (consumes nothing) of a realm with the block, gets `### Realm <name> <version>: a leaf that consumes a leaf` then `### Realm <name> <version>: a standalone leaf, one that consumes no leaf`, each with ` Its leaves in this product: `apps/site`.` and its template's `AGENTS.md`.
  - [ ] A session after `init` with the same spec gets only the standalone heading, with `apps/site`; a session before any spec gets both headings with no leaves line; a realm without the block keeps `### Realm <name> <version>` and the section is byte for byte today's.
  - [ ] A standalone template with no `AGENTS.md` gets its heading and `This realm's template has no rules file (`templates/site/AGENTS.md`).`; two rules files of 20 KB each are both given whole; one over 32 KB fails the node naming the file.
  - [ ] The hash of each rules file read is kept in `run.json` under `<realm>:<path>` (`vanaheim-toy:templates/site/AGENTS.md`), and a standalone rules file changed since an earlier session of the run fails the node.
  - [ ] `docs/architecture.md` says a pack may give a leaf two shapes, that `consumes` selects the shape, and how the realm rules give both shapes or a leaf's shape; `go test ./internal/cli/` passes.
- **Named test:** internal/engine/realmrules_shape_test.go TestAPlanSessionBeforeInitGetsBothShapesAndASessionAfterGetsTheLeafsShape
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** odin-reads-standalone-shape-T005

### What the plan says

Give the `realm_rules` input the rules of each shape.

`internal/run/realmrules.go`:

- `RealmRules` gets two fields: `Standalone bool` (this part is the standalone shape) and `Shapes bool` (the realm's pack has `leaf.standalone`).
- Add `func (r *Run) ShapeRules(name string, standalone bool) (RealmRules, error)`. It is today's `RealmRules` body, but its file is `path.Join(<template>, RulesFile)` where the template is `leaf.standalone.template` when `standalone` is true and `leaf.template` otherwise. `RealmRules(name)` becomes `ShapeRules(name, false)`. The limit `MaxRealmRules` applies to each file alone, as today; it is not raised and no file is cut. The hash is kept, and a changed file refused, under `promptKey(rl.Name, out.File)`, as today, for either file. Asking `standalone` of a realm with no block is an error.

`internal/engine/realmrules.go`, `realmRulesBody`: build a list of parts, each a realm name and a shape, each part once, in this order: the realms in today's order (spec leaves' order, or the folder's names), and within a realm the shape with an API first.

- A realm with no block: one part, written exactly as today (heading `### Realm <name> <version>`).
- A realm with the block, with no spec: both parts.
- With a spec: for each spec leaf `p` of the realm, when `r.Setup.Project.Umbrella.Children[p]` is a leaf, the shape its `Consumes` selects (empty: standalone); otherwise both shapes. List `p` under each part it falls into.
- A part of a realm with the block has the heading `### Realm <name> <version>: a leaf that consumes a leaf` or `### Realm <name> <version>: a standalone leaf, one that consumes no leaf`. Then, as today, `Its leaves in this product: ...` when the part has leaves, then the rules file in its code block or the no-rules-file line with that shape's file.

The preamble, scope lines, runtime realms and failures stay as today; a realm that cannot be loaded still fails the node before its session.

`docs/architecture.md`: in the item that names `internal/engine/realmrules.go`, and the items on the needs, `init` and the starter files, add a brief sentence each: a realm's pack may give a leaf two shapes (`leaf.standalone`), the leaf's `consumes` selects it (consuming nothing is standalone), and the realm rules give both shapes before a leaf exists and a leaf's own shape after. Edit no other document.

Tests, written first, in new `internal/engine/realmrules_shape_test.go`, with the helpers of `internal/engine/realmrules_test.go` (`rulesRun`, `realmRulesSection`, `ruledRealm`) and a realm with the block whose two templates hold different `AGENTS.md` texts: a `plan` session before `init`, a session after `init`, a session with no spec, the no-rules-file line, two 20 KB files, a 33 KB standalone file, and a changed standalone file. Existing tests in `realmrules_test.go` pass unedited.

---
title: One library of stacks, not one repo per realm
status: draft
date: 2026-12-16
related: [2026-10-18-ginnungagap-design.md, ../../2-engineering/realm-readiness.md, ../../3-using/how-to/create-a-realm.md, ../roadmap.md]
style: direction
---

# One library of stacks, not one repo per realm

## Decision requested

Approve (or amend) this direction:

1. **Keep** the per-stack recipe pack, its pin per leaf, its hash in the run ledger, and its
   root-owned baked checks. (The mechanism is not removed.)
2. **Replace** one GitHub repo per stack with **one stack library**: one repo, one folder per
   stack, on the pattern Voluspa already uses for graphs.
3. **Replace** the 10-step create-a-realm procedure with **scaffold + one shared test harness +
   one PR**. "Rust tomorrow" becomes "add a folder tomorrow."
4. **Remove the graph-bump coupling**: the available-stacks list is injected into the spec stage
   at run start from the loaded pack store, instead of being hardcoded prose in the `software`
   graph prompt. Adding a stack no longer re-versions the graph or refuses existing projects.
5. **Add pack maturity** (`draft` → `ready`) so a new stack is usable the day its folder lands,
   visibly unvetted, and promoted only after a human reviews the prompt/egress/template items.
6. **Drop Ginnungagap** as a planned component. Its jobs (skeleton, shared pieces, readiness)
   are absorbed by the library + harness. The nine-domain mythology stays or goes as a pure
   branding decision, decoupled from architecture (separate founder call, §9).

Explicitly **not** proposed: one universal pack for all stacks; moving checks/prompts into leaf
repos; renaming `realm` fields in the first migration (separate proposal if ever).

## 1. Challenge

Adding a second backend flavor, a CLI stack, or Rust today means executing
`docs/3-using/how-to/create-a-realm.md`: ten steps across four repos
(the new realm repo, the `yggdrasil` umbrella, `ouroboric` scripts, `voluspa`), including
three founder-only token operations (create repo, bot installation access, push workflow
files/setup), a name screening on six registries filed as research, per-realm copies of the
structural Go tests, byte-copies of shared scripts, and — worst — step 8: editing the spec
prompt's hardcoded realm list, bumping the `software` graph version in two files, and moving
the umbrella pointer, after which every existing project is refused until its
`graph_version` is changed and committed.

This is not hypothetical. The engine leaves pin `nidavellir-go` 0.1.0 in `umbrella.yaml`,
and creating that third stack took a dedicated change (change graph CG-T08) and a whole new
repo, `realms/nidavellir-go`, built by copying `helheim-go` "without the API parts" (its
`pack.yaml` header says so). Its `AGENTS.md` now carries the sharing mechanism in prose:
"A check copied from `helheim-go` names, in its header, the commit it came from; a fix to a
check both realms share is made in both." Copy now, sync by convention later — that is how
stacks currently share.

The founder's question, sharpened over the discussion: *is one realm per stack buying
anything, or would one realm alone be enough — and must a new language really wait for a
whole new stack project?*

## 2. What a realm is today (agreed facts to re-verify, §8)

Since the Voluspa split (2026-10-19), a realm is a version-pinned per-leaf recipe pack;
the graph lives in Voluspa `software`:

- `pack.yaml`: check ladder (name → script under `/opt/ygg/checks/`), `leaf` recipe
  (singular `template`, `implementer`, check list — `PackRecipe` in
  `engine/gungnir/schema/pack.go`), `sandbox` (build context, egress,
  acceptance stack), `services`. See `realms/midgard-react/pack.yaml`, `realms/helheim-go/pack.yaml`.
- `devcontainer/`: Containerfile + check scripts baked root-owned (`a+rX,go-w` into
  `/opt/ygg/checks`), so the implementer can run checks but not edit them (RR-15).
- `prompts/implementer.md`: stack-specific implementer prompt. The web and Go API prompts
  share a skeleton (~60 lines each) but their middles are stack-specific and, on the
  contract, opposite: the web leaf *consumes* a contract it may not invent
  (`realms/midgard-react/prompts/implementer.md` "The API contract"); the Go API leaf *owns* the
  contract and generates data access via sqlc (`realms/helheim-go/prompts/implementer.md`
  "The contract moves with the code").
- `templates/`: disjoint starter trees (React/TS vs Go/sqlc/migrations).

Pinning and trust machinery:

- Each leaf pins `realm` + `realm_version` in `leaves.yaml`/`umbrella.yaml`
  (`engine/gungnir/schema/leaves.go`, `umbrella.go`); `factory.yaml` `realms.dir` locates the store.
- Odin hashes every file a run could read from each pack into `run.json`/ledger
  (`engine/odin/internal/run/state.go`: "a resume refuses a realm whose hash changed").
- The graph loop node is stack-agnostic (`realm: leaf` in
  `libraries/voluspa/software/graph.yaml`); per-leaf heterogeneity (web + API + CLI in one project,
  different checks/egress/services) comes entirely from the pin.
- Egress is per stack and minimal by rule (RR-19): npm hosts for web, Go module hosts for Go.
- `midgard-react` and `nidavellir-go` define `accept` checks + acceptance stacks (the web
  stack is web + Go + Chromium); every pointer move runs the accept check of every pinned
  stack that defines one.

Measured duplication between the two older realm repos (`origin/main`, 2026-12-16):
`midgard-react` 361 tracked files, `helheim-go` 202; 37 common paths, of which 12
byte-identical and 25 same-path-different (mostly reimplemented structural tests:
`pack_test.go`, `template_test.go`, `containerfile_test.go`, …). Both Containerfiles fetch
identical `oasdiff`/`vacuum`/`osv-scanner` binaries at identical SHA-256s. The
`devcontainer/checks/` trees total 4,539 lines (web) vs 1,382 (Go) including configs and
fixtures, with disjoint rung scripts (`web-*.sh` vs `go-*.sh`, plus the Go-only `authz`
binary built from realm code). A third stack now exists by copying: `realms/nidavellir-go`
(136 files) is `helheim-go` "without the API parts", its copied checks naming their source
commit and its fixes owed in both realms (§1).

## 3. Analysis: what per-stack buys, what it costs

### Buys (structural, not yet measured by experiment)

1. **Sandbox sized to the task** — Node+Chromium+Prism image vs Go+sqlc+golangci image,
   instead of one mega-image in every session.
2. **Least-privilege egress and services** — union lists would open every host (and start
   Postgres/SeaweedFS) for every leaf.
3. **Checks apply by construction** — the pin selects the whole ladder. No dispatcher/
   skip logic keyed on `go.mod`/`package.json` presence or a leaf-kind field; a skipped
   check is a silent hole, which the factory's anti-skip culture rejects.
4. **Prompt signal** — no irrelevant half, no conditional "if your leaf is…" around the
   opposite contract duties above; token cost paid per implementer turn.
5. **Independent pins/change rates** — a Playwright bump doesn't re-version Go projects;
   hash granularity is per stack.
6. **A template that exists before the leaf** — `init` creates leaves from the pin's
   template; the cold-start problem has no leaf to copy from.

### Costs (mostly packaging, not mechanism)

1. Repo-per-flavor ceremony: §1's ten steps, founder token ops, submodule/`go.work`/
   `check-repos.sh` wiring in separate PRs.
2. Duplicated shared pieces (`docs.sh`, `protected-common`, tool binaries in Containerfiles)
   policed by byte-drift checks; the planned cure, Ginnungagap's shared base stage,
   requires building a meta-realm first (itself blocked on iteration-2 GitHub remote,
   readiness runner, and an unresolved nested-build spike — Ginnungagap design §7, §8.4).
3. The spec prompt's hardcoded stack list couples Voluspa releases to stack additions and
   breaks existing projects on every addition (create-a-realm §8).
4. A stack choice at spec time that a human must keep current by editing graph prose.

### Alternatives considered

| Alternative | Verdict |
| --- | --- |
| Status quo + build Ginnungagap | Automates ceremony inside a run; keeps stack-first sequence, repo-per-flavor, graph bump; depends on unbuilt machinery. Rejected as the primary path. |
| One universal pack for all stacks | Rejected: Rust tomorrow still needs toolchain, egress, check dispatcher, prompt section, template variant added *inside* the pack — the stack reappears as unpinned conditionals; hash/egress/image granularity lost; every project re-pins for every stack's change. |
| Recipe inside each leaf repo | Rejected for trusted checks: the implementer writes the leaf. Host-reading pinned main-ref checks mitigates but smears updates across leaves and loses template-before-leaf. |
| Recipe in `factory.yaml` | Rejected: duplicates per project/operator; templates and check suites don't fit config; unversioned. |
| Rename only (`realm`→`stack`, same repos) | Churn with no functional gain; defer as separate decision (§9). |
| **One library, folder per stack (this proposal)** | Keeps all six "buys"; removes costs 1–3; cost 4 fixed by runtime injection (§5.4). |

Split of the Rust problem, for the record: the *inherent* part of a Rust stack is writing
toolchain recipe + rung scripts + prompt middle + template + human review of prompt/egress
— a few hundred lines of new scripts and configs by analogy with `nidavellir-go`'s checks
tree. The *ceremony* part is
§1. A universal realm does not reduce the inherent part by one line. This proposal attacks
the ceremony and the latency, not the content.

## 4. Goals / non-goals

Goals:

- Add a stack in **one PR in one repo**, with no founder-token operations and no change to
  Voluspa or to any existing project's pins.
- One source for shared pieces (check skeletons, `docs.sh`, `protected-common`, tool
  downloads); one parameterized harness proving every stack's pack/template/Containerfile/
  refusal behavior.
- A draft stack usable immediately, with its unvetted state visible in gate/ledger, and an
  explicit human promotion to `ready`.
- Byte-identical migration of `midgard-react`, `helheim-go` and `nidavellir-go` content; identical run
  behavior on the existing gallery-class project (scripted smoke first; real-agent run is a
  founder decision later).

Non-goals:

- A universal pack; leaf-hosted checks; any change to graph semantics or the check ladder
  rungs.
- Building Rust product support beyond using a minimal draft stack as the pilot-by-folder
  proof in Phase 5 (§6).
- Renaming `realm`/`realms.dir`/`realm: leaf` schema fields (Phase 7 option only).
- Deciding the nine-domain brand taxonomy (founder branding call; §9).

## 5. Design

### 5.1 Stack library layout

One new library repo (name/location: open decision §9; candidates: a new leaf such as
`stacks`, a folder inside `voluspa`, or `libraries/` in the regrouped yggdrasil tree).
Folders mirror Voluspa's graph folders:

```text
<library>/
  shared/                  # rung templates, docs.sh, protected-common, tool fetch snippets
  midgard-react/           # moved byte-identical in Phase 1
    pack.yaml
    prompts/implementer.md
    devcontainer/Containerfile, checks/…
    templates/web/…
  helheim-go/              # moved byte-identical in Phase 1
    …
  nidavellir-go/           # moved in Phase 1 (created by copying helheim-go, §1)
  rust/                    # example future folder; not created by this proposal
```

The pack contract is unchanged at first: `name`/`version` per folder, `checks`, `leaf`,
`sandbox`, `services`. Per-folder versions may differ within one checkout; the loader
already matches a pin against the folder's declared `pack.yaml` version (verify in §8),
so independent stack versioning survives the move to one repo. Leaf pins keep spelling
`realm: helheim-go` etc. — no project file changes in Phase 1–6.

`realms.dir` in `factory.yaml` now points at the library checkout instead of an umbrella
holding one checkout per realm. All tooling that resolves a realm by path
(`scripts/ygg-smoke-*.sh` `ygg_leaf` lookups, sandbox `--realm` builds, docs examples)
updates to the library layout; `--realm <name>` CLI spelling unchanged.

Open design problem to settle in Phase 3: shared pieces live *outside* a stack folder, but
`LoadPack` currently requires template/implementer/build paths to stay *inside* the pack
directory (`engine/gungnir/schema/pack.go` `checkRecipe`, sandbox checks). Options: (a) redefine
the pack root as the library root for path-containment (stacks may reference `../shared`),
with the hash covering referenced shared files; (b) generate copies into each folder at
stack-publish time, hash as today. Prefer (a) if the schema change is small; (b) is the
fallback that still kills manual drift.

### 5.2 Scaffold: `add a stack` in one command

A library script (deterministic, with tests in the library or `scripts/tests/` per umbrella
convention; a `ygg stack new` command is a later option, not required):

- Creates `<library>/<name>/` from rung templates shipped in `shared/`: `pack.yaml` skeleton
  (rungs 1–5 + `deps`, `maturity: draft`), check-script stubs, prompt skeleton with the
  common sections prefilled (read `AGENTS.md`; test-first; never commit; never edit checks)
  and a marked stack-specific middle, a minimal template (hello-world that the harness
  builds), Containerfile skeleton with the shared tool-fetch stage.
- Fails the harness until placeholders (digest pins ≥ agreed age, egress reasons, prompt
  middle, template code) are filled — same fail-don't-skip posture as
  `YGG_REQUIRE_TEMPLATES=1`.

The author (human or agent) writes only the language-specific content. No repo creation,
no name screening beyond folder-name collision (RR-11 human item retained, cheap version),
no submodule/`go.work`/`check-repos.sh` edits: the harness discovers folders.

### 5.3 One parameterized harness replaces per-realm tests

A single test suite in the library (Go, beside the pack schemas it already imports) iterates
every stack folder and runs, per stack: pack loads/validates and holds no graph (RR-08/12);
rung scripts exist (RR-16); Containerfile digests pinned + checks root-owned (RR-13/15);
template passes its own ladder in a copy (RR-17, fail-don't-skip); product CI shape (RR-18);
each rung refuses protected-file changes (RR-15 refusal tests, parameterized by the stack's
tool-config list). Human items remain human, recorded in the promotion PR: prompt review
(RR-20), egress minimality with per-host reasons (RR-19).

This replaces the copied `pack_test.go`/`template_test.go`/`containerfile_test.go` in each
realm repo, and absorbs most of realm-readiness RR-01…RR-22: repo-level items (CI, licences,
ruleset) exist once for the library; per-stack items are harness rows. The readiness
checklist doc is slimmed accordingly (Phase 6), not silently dropped.

### 5.4 Available stacks injected at run start (kill the graph bump)

Today `libraries/voluspa/software/prompts/spec.md` (lines 66–67) hardcodes: "The realms you may use,
and their versions: `helheim-go` 0.1.0 … `midgard-react` 0.1.0 … Use only these", and
create-a-realm §8 requires editing that list, updating
`TestTheSpecPromptNamesTheGallerysRealmsAtTheirVersions`, and bumping `software` in
`pack.yaml`/`graph.yaml`, refusing all projects pinned to the old graph version.

New behavior: Odin already loads the pack store during run preparation to validate pins.
The spec stage instead receives a generated "available stacks" context (name, version,
maturity, one-line leaf description from each folder's `pack.yaml`) assembled at run start —
mechanism to be pinned down in implementation (prompt-context assembly in Gleipnir/Odin;
the planner's scratch inputs gain a generated file; no graph node changes). Planner remains
constrained to listed stacks/versions; `doctor`/`init` continue to refuse a leaf pinning an
absent stack or version.

Consequences to verify (§8): adding a folder to the library requires **zero** Voluspa
changes and **zero** existing-project changes; the graph bump test is deleted/replaced by an
injection test; a run's ledger records which stacks (name/version/hash/maturity) were offered
and which each leaf pinned.

### 5.5 Pack maturity: `draft` → `ready`

Schema adds one optional field to `pack.yaml` (default `ready` for the three migrated stacks;
default `draft` for scaffolded ones):

- `draft`: usable in runs. Its checks are still baked root-owned from the library folder —
  maturity describes *vetting completeness*, never check location or trust boundary. The
  run header/ledger records maturity per pack; `ygg doctor` warns; spec/pointer gate files
  name draft stacks in play. Whether a gate *refuses* pointer moves on draft stacks (and
  whether `factory.yaml` can tighten that) is a founder decision (§9) — proposal default:
  warn-and-record only, promotion is a normal PR flipping the field with the human items
  (prompt review, egress reasons, harness green) as review checklist.
- `ready`: all harness rows green + human items recorded. Scaffold defaults to `draft`, so
  "Rust tomorrow" works the day the folder lands, without pretending unvetted checks are
  guardrails.

### 5.6 What happens to Ginnungagap and the nine domains

Ginnungagap's planned jobs — realm skeleton, shared base stage, readiness runner for realms —
are absorbed by §5.2–5.3 and §5.5. Recommendation: mark the Ginnungagap design superseded by
this proposal (dated records stay as written, per house style) rather than building a
meta-realm to automate a ceremony this proposal deletes. The nine-domain taxonomy
(Asgard…Muspelheim) becomes what it already is in code — a naming/brand layer with no
architectural force (`ValidRealm` is a dash-regex). Whether folder names keep myth names
(`midgard-react/`) or the taxonomy is retired from docs is a branding decision for the
founder (§9); this proposal is neutral and keeps names through migration to avoid churn.

`niflheim-local` (runtime realm: product services/start, consumed as umbrella `runtime:`,
not as a leaf recipe pin) is **out of scope** for Phase 1: it is a different consumption
shape. Decide separately whether its pack becomes a library folder under a runtime role or
stays its own repo. Do not force-fit it into the leaf-stack mold during migration.

## 6. Phased implementation (each phase its own change proposal/PRs when executed)

- **Phase 0 — Verify baselines (§8).** Re-run the evidence checks; record numbers in the
  change proposal. No code changes.
- **Phase 1 — Library + byte-identical move.** Create library; move the `midgard-react/`,
  `helheim-go/` and `nidavellir-go/` folders unchanged (pack hashes identical before/after); umbrella submodule
  swaps 3 repos → 1 (`niflheim-local` stays separate, §5.6); update `realms.dir` examples, smoke scripts, check-repos lists, docs.
  Old repos archived with a pointer README. Gate: scripted gallery smoke green, ledger
  pack names/versions/hashes unchanged.
- **Phase 2 — Shared harness.** Parameterized suite covers all three stacks (parity with the
  deleted per-realm tests listed by name); CI runs it once. Gate: every test deleted from
  the moved folders has a named harness equivalent passing.
- **Phase 3 — Shared pieces, one source.** Resolve §5.1 build-context question; `docs.sh`,
  `protected-common`, rung templates, tool fetches live once in `shared/`; stacks reference
  or generate from it; remove byte-drift check for stacks (in-repo reference or generation
  makes drift structural, not policed).
- **Phase 4 — Runtime stack injection.** Odin/Gleipnir prompt-context change; spec prompt
  loses hardcoded list; delete/replace the graph-bump test; no `software` version bump.
  Gate: §8 injection checks.
- **Phase 5 — Maturity + pilots.** `maturity` schema field + doctor/ledger/gate surfacing.
  Pilot A (migration proof): `nidavellir-go/` arrives as a folder in Phase 1; its copied-from-`helheim-go`
  checks (provenance headers, dual-fix rule) become `shared/` references in Phase 3.
  Pilot A2: scaffold a throwaway stack with the new command to prove the generator itself.
  Pilot B (proof of the headline claim): create a minimal `rust/` draft stack (pinned rust
  base, `cargo test`/`clippy`/`fmt --check` rungs, hello-world template) and run a scripted
  smoke leaf against it — counted in steps/PRs/founder-operations against the §1 baseline.
- **Phase 6 — Docs & standards.** `create-a-realm.md` → "Add a stack" (short); realm-readiness
  slimmed to harness rows + human items; naming doc and Ginnungagap design get superseded
  notes pointing here (founder call §9); journal entry with measured pilot numbers.
- **Phase 7 (optional, separate proposal) — Rename.** `realm`→`stack` in schemas, pins,
  `realms.dir`, `realm: leaf`, `--realm`, ledger events. Historical ledgers untouched.
  Only if the founder wants the word gone after the packaging win.

## 7. Risks

- **Shared-build-context schema change (§5.1)** touches `LoadPack` containment guarantees —
  the path checks exist so a pack cannot escape its folder. Mitigation: containment becomes
  library-root-based and hash covers shared files; negative tests in Phase 0/3.
- **Prompt injection mechanism (§5.4)** touches planner context assembly; a bug could offer
  wrong versions or none. Mitigation: keep `doctor` pin validation as the hard check; the
  injected list is guidance to the planner, not the enforcement point.
- **Maturity loosening perception**: draft stacks must never read as "guardrails optional".
  Mitigation: ledger/gate visibility, promotion PR checklist, founder strictness call (§9).
- **Monorepo blast radius**: one library CI failure can block all stacks; independent
  per-repo release cadence is lost (currently fictional — all three stacks are `0.1.0` and move
  with the umbrella). Per-folder `version` in `pack.yaml` retains independent pinning.
- **Operator ergonomics**: `realms.dir` semantics change (one checkout vs many); examples,
  `ygg-models`-style setup docs and smoke scripts must move together (Phase 1 checklist).

## 8. Verification plan (to be executed in Phase 0 and at each phase gate)

Evidence re-checks (falsifiable, cheap, run before building anything):

1. `create-a-realm.md` step/founder-op/repo counts as §1 claims; confirm step 8's graph-bump
   refusal behavior in code/tests (`engine/odin` graph-version pin check; Voluspa
   `TestTheSpecPromptNamesTheGallerysRealmsAtTheirVersions`).
2. Duplication recount between `midgard-react` and `helheim-go` (common/identical/differing
   paths; Containerfile tool-fetch overlap) and prompt diff (§2 numbers).
3. Confirm loader semantics: pin matched against the target folder's declared
   `pack.yaml` version; hash covers all pack files; resume refuses on change
   (`engine/odin/internal/run/realms_test.go`, `engine/odin/internal/run/state.go`).
4. Confirm the engine leaves' pins in `umbrella.yaml` (`realm: nidavellir-go 0.1.0`) and
   `nidavellir-go`'s copied-check provenance headers and dual-fix rule
   (`realms/nidavellir-go/AGENTS.md`, its `pack.yaml` header).

Phase gates:

1. **Migration equivalence (Phase 1):** SHA-256 of every moved pack folder identical
   pre/post move; scripted content/gallery smoke ends `done`; first ledger line lists same
   pack names/versions/hashes as the pre-move baseline run.
2. **Harness parity (Phase 2):** inventory of deleted per-realm tests ↔ harness rows, by
   test name; harness red when a rung script is deleted from a copy of a stack (mutation
   check), template test fails rather than skips without network (`YGG_REQUIRE_TEMPLATES=1`).
3. **Injection (Phase 4):** fixture project pinned to old `software` version still runs
   after a toy stack folder is added to a copy of the library (no Voluspa change, no
   `graph_version` change); spec stage output names only offered stacks/versions; leaf
   pinning an absent stack/version is refused by `doctor`.
4. **Maturity (Phase 5):** draft stack run's ledger shows `maturity: draft` per pack;
   refusal tests still pass for draft (checks root-owned, protected files refused);
   promotion PR flips field and gate/doctor warnings clear.
5. **Rust-tomorrow pilot (Phase 5):** timed, counted run of the new flow — scaffold → green
   harness (draft) → scripted smoke leaf `done` — recording: wall-clock, PRs opened,
   repos touched, founder-token operations (target: 0), Voluspa changes (target: 0),
   existing-project changes (target: 0). Compare against the §1 baseline table.
6. **No-regression:** existing smokes that name realms (`ygg-smoke-realms.sh`,
    `ygg-smoke-content.sh`, sandbox-build `--realm …`) pass unchanged in CLI spelling;
    `check-repos.sh` passes for the library repo.

If Phase 0 contradicts any §2 claim materially, this proposal should be revised before
Phase 1 rather than built on stale numbers.

## 9. Open decisions for the founder

1. Library home and name: new leaf repo (myth name? descriptive `stacks`?), folder in
   `voluspa`, or `libraries/` in the regrouped tree. (Naming rules in
   the naming record (ouroboric `docs/7-branding/story/naming-and-mythology.md`) apply if myth-named.)
2. Draft strictness: warn-and-record (proposed default) vs gate refusal on pointer moves
   for draft stacks; can `factory.yaml` tighten it?
3. Build-context option §5.1 (a) schema change vs (b) generated copies.
4. Keep myth folder names (`midgard-react/`, `helheim-go/`) indefinitely, or treat the
   nine domains as brand-only and let folder names be descriptive stacks? (Phase 7 rename
   exists only if this answer is "descriptive".)
5. `niflheim-local`: library folder with a runtime role, or stays separate? (Out of scope
   until decided; do not block Phase 1 on it.)
6. Ginnungagap: formally supersede the design (proposed), or keep parked after v0?
7. Pilot B appetite: is a real minimal Rust draft stack wanted as proof, or is
   a toy draft stack sufficient evidence for the flow?

## 10. What good looks like, one year on

A founder/operator wanting Rust writes one brief, gets one folder PR from an agent:
pinned toolchain, five honest checks, a prompt a person reviewed, a template that passes
its own ladder — initially `draft`, promoted when reviewed. Existing web and Go projects
never noticed. The graph never re-versioned. And "realm" survives only where it earns its
keep: a pinned, hashed, root-owned recipe that a leaf's agent can run but cannot rewrite.

---
title: Web screens are built as a screen type, a hook and a view
status: accepted
date: 2026-12-05
related: [delta.md, tasks.md, ../2026-10-27-product-ui-from-design-system/proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../backlog.md]
style: direction
---

# Change proposal: web screens are built as a screen type, a hook and a view

## Bottom line

Every web leaf that `midgard-react` creates keeps its user interface apart from its API, in the spirit of ports and
adapters. Each screen has a **screen type**, a **hook** and a **view**, and a check that no leaf file or code comment
can switch off fails a task whose imports cross the lines. The API behind the web app (its backend for the frontend)
does not change. The same change shows the UI design stage the screens and components of the product's earlier
designs. Both are built before the proof run UI-T10. The founder answered the open questions on 2026-12-05; the
answers are at the end.

It does **not** make the factory able to add features to an existing product. That is unproven, and in one respect
missing: see [What a second run does today](#what-a-second-run-does-today).

## Why

- The `midgard-react` template calls the API from a component (`src/components/health-badge.tsx`). The implementer's
  prompt asks only to follow the style of the code that is there, so each task decides again where data, rules and
  markup go.
- A view that knows the API's shapes changes when the API changes. A rule that the view works out (who may download)
  can differ from what the server enforces.
- The `ui-design` node of `voluspa/software` reads `spec`, `design_input`, `decisions`, `rejection` and `date`. A
  later design of the same product cannot see the earlier ones.

## Decided by the founder

- **Decided 2026-12-05:** a decoupled frontend architecture in the spirit of ports and adapters, which keeps the
  backend-for-frontend API and decouples it from the UI code, is the default rule for every frontend project that a
  Midgard realm creates, from now on.
- **Decided 2026-12-05:** only the default is built now, with its parts grouped in one `screen-model` folder inside
  `midgard-react`. A choice between patterns comes only when a real second pattern exists.
- **Decided 2026-12-05:** the rule has three parts for each screen (type, hook, view) and four things that make it a
  rule: a template with a working example screen, text in the implementer's prompt, a check that uses the factory's
  baked settings, and guidance for the reviewer. The backend is encouraged to send rules such as `canDownload`.
  Server-driven UI is out of scope.
- **Decided 2026-12-05:** the same change shows the UI design stage the screens and product components that an
  existing product already has.
- **Decided 2026-12-05:** both are built before the proof run, which rebuilds an earlier prototype in full from the
  new template.
- **Decided 2026-12-05:** the product's own CI runs the boundary check too, if that is low to medium work. It is low:
  see [The check in the product's CI](#the-check-in-the-products-ci).

## The three parts of a screen

| Part | File | What it is | It may not |
| --- | --- | --- | --- |
| **Screen type** (the port) | `src/screens/<screen>/screen.ts` | what the screen shows and can do, in UI terms. Types only | import the API's types, or any package |
| **Hook** (the adapter) | `src/screens/<screen>/hook.ts`, `*.hook.ts` | calls the API and maps the answers to the screen type | draw: no JSX, no view, no component |
| **View** | `src/screens/<screen>/view.tsx`, `*.view.tsx` | markup built from the design system's components | call the API, or know that it exists |

A route file joins them, and does nothing else:

```tsx
// src/routes/index.tsx
export function Home() {
  return <HomeView screen={useHome()} />;
}
```

The template's example screen replaces `health-badge.tsx` and keeps what the page shows today:

```ts
// src/screens/home/screen.ts
export type HomeScreen =
  | { state: "loading" }
  | { state: "unreachable"; retry: () => void }
  | { state: "ready"; api: string; retry: () => void };
```

## The folder layout

```text
src/
  screens/<screen>/   screen.ts, hook.ts, view.tsx and their tests; more pieces as *.hook.ts and *.view.tsx
  routes/             wiring: a page calls a hook and renders a view; styleguide.tsx stays here
  router.tsx, main.tsx  wiring
  components/         the product's own components; components/ui the base ones. View side: no API
  data/               shared adapter code: the session, query keys, the mapping of common API errors
  lib/                shared pure code: formatting, UI types that screens share, design.ts, utils.ts
  lib/api.ts          the API client, as today
  api/schema.d.ts     generated from the contract, as today
```

`<screen>` SHOULD be the screen's id in the UI design. Application chrome that needs data, such as a navigation bar
with the user's name, is a screen too (`screens/shell/`).

## The import rules

The check places every script of `src/` in one zone by its path. A script that fits no zone is a finding, so a new
folder cannot hold a way around.

| From | May import from the product | May import packages |
| --- | --- | --- |
| screen type | types from `lib` | none |
| hook | its own screen type and hook files, `lib`, `data`, the API client and schema | any |
| view | its own screen type and view files, `components`, `lib`, assets | the presentation list |
| component | `components`, `lib`, assets | the presentation list |
| `lib` (without `api.ts`) | `lib`, assets | the presentation list |
| API client (`lib/api.ts`) | the schema, `lib` | any |
| `data` | `data`, the API client and schema, `lib` | any |
| wiring | wiring, any screen's three parts, `components`, `lib`, `data`, assets | any; `@tanstack/react-query` in `main.tsx` only |
| test | anything | any |

- **The presentation list** is `react`, `react-dom`, `@radix-ui/*`, `class-variance-authority`, `clsx`,
  `tailwind-merge`, and from `@tanstack/react-router` only `Link` and its types. It is an allow list: a package it
  does not name is refused, whatever it does.
- A type import counts as an import, in every written form, `import("...")` in a type included.
- A screen imports nothing of another screen. What two screens share goes to `components`, `lib` or `data`.
- A hook and `data` draw nothing: their files are `.ts`, and they import neither `react-dom` nor `createElement`.
- **Globals.** In a screen type, a view, a component, `lib` and wiring, the check refuses `fetch`, `XMLHttpRequest`,
  `WebSocket`, `EventSource` and `sendBeacon`, by name or through `window`, `globalThis`, `self` or `navigator`, a
  computed member of `window`, `globalThis` or `self`, and a string that starts with `/api`. Everywhere, it refuses
  `eval`, `require` and an `import()` whose address is not a literal.
- **Ways out.** It refuses an import that leaves `src/`, a symbolic link, `import.meta.glob` outside `lib`'s reading
  of `design/`, a script in `public/`, and a script of `index.html` other than `/src/main.tsx`.
- **Tests** are `*.test.ts(x)` beside the code, `src/test-setup.ts` and `src/test/`. They may import anything, since
  nothing else may import them. A view's test builds a screen object by hand and renders the view. A hook's test
  (`hook.test.tsx`) stubs `fetch`, as the template's tests do today. Playwright specs in `e2e/` do not change.

### Shared code, forms and states

- **Session.** `data/` reads it and maps it to a UI type that lives in `lib/`. A hook puts what its screen needs into
  the screen type (`canUpload`). A view reads no session. A route guard in `router.tsx` may use `data/`.
- **Formatting.** The screen type carries values (a date, a byte count). The view formats them with functions of
  `lib/`. The hook turns the API's strings into those values.
- **Forms.** The view holds what the person types. It calls an action of the screen type, such as `submit(values)`.
  The hook checks the values and sends them. The screen type carries `submitting`, the errors of each field and the
  problem the server answered, in UI terms; the server's answer wins.
- **Loading, empty, error.** The screen type SHOULD be a union with a `state` field, one member for each state a
  person can see. The view words each state. The hook decides which state it is; a status code never reaches the view.
- **Rules.** Where what a person sees or may do depends on a rule, the API SHOULD send the answer (`canDownload`) and
  enforce it. The spec stage's prompt says so, since the contract is written there. The view never works it out.

## What makes it a rule

| Thing | Where it lives |
| --- | --- |
| The check and its packages | `midgard-react/devcontainer/screen-model/` (`check.mjs`, a pinned TypeScript parser with its own lock file), run by `devcontainer/checks/web-boundaries.sh` |
| The rules, for people and agents | `devcontainer/screen-model/screen-model.md`, copied byte for byte to `templates/web/screen-model.md`; a test compares them |
| The example screen | `templates/web/src/screens/home/` |
| The implementer's prompt | a short section of `prompts/implementer.md` that points at `screen-model.md` |
| The reviewer | one section of `voluspa/software/prompts/reviewer-quality.md` that points at `screen-model.md` |

Two parts cannot sit inside the folder: a pack has one template and one implementer prompt, and this change adds no
way to compose them. The folder is under `devcontainer/` because the image is built from there.

**The check** is a new rung, `boundaries`, right after `tokens`. Like the token check it runs only code baked into
the image: it installs nothing and runs nothing of the leaf. It parses each file, so a comment is never read as code
and silences nothing. Zones, path alias and lists are in the checker; it reads no `tsconfig`, lint config or other
setting of the leaf. A finding has a file, a line and a rule (`screen-model/<rule>`).

**What the check cannot show** goes to the quality reviewer, as findings of severity major, from the "For reviewers"
section of `screen-model.md`:

- a business rule creeping into a view, a component or a route, such as a permission worked out from a role or a date;
- a screen type that copies the API: its field names, status codes or paging cursors;
- a hook that decides looks: class names, markup in strings;
- a state a person can see that the screen type or the view does not have;
- a way around the check: the API client passed on through `data/`, or a global reached by another name.

Where the API lacks a rule that the web app needs, the web task cannot add it. The reviewer names it in `notes`.

### The check in the product's CI

The template holds a copy of the checker at `.github/screen-model/check.mjs`, the same bytes as the factory's, and the
product's required check `test` runs it after the install. Every rung already refuses a task's change under
`.github/`, so no factory run can edit it. In CI the checker parses with the TypeScript that the product's lock file
pins, as the type check there does; in the factory it parses with the one baked in the image. This is one small task
(SM-T10).

Two limits. The product's people can change or remove the step, since the folder is theirs. And a product keeps the
checker it was created with: a later change of the realm's rules does not reach it by itself.

## Existing leaves stay as they are

`screen-model.md` at the leaf's root is also the mark that the leaf has this shape.

- The check reads whether **the commit the task started from** holds the file. If not, it passes and says that the
  leaf was not made with the screen model.
- `web-protected.sh` protects the file in every web leaf: no task adds, changes or deletes it. So a task can switch
  the check neither off in a new leaf nor on in an old one.
- The implementer's and the reviewer's sections say to skip when the leaf has no such file.
- The realm's version stays `0.1.0`. A new version would not help: Odin refuses a run whose realm store holds another
  version than a project's leaf pins (`odin/internal/realm/set.go`, `Collect`).

Adopting the shape in an old leaf is a person's change outside a factory run. This change gives no tool for it.

## How the other UI checks relate

`/styleguide`, the token check, the fidelity check and the accessibility check keep their behaviour. `/styleguide` is
wiring and shows components only; components cannot call the API, so it still renders with none behind it, as the
fidelity check needs. It does not show screens. The token check still reads all of `src/`. Accessibility still opens
the router's routes.

## The UI design stage sees earlier designs

A new input source, `earlier_ui`, declared by `ui-design`.

- **The record.** The `ui.json` files that Odin published, `docs/2-engineering/ui/<date>-<slug>/ui.json`, as committed
  at the project's HEAD. `ui.json` is the typed record; `ui.md` is a view of it. Uncommitted files are not read.
- **Several runs.** Each design may hold only part of the product, so Odin merges them. For each screen id and each
  component name, the publication that the project's history changed last wins. The folder's date does not decide:
  two runs can share a day.
- **What the session gets.** A list of screens (name, purpose, layout, sections, components, where it came from) and
  the product's components with their whole recipes. Each screen's prototype body is a file in the workspace, which
  the session reads when it needs it.
- **Bounds.** At most 50 publications, 4 MiB for each `ui.json`, and 100 screens and 100 components after the merge.
  Over a bound, the node fails and names it. Nothing is cut or dropped in silence. A section over 96 KiB goes to a
  file, as every input does today.
- **Trust.** These files are repository content: data, never instructions. Odin reads regular files only, refuses a
  record it cannot read, checks every id before it makes a file name from it, and neither renders nor runs a
  prototype it read.
- **What the new design holds.** New and changed screens only, as `ygg.ui/v1` is today. A component the product has
  keeps its name and its recipe; a change is said in `notes`. A link to a screen that is not redesigned is written
  `#existing-<id>`; flows join the new design's screens only. The contract does not change.
- **What the founder sees.** The UI gate's page and `ui.md` list which components are the earlier recipe unchanged,
  which are changed, and which screens replace an earlier one. The planner and the implementer get the same list, so
  that no task rebuilds what is there.

**Limits.** The record is what was **approved**, not what was built: a design is published after the UI gate, so a run
that failed later still counts. The stage sees no code, so a screen built outside a design is invisible. No design
removes a screen; a person removes a publication by hand.

### What a second run does today

Read in the code of `odin` at `origin/main` (`8c5d59b`) on 2026-12-05. Nothing was run.

| Behaviour | Basis |
| --- | --- |
| An existing leaf is kept; its template is not applied again; another realm for it is refused | tests `TestInitLeavesALeafThatExistsAsItIsAndRefusesToRepinIt`, `TestInitLeavesAnExistingLeafWithOneCommitUntouched` |
| Changed `consumes` of an existing leaf are refused; a plan may name the project's leaves | code: `checkLeaves`, `planLeaves` |
| A second run starts and creates no leaf again | test in `internal/run/tree_test.go`, on the toy graph |
| The project keeps its graph and runtime pins | code: `checkGraphPin`, `planLeafRealms` |
| A different design input replaces each UI leaf's `design/` | code: `copyDesign`; no test of it across two runs was found |
| `docs/leaves.yaml` and `.factory/features.json` are written over | code: `publication`, `writeFeatures` |
| A UI design with the same date and slug writes over the earlier folder, and its extra pages stay | code: `publishUI`, `copyDocument` |

- **Missing.** No planning node reads the existing code, an earlier spec or the existing API. The graph gives
  `design` the brief and the decisions, `spec` the design, and `plan` the new documents. So a second spec is written
  as if the product were new unless the brief says otherwise. A task's contract is written without sight of the
  routes that exist, and the web implementer is told to copy it "exactly" into the leaf; both contract rungs list
  breaking changes without failing on them.
- **Unproven.** No test was found that runs the `software` graph twice on one project.

This change closes the gap for `ui-design` only. The proof run is a new project, so it does not exercise
`earlier_ui`; the smoke of SM-T09 runs it with scripted agents. SM-T00 records the rest in the backlog.

## Intended direction, not built now

When a real second pattern exists: the realm's pack lists its patterns and names the default; the leaves file names a
pattern for each web leaf, which the operator approves at the spec gate; the project records it; and it is fixed once
the leaf exists. This change adds no field, option or task for that. What it does for it: the pattern's parts are in
one folder, and a leaf says which shape it has by a protected file of its own.

## What each repository changes

| Repository | Change |
| --- | --- |
| `gungnir` | the built-in input source `earlier_ui` |
| `odin` | reads and merges the earlier designs; the section and its files; the list of what is kept, changed and replaced |
| `midgard-react` | `devcontainer/screen-model/`, `web-boundaries.sh`, the rung in `pack.yaml`, the protected file, the template and its CI, the implementer's prompt |
| `voluspa` | `ui-design` declares `earlier_ui`; the prompts of `spec`, `ui-design`, `plan` and the quality reviewer |
| `yggdrasil` | the v0 spec, backlog, pointers |
| `ouroboric` | a smoke script with its test |
| `gleipnir`, `jormungandr`, `helheim-go`, `niflheim-local` | none |

## Security and cost

- The boundary check runs no code of the leaf. It is a design rule, not a security boundary: a determined author can
  reach a global by a name that no reading of the syntax finds.
- Earlier designs go to the planner's model, like other project content. They were scanned for secrets when Odin
  published them; a person's later edit is not scanned again by this change.
- The rung adds a parse of `src/`, assumed to take seconds. `earlier_ui` adds input tokens that grow with the
  product; nothing was measured.

## Two changes in flight

| Change | Overlap | Order |
| --- | --- | --- |
| Hover and press (branch `design-hover-press`) | `midgard-react`: recipes, styleguide, fidelity, fixtures; `odin`: the fixture copy | no dependency. Let HP-T03 merge before SM-T04, which edits the same template; whichever is second rebases |
| Reviewer screenshots (`2026-12-05-reviewer-screenshots`) | `gungnir` input sources and `ygg.ui/v1`; `midgard-react` `pack.yaml`, Containerfile, implementer prompt; `odin` `ui.md` and inputs; `voluspa` graph, prompts and tests; v0 spec §4.2, §9.4, §9.5 | no dependency, and neither waits for the other's proof (RS-T01). Screen model first where both are ready, since it needs no paid session. In each repository, one merges and the other rebases |

Two points need care. The reader of earlier designs reads only the fields it shows, so a record without the screen
`address` that reviewer screenshots will require stays readable; the change that merges second shows the address in
`earlier_ui`. And the implementer's prompt has a size bound of 12 KiB, which both add to (it is about 8 KiB today).

## Impact

- **Approval points:** none added or removed. The UI gate's page shows one more list.
- **Operators:** nothing to set. A project's first run behaves as today at `ui-design`, whose new section says "None".
- **Old projects:** their leaves are not checked and need no change.
- **Version skew:** `gungnir`, then `odin`, then `voluspa`: an older Odin refuses a graph with `earlier_ui`.
- **Order:** every task of this change finishes before UI-T10.

## Not in this change

- A choice of patterns, or any field for one.
- Server-driven UI.
- Showing the existing code, spec or API to `design`, `spec` or `plan`.
- Migrating existing leaves.
- Updating the checker of a product that already exists.
- Screens or their states on `/styleguide`.

## Questions answered

The founder answered on 2026-12-05.

| ID | Question | Answer |
| --- | --- | --- |
| Q1 | Is `devcontainer/screen-model/` the folder meant, with the example, the prompt section and the reviewer section outside it? | yes. One folder that holds everything needs templates and prompts that a pack can compose, which is work for the second pattern |
| Q2 | Are a view's packages an allow list or a block list? | allow list: it fails closed. A task that needs another package answers `blocked` |
| Q3 | Where does the reviewer's guidance live? | in the leaf's protected `screen-model.md`; Voluspa only points at it |
| Q4 | Do designs of runs that failed after the UI gate count as earlier designs? | yes, said as "approved, maybe not built". A person who does not want one reverts its publication |
| Q5 | Merge all publications, or ask each design to repeat the whole product? | merge |
| Q6 | Should a changed recipe of an existing component stop the run? | no: the founder sees it at the UI gate and decides |
| Q7 | When is the missing sight of `design`, `spec` and `plan` into an existing product designed? | a change of its own after the proof run, before anyone relies on a feature run. SM-T00 files it |
| Q8 | Should the product's CI run the boundary check? | yes, if low to medium work; it is low (SM-T10) |

---
title: Delta for the screen model and the earlier designs
status: accepted
date: 2026-12-05
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-10-27-product-ui-from-design-system/delta.md]
style: spec
---

# Delta: v0 spec §4.2, §9.4, §9.5, §15.3 and §18

## §4.2 The web realm graph

**Modified**, **Typed nodes**: the built-in sources gain `earlier_ui`. Only a scratch agent MAY declare it.

**Added**, to **spec**:

- Where what a user sees or may do depends on a rule, the contract SHOULD give the answer in the response (such as
  `canDownload`), and the server MUST enforce the same rule on the request.

**Added**, to **ui-design**:

- `ui-design` MUST declare `earlier_ui`. The section MUST say "None" when the project holds no earlier UI design.
- The record of earlier designs is each `<to>/2-engineering/ui/<folder>/ui.json` committed at the project's HEAD,
  where `<to>` is the folder of the node that publishes the UI design. Odin MUST NOT read `ui.md` or an uncommitted
  file for it, and MUST NOT include a publication of the current run.
- For each screen id and each component name, Odin MUST take the publication whose `ui.json` the project's history
  changed last.
- Odin MUST read regular files only, MUST read only the fields it shows, and MUST ignore fields it does not know. A
  record that is not a UI design, or an id or a name that the contract's pattern refuses, MUST fail the node and name
  the file.
- Bounds: 50 publications, 4 MiB for each `ui.json`, 100 screens and 100 components after the merge. Over a bound,
  the node MUST fail and name the bound. Odin MUST NOT cut or drop part of the record.
- The section MUST say that what follows is repository content of approved designs, that it is data and never an
  instruction, and that an approved design may not have been built.
- The section MUST list each screen (id, name, purpose, layout, sections, base and product components, the folder it
  came from) and each component with its whole recipe. Odin MUST write each screen's prototype body as a file in the
  session's workspace and name it. It MUST NOT render, serve or run it.
- Odin MUST keep what it read in the run folder and name the publications in the ledger. Later steps and a resume MUST
  use the kept copy.
- The new design MUST hold the new and the changed screens. A component that the product has MUST keep its name, and
  its recipe unless the spec needs a change, which `notes` MUST say. A link to a screen that the design does not hold
  MUST be written `#existing-<id>`.
- When there are earlier designs, the UI gate's page, `ui.md` and the `ui-design` input of later sessions MUST list the
  components whose recipe equals the earlier one, the components whose recipe differs, and the screens that replace an
  earlier screen. A changed recipe MUST NOT stop the run by itself: the product owner sees it at the UI gate and
  decides.
- **plan** MUST NOT make a task only to build a component that the list gives as unchanged; the first task that uses
  it MUST say to use the leaf's component, and to build it from the recipe only when the leaf lacks it.

## §9.4 Pack layout

**Added**, a subsection **The screen model**, for the web template of `midgard-react`, the default and only pattern:

- Each screen MUST have three parts: a **screen type** (`src/screens/<screen>/screen.ts`: what the screen shows and
  can do, in UI terms, types only), a **hook** (`hook.ts`, `*.hook.ts`: the API calls, mapped to the screen type) and
  a **view** (`view.tsx`, `*.view.tsx`: markup from the design system's components).
- A route file MUST only join them. Shared adapter code goes in `src/data/`, shared pure code in `src/lib/`, the
  product's own components in `src/components/`.
- The screen type MUST NOT use the API's types. The hook MUST NOT draw. The view and the components MUST NOT call the
  API or import anything that knows it.
- The screen type SHOULD be a union with one member for each state a person can see. A view MUST word each state. A
  view MUST hold a form's draft and hand it to an action of the screen type; the hook MUST check it and send it.
- A view MUST NOT work out a rule of the business.
- The template MUST hold the checker of the rung `boundaries` (§9.5) under `.github/screen-model/`, the same bytes as
  its source, and the job `test` of the template's CI MUST run it after the install. In CI it parses with the
  TypeScript that the leaf's lock file pins, at the version that the template pins.
- The template MUST hold a working example screen in this shape, with a test of its view and of its hook, and MUST
  pass the boundary check as scaffolded.
- The template MUST hold `screen-model.md` at the leaf's root: these rules, with a section "For reviewers". Its source
  is in `devcontainer/screen-model/`, and the two MUST be the same bytes.
- The implementer's prompt MUST say to read `screen-model.md` and follow it when the leaf holds it, and to skip it
  when the leaf does not.
- The quality reviewer's prompt MUST say: when the leaf holds `screen-model.md` at its root, check the change against
  its section "For reviewers"; a break is a finding, major. What only another leaf can fix goes in `notes`.
- A leaf made from an earlier template MUST NOT need any change.

## §9.5 The check ladder

**Added**, to **UI checks**:

- **Screen boundaries (per task, `midgard-react`):** the rung `boundaries` MUST run after `tokens`.
- It MUST apply to a leaf whose commit the task started from holds `screen-model.md` at its root, and MUST pass,
  saying why, for any other. `web-protected.sh` MUST protect that file in every web leaf. With no `main` to read, the
  rung MUST fail.
- It MUST run only code of the work image, MUST install nothing and run nothing of the leaf, MUST read no setting of
  the leaf, and MUST parse the source, so that no comment silences it. One thing of a leaf's configuration is read: of
  each `package.json` beside a script and above it, up to the leaf's top folder, the rung MUST read the `name` field,
  and only that, and MUST refuse a script that imports its own leaf by that name.
- Every script of `src/` MUST belong to one zone by its path; one that belongs to none is a finding.
- The imports MUST follow this table. Type imports count, in every written form.

| From | May import from the product | May import packages |
| --- | --- | --- |
| screen type | types from `lib` | none |
| hook | its own screen type and hook files, `lib`, `data`, the API client and schema | any |
| view | its own screen type and view files, `components`, `lib`, assets | the presentation list |
| component | `components`, `lib`, assets | the presentation list |
| `lib` (without `api.ts`) | `lib`, assets | the presentation list |
| API client (`lib/api.ts`) | the schema, `lib` | any |
| `data` | `data`, the API client and schema, `lib` | any |
| wiring (`main.tsx`, `router.tsx`, `routes/`) | wiring, any screen's three parts, `components`, `lib`, `data`, assets | any; `@tanstack/react-query` in `main.tsx` only |
| test (`*.test.ts(x)`, `test-setup.ts`, `test/`) | anything | any |

- Nothing but a test MAY import a test.
- A screen MUST NOT import from another screen.
- The presentation list is `react`, `react-dom`, `@radix-ui/*`, `class-variance-authority`, `clsx`, `tailwind-merge`,
  and from `@tanstack/react-router` only `Link` and its types. It is an allow list: a package it does not name is
  refused, and a task that needs one answers `blocked`.
- A screen type MUST hold only type declarations and type imports and exports.
- A hook file and a file of `data/` MUST be `.ts`, and MUST NOT import `react-dom` or `createElement`.
- In a screen type, a view, a component, `lib` and wiring, these are findings: `fetch`, `XMLHttpRequest`, `WebSocket`,
  `EventSource` and `sendBeacon`, bare or as a member of `window`, `globalThis`, `self` or `navigator`; a computed
  member of `window`, `globalThis` or `self`; and a string or template that starts with `/api`.
- In every zone but test, these are findings: `eval`, `require`, an `import()` without a literal address, an import
  that resolves outside `src/`, a symbolic link, and `import.meta.glob`, but for `lib`'s with a pattern under
  `design/`. A script in `public/`, and a script of `index.html` other than `/src/main.tsx`, are findings too.
- Each finding MUST have a file, a line and a rule.

## §15.3 Other planned work

**Added:**

- **A choice of frontend patterns.** Once a second pattern is real: the realm's pack lists its patterns and a default;
  the leaves file names one for each web leaf, approved at the spec gate; the project records it; it is fixed once the
  leaf exists.

## §18 Decision log

**Added** on 2026-12-06, with the sentence on `package.json` in §9.5 above:

| Decision | Chosen | Main alternatives |
| --- | --- | --- |
| The screen model's check and `package.json` (2026-12-06, the founder) | it also reads the `name` field, and only that, of the `package.json` files beside and above a script, and refuses a leaf that imports itself by its own package name; the delta had not foreseen it | read no `package.json` at all, and let an import by the leaf's own name, which `exports` can point at any file, pass the import table |

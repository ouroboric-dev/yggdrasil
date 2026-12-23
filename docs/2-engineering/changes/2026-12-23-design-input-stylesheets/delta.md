---
title: "Further stylesheets in a design input delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design input)
  - Will read: A design input MAY hold a file `manifest.yaml` at its top. It is a YAML mapping with one key, `stylesheets`, whose value is a list of paths of files of the folder, in slash form and relative to the folder's top, for example `stylesheets: [reference/extra.css]`. `design.Load` reads it with the YAML module `go.mod` already requires. The listed files are the further stylesheets, in the order the list gives. A path listed twice counts once, at its first place. A listed `reference/components.css` counts once, as the base stylesheet, and adds no further stylesheet. A missing `manifest.yaml`, `stylesheets: []` and a manifest whose list names only `reference/components.css` all mean no further stylesheet: the run behaves exactly as one with no manifest.
- **R2** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design input)
  - Will read: `design.Load` refuses a design input whose `manifest.yaml` (a) holds a key other than `stylesheets`, (b) lists a path that is not a file of the folder (a path with `..`, an absolute path, or one that names a folder counts as not a file of the folder), (c) lists a file whose name does not end in `.css`, or (d) lists a stylesheet whose text holds `@import`, `url(`, `image-set(`, `src(` or a backslash `\`, matched without regard to case and anywhere in the text, comments included. It also refuses a `manifest.yaml` that is not a YAML mapping, or whose `stylesheets` is not a list of texts. Each problem is one line of the error that `Load` returns today for the token contract (`the design input DIR fails the token contract:` followed by the problems), and names `manifest.yaml`, the key or the path, and the problem, for example `manifest.yaml lists reference/extra.css, which is not a file of the input`, `manifest.yaml has the key colours; its one key is stylesheets`, `manifest.yaml lists reference/notes.txt, which is not a .css file`, and `reference/extra.css, listed in manifest.yaml, holds url(: a further stylesheet loads nothing from outside the pages' folder`. `ygg run --design DIR`, a resume and `ygg run review` all call `design.Load` before any session, so each of them stops with that message and a non-zero exit, and no session starts.
- **R3** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the prototype check, uipage.contextOf)
  - Will read: `design.Input.Classes` returns the classes of `reference/components.css` and of every further stylesheet, sorted, each once, read with `design.Classes`. `uipage.contextOf` passes that list, so every check of a prototype and of a shell (`uipage.Check`, `uipage.CheckScreen`, `uipage.Files`, `uipage.ScreenFiles`, `uipage.ShellFiles`, `uipage.ShellProblems`) accepts a class that only a further stylesheet styles. Example: with `reference/extra.css` holding `.ds-tabs { ... }` and listed in the manifest, a prototype with `class="ds-tabs"` passes; a prototype with `class="ds-nowhere"`, which no stylesheet of the input styles, is refused with the same problem as today.
- **R4** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the prototype check, uipage.contextOf)
  - Will read: The layout classes, the steps `data-gap` takes (`design.Input.GapSteps`), the layout refusal of `design.Load` (`schema.LayoutRefusal`) and the line length of the measured check (`schema.LineChars`) are read from `reference/components.css` only. A layout class (`ds-page`, `ds-stack`, `ds-row`, `ds-grid`) or a `[data-gap="N"]` rule that only a further stylesheet holds adds no layout class to the `### Layout` part of the `design_input` section, adds no gap step, and does not satisfy the layout refusal.
- **R5** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design session's prompt)
  - Will read: With further stylesheets, the `design_input` section of a design session's prompt (`designInputBody` in `internal/engine/uidesign.go`) holds, right after the line of `design/reference/components.css`, one line for each further stylesheet in the manifest's order: `- design/<path>: further base components of the company, which a prototype may use beside components.css. Read it whole.`, for example `- design/reference/extra.css: further base components of the company, which a prototype may use beside components.css. Read it whole.` Its `### Classes` part opens with `The classes of components.css and of the further stylesheets, the only ones a prototype may use:` and lists the classes of `design.Input.Classes` (R3), so a class only `reference/extra.css` styles is in the list.
- **R6** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the prototype pages)
  - Will read: With further stylesheets, every page that `uipage.Files`, `uipage.ScreenFiles` and `uipage.ShellFiles` write (a screen's page, a state's page, a shell's page) holds in its head one `<link rel="stylesheet" href="stylesheets/<path>">` for each further stylesheet, in the manifest's order, right after `<link rel="stylesheet" href="components.css">` and before `<link rel="stylesheet" href="recipes.css">`. For `reference/extra.css` the link is `<link rel="stylesheet" href="stylesheets/reference/extra.css">`. The files that `uipage.loaded` returns beside the pages hold each further stylesheet at `stylesheets/<path>`, with the bytes of the design input's file. `fonts.css`, `tokens.css`, `components.css` and `recipes.css` keep their names, their links and their order. No further stylesheet is written at a name Odin writes beside the pages (`components.css`, `recipes.css`, `tokens.css`, `fonts.css`, `placeholder.svg`, the logo, the fonts and their licences): Odin writes nothing else under `stylesheets/`. The published `ui/` folder, the review gate's pages, the renders of the measured check and the captures all take their files from these functions, so each of them holds the further stylesheets beside the pages.
- **R7** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (a session in a UI leaf)
  - Will read: With further stylesheets, the UI design section that a session in a leaf of a UI realm reads (`leafUIDesign` in `internal/engine/uibuild.go`, for the implementer and the reviewers of a task) names, right after `design/reference/components.css (the base components, in every variant and state)`, each further stylesheet in the leaf's copy as `design/<path>`, for example `design/reference/extra.css`, and says that it holds further base components of the company that a screen may use beside `components.css`.
- **R8** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design input)
  - Will read: A design input with no further stylesheet gives the same `design_input` section, the same UI design section of a UI leaf's session, the same pages and the same files beside them, byte for byte, as engine/odin at `9a357cc08fd5cd53befd466631e9c597154d09c6`. With `testdata/design-input`, which holds no manifest and is not changed, every existing test and golden prompt passes unchanged. The design input's hash still covers every file of the folder, `manifest.yaml` included, so a resume refuses a design input whose manifest changed. `.factory/design/` and each UI leaf's `design/` stay whole copies of the folder, and `YGG_DESIGN_SHA256` and the UI realms' design-copy check work as today.
- **R9** (added), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design input)
  - Will read: The change is test first. A test, run on the parent commit before the code changes, builds a design input in a temporary folder from `testdata/design-input` plus a `reference/extra.css` that styles a class `reference/components.css` does not (such as `ds-tabs`) and a `manifest.yaml` holding `stylesheets: [reference/extra.css]`, and checks a prototype that uses that class. It fails on the parent commit because the class is refused, and passes after the change. Further tests cover R2 (one case for each refusal: unknown key, missing file, a file that is not `.css`, and each of `@import`, `url(`, `image-set(`, `src(` and a backslash), R4, R5, R6, R7 and the counting-once cases of R1.
- **R10** (modified), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design input)
  - Will read: Its `reference/components.css` is the list of what a prototype is built from, with the further stylesheets that an optional `manifest.yaml` at its top lists (`stylesheets: [reference/extra.css]`): their classes count like those of `components.css`, while the layout classes, the steps of `data-gap` and the line length are read from `components.css` only. A manifest with a key other than `stylesheets`, a listed path that is not a `.css` file of the folder, or a listed stylesheet holding `@import`, `url(`, `image-set(`, `src(` or a backslash is refused, as is a `reference/components.css` that lacks a
      layout class (`ds-page`, `ds-stack`, `ds-row`, `ds-grid`), with Gungnir's reason, `schema.LayoutRefusal`,
      which says to regenerate the reference.
  - Reads now: Its `reference/components.css` is the list of what a prototype is built from, so one that lacks a
      layout class (`ds-page`, `ds-stack`, `ds-row`, `ds-grid`) is refused with Gungnir's reason, `schema.LayoutRefusal`,
      which says to regenerate the reference.
- **R11** (modified), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design session)
  - Will read: each prototype is well-formed XHTML of listed elements and
      attributes, with the classes of `reference/components.css` and of the further stylesheets the manifest lists, the design's recipes, links to its own screens and the
      listed pictures only.
  - Reads now: each prototype is well-formed XHTML of listed elements and
      attributes, with the classes of `reference/components.css`, the design's recipes, links to its own screens and the
      listed pictures only.
- **R12** (modified), in Odin architecture, Responsibilities, engine/odin docs/architecture.md (the design session)
  - Will read: `components.css`, the further stylesheets at `stylesheets/<path>`, loaded after `components.css`, `recipes.css` built from the recipes, the logo and a placeholder picture). The design session's `design_input` section and the UI design section of a session in a UI leaf name each further stylesheet beside `reference/components.css`.
  - Reads now: `components.css`, `recipes.css` built from the recipes, the logo and a placeholder picture).
- **R13** (modified), in v0 spec §4.1, the design input (umbrella docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md; updated by hand outside this run)
  - Will read: design input is a folder in the shape of a company's identity: `tokens.json`, `tokens.css`, `fonts.css` and the
    font files, `logo/` and `reference/`, as the brand tools spec's token contract
    ([§5.5](2026-10-26-brand-tools.md#55-the-token-contract)) and reference
    ([§5.8](2026-10-26-brand-tools.md#58-the-reference)) define them. It MAY hold a `manifest.yaml` whose one key, `stylesheets`, lists further stylesheets of the folder. Odin MUST refuse, before any agent session, a manifest with another key, a listed file that is missing or is not `.css`, and a listed stylesheet that holds `@import`, `url(`, `image-set(`, `src(` or a backslash.
  - Reads now: design input is a folder in the shape of a company's identity: `tokens.json`, `tokens.css`, `fonts.css` and the
    font files, `logo/` and `reference/`, as the brand tools spec's token contract
    ([§5.5](2026-10-26-brand-tools.md#55-the-token-contract)) and reference
    ([§5.8](2026-10-26-brand-tools.md#58-the-reference)) define them.
- **R14** (modified), in v0 spec §4.2, ui-design (umbrella docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md; updated by hand outside this run)
  - Will read: holds one static prototype for each screen, built only from the reference's `components.css`, the further stylesheets the design input's manifest lists, and the new recipes, with
      sample content and no client data, and Odin writes its page.
  - Reads now: holds one static prototype for each screen, built only from the reference's `components.css` and the new recipes, with
      sample content and no client data, and Odin writes its page.

## Leaves

The leaves the change touches:

- engine/odin

## Notes

- R1, R3, R5, R6 and R7 come from decision 1 of 2026-12-23 (the manifest). R2 comes from q1 (the refusals approved as written). R4 comes from q2. The counting-once rules of R1 and the no-overwrite rule of R6 come from q3. R13 and R14 record the changed umbrella spec text by q4: the umbrella's specs are updated by hand outside the run, and the only leaf touched is engine/odin (decision 3). No jormungandr prompt changes (q5). The fidelity check is not extended (decision 2, B-560).
- R2 adds two refusals the proposal does not list: a manifest that is not a YAML mapping, and a `stylesheets` that is not a list of texts. Without them a malformed manifest has no defined meaning. R2 also matches the forbidden texts without regard to case (`URL(` is the same CSS function as `url(`), to keep the proposal's aim that a page loads nothing from outside its folder. A person may strike either if they are not wanted.
- R6 places the further stylesheets at `stylesheets/<path>` in the pages' folder, a choice of this delta so that no listed file can overwrite a file Odin writes there (q3). They come right after `components.css` and before `recipes.css`, so the design's own recipes still come last. A listed `tokens.css` would be loaded a second time; q3 asks for no refusal of it.
- v0 spec §9.4 says the web implementer's prompt points at `components.css`. That prompt lives in jormungandr and is not changed (q5); Odin's leaf section (R7) names the further stylesheets.
- The `was` texts of R10 to R14 are quoted from the copy, line breaks included.

---
title: "Further stylesheets in a design input tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## design-input-stylesheets-T001: A design input's manifest.yaml lists further stylesheets whose classes a prototype may use

- **Acceptance criteria:**
  - [ ] With testdata/design-input copied to a temporary folder plus `reference/extra.css` styling `.ds-tabs` and `manifest.yaml` holding `stylesheets: [reference/extra.css]`, `uipage.Check` accepts a prototype with `class="ds-tabs"`, and still refuses `class="ds-nowhere"` with the same problem as today.
  - [ ] `design.Input.Stylesheets()` returns the listed paths in the manifest's order, each once at its first place, without `reference/components.css`; it is empty for no manifest, for `stylesheets: []` and for `stylesheets: [reference/components.css]`.
  - [ ] `design.Load` refuses, each problem as one line of the token-contract error, a manifest with another key, one that is not a mapping, a `stylesheets` that is not a list of texts, a listed path that is not a file of the folder (missing, with `..`, absolute, or a folder), and a listed file not ending in `.css`.
  - [ ] The hash of an input with a manifest differs from the same input without it, and every existing test of internal/design and internal/uipage passes unchanged.
- **Named test:** internal/uipage/uipage_test.go: TestAClassOfAFurtherStylesheetPasses
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** nothing

### What the plan says

Write `TestAClassOfAFurtherStylesheetPasses` in `internal/uipage/uipage_test.go` first: copy `../../testdata/design-input` into `t.TempDir()` with `os.CopyFS` (do not change testdata), add `reference/extra.css` holding `.ds-tabs { display: flex; }` and `manifest.yaml` holding `stylesheets: [reference/extra.css]`, `design.Load` it, and check with `uipage.Check` a UI design whose prototype uses `class="ds-tabs"` (start from the `gallery()` helper and `framed`). It fails on the parent commit because the class is refused. Also check that `class="ds-nowhere"` is still refused.

Behaviour, in `internal/design`:

- A design input MAY hold `manifest.yaml` at its top. Add a new file `internal/design/manifest.go` with a function `manifest(files map[string][]byte) (sheets, problems []string)`. No `manifest.yaml` gives no sheets and no problems.
- Parse it with `go.yaml.in/yaml/v3` (already required by go.mod; add no dependency) into a `yaml.Node`. The document must be a mapping; an empty file or any other shape gives the problem `manifest.yaml is not a YAML mapping; its one key is stylesheets`.
- Each key other than `stylesheets` gives `manifest.yaml has the key <key>; its one key is stylesheets` (for example `manifest.yaml has the key colours; its one key is stylesheets`). A mapping without `stylesheets` means no further stylesheet.
- `stylesheets` must be a sequence of string scalars; otherwise the problem is `manifest.yaml: stylesheets is not a list of texts`.
- Each listed path is in slash form, relative to the top. If `!fs.ValidPath(p)` or `files[p]` does not exist (so `..`, an absolute path, `./x` and a folder fail), the problem is `manifest.yaml lists <p>, which is not a file of the input`. Else, if it does not end in `.css`, the problem is `manifest.yaml lists <p>, which is not a .css file`.
- The sheets are the good listed paths in list order. A path listed twice counts once, at its first place. `reference/components.css` (the `stylesheet` constant) is dropped: it is the base, not a further stylesheet.
- In `check`, append the problems of `manifest(files)`, so they join the error `Load` returns today (`the design input DIR fails the token contract:` followed by the problems). `ygg run --design`, a resume and `ygg run review` already call `Load` before any session; change nothing there.
- Add a field `sheets []string` to `Input`, set in `Load`, and a method `func (in *Input) Stylesheets() []string` that returns a copy.
- Change the method `func (in *Input) Classes()` to return the classes of `reference/components.css` and of every sheet, each read with the package function `Classes`, merged, sorted, each once. Do not change the function `Classes(css)`, the method `GapSteps`, nor the `schema.LayoutRefusal` check in `check`: they read `reference/components.css` only, so a layout class or `[data-gap]` rule in a further stylesheet adds nothing to them. `uipage.contextOf` already calls `in.Classes()`, so every check of a prototype and of a shell accepts the new classes with no change there.
- The hash in `Load` already covers every file, `manifest.yaml` included: keep it.

Tests in `internal/design/design_test.go` (use `fixture` and write the files into its folder): a table with one case for each refusal above, checking the error holds the exact line; the counting-once cases (listed twice, `reference/components.css` listed, `stylesheets: []`, no manifest) through `Stylesheets()`; `Classes()` holding `ds-tabs`; a `[data-gap="99"]` rule in `reference/extra.css` that is not in `GapSteps()`; and the hash differing with the manifest.

Docs: in `docs/architecture.md`, in the paragraph of the design session, replace "with the classes of `reference/components.css`, the design's recipes," by "with the classes of `reference/components.css` and of the further stylesheets the manifest lists, the design's recipes,". Where it says `uipage.contextOf` gives "the classes of its stylesheet (`design.Input.Classes`)", write "the classes of its stylesheet and of the further stylesheets (`design.Input.Classes`)".

## design-input-stylesheets-T002: A further stylesheet that could load a file from outside the pages' folder is refused

- **Acceptance criteria:**
  - [ ] `design.Load` refuses a listed stylesheet holding `@import`, `url(`, `image-set(`, `src(` or a backslash, one test case each, with the line `<path>, listed in manifest.yaml, holds <text>: a further stylesheet loads nothing from outside the pages' folder`.
  - [ ] The match ignores case and covers comments: `URL(` and `/* url( */` are both refused.
  - [ ] A listed `reference/components.css` is not checked for these texts, and an input with no manifest is not checked either: testdata/design-input still loads.
  - [ ] docs/architecture.md describes the manifest and its refusals in the paragraph of the design input.
- **Named test:** internal/design/design_test.go: TestAFurtherStylesheetThatLoadsFromOutsideIsRefused
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** design-input-stylesheets-T001

### What the plan says

Write `TestAFurtherStylesheetThatLoadsFromOutsideIsRefused` in `internal/design/design_test.go` first: copy the fixture (`fixture`), add `manifest.yaml` with `stylesheets: [reference/extra.css]` and a `reference/extra.css` that holds one forbidden text per case: `@import "x.css";`, `.a { background: url(x.png); }`, `.a { background: image-set("x.png" 1x); }`, `.a { mask: src(x.svg); }`, `.a::before { content: "\2014"; }`, `.a { background: URL(x.png); }` and `/* url( */`. Each case expects `design.Load` to fail and its error to hold the exact line. Add a case with `stylesheets: [reference/components.css]` that loads.

Behaviour: in `manifest` of `internal/design/manifest.go`, for each further stylesheet (the sheets, once each, never `reference/components.css`), lower-case its text and look for each of `@import`, `url(`, `image-set(`, `src(` and `\` (one backslash), in that order, anywhere, comments included. Each one found is one problem: `<path>, listed in manifest.yaml, holds <text>: a further stylesheet loads nothing from outside the pages' folder`, for example `reference/extra.css, listed in manifest.yaml, holds url(: a further stylesheet loads nothing from outside the pages' folder`. The problems join the token-contract error as the others do.

Docs: in `docs/architecture.md`, replace the sentence of the design input paragraph "Its `reference/components.css` is the list of what a prototype is built from, so one that lacks a layout class (`ds-page`, `ds-stack`, `ds-row`, `ds-grid`) is refused with Gungnir's reason, `schema.LayoutRefusal`, which says to regenerate the reference." by: "Its `reference/components.css` is the list of what a prototype is built from, with the further stylesheets that an optional `manifest.yaml` at its top lists (`stylesheets: [reference/extra.css]`): their classes count like those of `components.css`, while the layout classes, the steps of `data-gap` and the line length are read from `components.css` only. A manifest with a key other than `stylesheets`, a listed path that is not a `.css` file of the folder, or a listed stylesheet holding `@import`, `url(`, `image-set(`, `src(` or a backslash is refused, as is a `reference/components.css` that lacks a layout class (`ds-page`, `ds-stack`, `ds-row`, `ds-grid`), with Gungnir's reason, `schema.LayoutRefusal`, which says to regenerate the reference." Wrap the lines as the file does.

## design-input-stylesheets-T003: Every prototype page loads the further stylesheets, which sit beside it under stylesheets/

- **Acceptance criteria:**
  - [ ] With `reference/extra.css` listed, every page of `uipage.Files`, `uipage.ScreenFiles` and `uipage.ShellFiles` holds `<link rel="stylesheet" href="stylesheets/reference/extra.css">` right after the `components.css` link and before the `recipes.css` link.
  - [ ] The files these functions return hold `stylesheets/reference/extra.css` with the bytes of the input's file, and `components.css`, `recipes.css`, `tokens.css` and `fonts.css` keep their names and bytes.
  - [ ] A manifest `stylesheets: [reference/extra.css, reference/components.css, tokens.css]` gives two links in that order and the files `stylesheets/reference/extra.css` and `stylesheets/tokens.css`; Odin's `tokens.css` keeps its bytes.
  - [ ] With testdata/design-input (no manifest) the pages and files are byte for byte those of today: every existing test of internal/uipage passes unchanged.
- **Named test:** internal/uipage/uipage_test.go: TestThePagesLoadTheFurtherStylesheets
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** design-input-stylesheets-T001

### What the plan says

Write `TestThePagesLoadTheFurtherStylesheets` in `internal/uipage/uipage_test.go` first: build an input from a copy of `../../testdata/design-input` in `t.TempDir()` plus `reference/extra.css` (styling `.ds-tabs`) and `manifest.yaml` with `stylesheets: [reference/extra.css]`; call `Files` on `gallery()`, `ScreenFiles` on one of its screens and `ShellFiles` on a shell of `shelled()`, and check the head of each page and the file beside them. Also check the manifest `stylesheets: [reference/extra.css, reference/components.css, tokens.css]`.

Behaviour, in `internal/uipage/uipage.go`:

- `page(title, body, in)`: after the line `<link rel="stylesheet" href="components.css">` write, for each path `p` of `in.Stylesheets()` in order, the line `<link rel="stylesheet" href="stylesheets/<p>">`, then the `recipes.css` link as today. With no sheets the page is unchanged byte for byte.
- `loaded(components, in)`: after the `components.css` file, append for each sheet a `File` at `stylesheets/<p>` with the bytes of `in.File(p)`; a missing one is the error `the design input holds no <p>`. Odin writes nothing else under `stylesheets/`, so no sheet overwrites `components.css`, `recipes.css`, `tokens.css`, `fonts.css`, `placeholder.svg`, the logo, the fonts or their licences.
- `Files`, `ScreenFiles` (`internal/uipage/screen.go`) and `ShellFiles` (`internal/uipage/shell.go`) already use `page` and `loaded`; the published `ui/` folder, the review gate's pages, the renders of the measured check and the captures take their files from them. Change nothing there.

Docs: in `docs/architecture.md`, in the list of what the pages load, replace "`components.css`, `recipes.css` built from the recipes, the logo and a placeholder picture)." by "`components.css`, the further stylesheets at `stylesheets/<path>`, loaded after `components.css`, `recipes.css` built from the recipes, the logo and a placeholder picture)."

## design-input-stylesheets-T004: The design session's design_input section names the further stylesheets and their classes

- **Acceptance criteria:**
  - [ ] With `reference/extra.css` listed, the section holds, right after the `design/reference/components.css` line, the line `- design/reference/extra.css: further base components of the company, which a prototype may use beside components.css. Read it whole.`
  - [ ] Its `### Classes` part opens with `The classes of components.css and of the further stylesheets, the only ones a prototype may use:` and its list holds `ds-tabs`.
  - [ ] A `[data-gap="99"]` rule and a `.ds-grid` rule that only `reference/extra.css` holds leave the `### Layout` part equal to that of the same input without the manifest.
  - [ ] With testdata/design-input the section is byte for byte today's: every existing test and golden prompt of internal/engine passes unchanged.
- **Named test:** internal/engine/uidesign_test.go: TestTheDesignInputSectionNamesTheFurtherStylesheets
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** design-input-stylesheets-T001

### What the plan says

Write `TestTheDesignInputSectionNamesTheFurtherStylesheets` in `internal/engine/uidesign_test.go` first. It calls `t.Parallel()` as its first statement. Copy `../../testdata/design-input` into `t.TempDir()` with `os.CopyFS`, add `reference/extra.css` holding `.ds-tabs { display: flex; } .ds-grid { display: grid; } [data-gap="99"] { gap: 0; }` and `manifest.yaml` with `stylesheets: [reference/extra.css]`, `design.Load` it, and call `designInputBody(&run.Run{Setup: &run.Setup{Design: in}})`. Compare its `### Layout` part with the one from `designFixture(t)`. It fails on the parent commit because the line of `design/reference/extra.css` is missing.

Behaviour, in `designInputBody` of `internal/engine/uidesign.go`:

- Right after the line `- design/reference/components.css: the base components, in every variant and state. Read it whole.`, write one line for each path `p` of `in.Stylesheets()`, in order: `- design/<p>: further base components of the company, which a prototype may use beside components.css. Read it whole.` (built with `designFolder`).
- The class list stays `in.Classes()`, which now holds the further stylesheets' classes. When `in.Stylesheets()` is not empty, the `### Classes` part opens with `The classes of components.css and of the further stylesheets, the only ones a prototype may use:`; with none it keeps today's `The classes of components.css, the only ones a prototype may use:`.
- The layout classes of the `### Layout` part are read from `reference/components.css` only: filter `schema.LayoutClasses()` by `design.Classes(css)`, where `css, _ := in.File("reference/components.css")`, not by `in.Classes()`. `in.GapSteps()` already reads that file only.
- With no further stylesheet the section is unchanged byte for byte.

## design-input-stylesheets-T005: A session in a UI leaf is told to read the further stylesheets beside components.css

- **Acceptance criteria:**
  - [ ] With `reference/extra.css` listed, the UI design section a session in a UI leaf reads names `design/reference/extra.css (further base components of the company, which a screen may use beside components.css)` right after `design/reference/components.css (the base components, in every variant and state)`.
  - [ ] With `stylesheets: [reference/extra.css, reference/more.css]`, both are named in that order.
  - [ ] With testdata/design-input (no manifest) the text is byte for byte today's, and `TestTheSessionsOfAUILeafGetTheApprovedUIDesignInTheirLeaf` passes unchanged.
  - [ ] docs/architecture.md says that the design session's section and a UI leaf's section name each further stylesheet.
- **Named test:** internal/engine/uibuild_test.go: TestTheUILeafSectionNamesTheFurtherStylesheets
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** design-input-stylesheets-T003, design-input-stylesheets-T004

### What the plan says

Write `TestTheUILeafSectionNamesTheFurtherStylesheets` in `internal/engine/uibuild_test.go` first. It calls `t.Parallel()` as its first statement. Build inputs from a copy of `../../testdata/design-input` in `t.TempDir()` with `os.CopyFS`: one with no manifest, one with `reference/extra.css` listed, one with `stylesheets: [reference/extra.css, reference/more.css]` (both files styling a class). Call the new function below on each and check the exact text. It fails on the parent commit because the function does not exist.

Behaviour, in `internal/engine/uibuild.go`:

- Move the design-system line of `leafUIDesign` into a new function `leafDesignSystem(in *design.Input) string`, which `leafUIDesign` calls with `r.Setup.Design` (it is not nil there: `uiDocuments` already refuses a run without one).
- With no sheets it returns exactly today's line: `- The company's design system is the leaf's own copy in design/: design/reference/components.css (the base components, in every variant and state) and design/reference/screenshots/ (how they look, where the design input holds them).` followed by a newline, built from `designCopy` as today.
- With sheets, right after `design/reference/components.css (the base components, in every variant and state)` it writes, for each path `p` of `in.Stylesheets()` in order, `, design/<p> (further base components of the company, which a screen may use beside components.css)`, then ` and design/reference/screenshots/ ... ` as today. Example: `..., design/reference/extra.css (further base components of the company, which a screen may use beside components.css) and design/reference/screenshots/ (how they look, where the design input holds them).`
- The implementer and the reviewers of a task read this section; change nothing else of it.

Docs: in `docs/architecture.md`, after the sentence that ends "the logo and a placeholder picture)." (the list of what the pages load), add: "The design session's `design_input` section and the UI design section of a session in a UI leaf name each further stylesheet beside `reference/components.css`."

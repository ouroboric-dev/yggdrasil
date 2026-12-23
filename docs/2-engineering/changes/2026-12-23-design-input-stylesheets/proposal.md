---
title: "Further stylesheets in a design input proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

Today `ygg run --design DIR` copies the whole design folder into a design session's workspace and into each UI leaf's `design/`. But Odin uses only the files it expects. A prototype may use only the classes of `reference/components.css`. A company that has more components in a further stylesheet (tabs, a switch, a photo frame) cannot use them: Odin's prototype check refuses their classes, the prototype pages do not load the file, and no session is told to read it. The factory is generic and must not be adapted to one company. What differs between products has to come in as inputs. This change lets a design input name its further stylesheets (backlog item B-550).

## What changes

- A design input may hold an optional `manifest.yaml` at its top. Its one key, `stylesheets`, lists further stylesheets by their path in the folder, such as `stylesheets: [reference/extra.css]`.
- The classes of the listed stylesheets count like the classes of `reference/components.css`: Odin's check of a prototype (and of a shell) accepts them.
- The `design_input` section of a design session's prompt names each listed stylesheet as a file to read, and its list of the classes a prototype may use includes their classes.
- Each prototype page loads the listed stylesheets after `components.css`, and the folder of prototype pages holds them beside the page.
- The section of the UI design that a session in a UI leaf reads (the implementer and the reviewers of a task) names the listed stylesheets in the leaf's `design/` copy, next to `reference/components.css`.
- `ygg run` (and a resume, and `ygg run review`) refuses the design input before any session starts when `manifest.yaml` holds a key other than `stylesheets`, lists a file the folder does not hold, or lists a file that is not a `.css` file. The message names the problem.
- The same check refuses a listed stylesheet that holds `@import`, `url(`, `image-set(`, `src(` or a backslash, because a prototype page must load nothing from outside its folder.
- Odin's architecture document (`docs/architecture.md`) says what the manifest does.

## What does not change

- A run whose design input has no `manifest.yaml` gives the same prompts and the same prototype pages, byte for byte, as today.
- The files a design input must hold, and every token-contract check of `design.Load` (tokens, fonts, logo, icons, the layout classes of `reference/components.css`), stay as they are.
- The layout classes, the steps `data-gap` takes and the line length of the measured check are still read from `reference/components.css` only.
- The design input's hash covers every file of the folder, the manifest included; the copies at `.factory/design/` and in each UI leaf's `design/` stay whole copies of the folder, and a resume still refuses a design input that changed.
- `YGG_DESIGN_SHA256` and the UI realms' design-copy check work as today.
- A prototype page still holds no style or script of a session's, and loads only files beside it: `fonts.css`, `tokens.css`, `components.css` and `recipes.css` keep their names and their order.
- The fidelity check of a built leaf is not extended (that is B-560), and no other leaf, library, realm or the umbrella is edited.
- No guarded path of `guardrails.yaml` is touched, and no module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A test written before the change, with a design input whose manifest lists `reference/extra.css`, fails on the current code because a prototype that uses a class of that file is refused.
- After the change, a prototype that uses a class only `reference/extra.css` styles passes Odin's check, and one that uses a class no stylesheet styles is still refused.
- The `design_input` section of a design session lists the classes of the further stylesheet and names the file to read.
- Every prototype page of such a run loads the further stylesheet after `components.css`, and the file is in the folder of the pages.
- The UI design section of a session in a UI leaf names the further stylesheet.
- `ygg run --design DIR` stops before any session with a message naming the problem when the manifest has an unknown key, lists a missing file, lists a file that is not `.css`, or lists a stylesheet holding `@import`, `url(`, `image-set(`, `src(` or a backslash.
- With the design input in `testdata/design-input` (no manifest), the prompts and the prototype pages equal those of the current code, and every existing test passes unchanged.

## Risks

- Tests and golden prompts pin today's `design_input` section and page head; any change to the no-manifest output would break them, and the change must not touch them.
- The pages are also drawn by the measured check (renders) and their hash may be part of what is kept: a page that loads one more file must still be drawn in a sandbox that holds that file.
- A further stylesheet's file name could clash with a file Odin writes beside the pages (`components.css`, `recipes.css`, `tokens.css`, `fonts.css`, `placeholder.svg`).
- The class list a session reads grows: a large further stylesheet makes the prompt longer.
- The step prompts of `jormungandr` (`ui-outline`, `ui-recipes`, `ui-screen`, the reviewers) name `components.css` only; they are another leaf and are not edited, so they may say less than the section Odin writes.
- The spec text that says a prototype is built 'only from the reference's `components.css`' (v0 spec §4.2) lives in the umbrella's `docs/`, which this change may not edit, so the spec and Odin may disagree until someone updates it.
- A further stylesheet could restyle or override the base classes; nothing in this change checks that, and the fidelity check does not compare it (B-560).

## Decisions

- **Decided 2026-12-23:** An optional `manifest.yaml` in the design folder lists further stylesheets; their classes count like the base ones in the prototype check and in the list the design sessions read; the pages load them after `components.css`; design sessions and UI-leaf sessions are told to read them; no manifest gives today's prompts and pages.
  The request records this fix as decided with the founder on 2026-12-23, so that what differs between companies comes in as an input.
- **Decided 2026-12-23:** The fidelity check is not extended in this change.
  The request leaves it to B-560, which lives in another leaf.
- **Decided 2026-12-23:** The change is made in the leaf `engine/odin` only, test first.
  The rules of the change request say so.

## Open questions

- **q1:** The request marks the refusals as 'Proposed' (unknown key; missing or non-`.css` file; `@import`, `url(`, `image-set(`, `src(` or a backslash in a listed stylesheet). Are they approved as written?
  (Who can answer: The founder (product owner).)
- **q2:** May a further stylesheet add layout classes or `[data-gap]` steps, or do those stay read from `reference/components.css` only, as this proposal assumes?
  (Who can answer: The founder.)
- **q3:** Should the manifest be refused when it lists `reference/components.css` itself, lists a file twice, or holds an empty list?
  (Who can answer: The founder.)
- **q4:** Who updates the spec text that the change alters (v0 spec §4.1 design input and §4.2 'built only from the reference's components.css', and the brand tools spec §5.5/§5.8 if the shape of the folder is defined there), since this change may edit only the leaf `odin`?
  (Who can answer: The founder, or whoever owns the umbrella's specs.)
- **q5:** Should the step prompts in `jormungandr` that name only `components.css` also mention further stylesheets, in a separate backlog item?
  (Who can answer: The founder.)

## Notes

- Read in the copy: `internal/design/design.go` (Load, Classes from `reference/components.css` only), `internal/uipage/uipage.go` (contextOf, the pages' four `<link>`s, `loaded`), `internal/engine/uidesign.go` (`designInputBody`) and `internal/engine/uibuild.go` (`leafUIDesign`), and `docs/architecture.md`.
- Nothing named `manifest.yaml` exists in the design input code today; `testdata/design-input` holds no manifest.
- The spec that states the old behaviour is in the umbrella (`docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md`), not in the leaf; see q4.
- The backlog item is 'Reasoned' from a reading of the code, not probed by a run.

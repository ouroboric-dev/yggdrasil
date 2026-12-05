---
title: Tasks for reviewer screenshots
status: draft
date: 2026-12-05
related: [proposal.md, delta.md, ../2026-10-27-product-ui-from-design-system/tasks.md]
style: spec
---

# Tasks: reviewer screenshots

Each task starts from its repository's `origin/main`, writes its named test first and sees it fail, and ends with a
pull request opened with `ouroboric/scripts/pr-open.sh`. A repository bumps its `go.mod` only after its dependency
merged. Test fixtures name only "Example Studio". Sizes: S is under 100 changed lines, M is 100 to 400. The
`midgard-react` part of UI-T08 merges before RS-T08. RS-T00 to RS-T13 and RS-T16 finish before UI-T10.

```text
RS-T00 ── RS-T01 ──┬─ RS-T02 ──┬─ RS-T04 ─────────────┐
                   │           ├─ RS-T07 ── RS-T08 ───┤
                   │           └─ RS-T09 ─────────────┼─ RS-T10 ── RS-T11 ── RS-T12 ── RS-T13
                   └─ RS-T03 ──┬─ RS-T05 ─────────────┤
                               └─ RS-T06 ─────────────┘

RS-T11 ── RS-T16
Only if Q4 asks for it: RS-T05 ── RS-T14 ── RS-T15
```

- [ ] **RS-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval.
  - Accept: the v0 spec holds the delta with the founder's answers; the UI-T08 task of the product UI change carries
    the new missing-component sentence; the two changes link each other.
  - Test: the repository's pre-commit passes on the changed files (documents only).
- [ ] **RS-T01 Prove that an image reaches a headless session.** Layer `gleipnir`. Size S. Depends on: RS-T00,
      the founder's yes to Q5.
  - Accept: for `opencode` 1.18.32 with `--file` and a prompt on stdin, and for `claude` 2.1.284 with
    `--input-format stream-json`, a session on a generated picture of a random word answers that word; the exact
    command lines and event shapes are saved as fixtures; if one fails, work stops and the proposal changes.
  - Test: `integration_images_test.go`, `TestAnAttachedImageReachesTheModel`, skipped unless the operator asks for
    paid sessions.
- [ ] **RS-T02 The schemas of address, task screens, captures and the source.** Layer `gungnir`. Size M. Depends on:
      RS-T01.
  - Accept: `ygg.ui/v1` requires `screens[].address` and `Check` refuses a repeated or a forbidden address;
    `ygg.plan/v1` and the features file hold `tasks[].screens` (at most 3); `pack.yaml` holds `leaf.captures`, which
    names a check of `leaf.checks`; a loop and a reviewer may declare `screens`.
  - Test: `schema/ui_test.go`, `TestUIRefusesAForbiddenAddress`; `schema/pack_test.go`,
    `TestCapturesNamesACheckOfTheLeaf`.
- [ ] **RS-T03 The adapter contract for images.** Layer `gungnir`. Size S. Depends on: RS-T01.
  - Accept: `Task.Images` (relative PNG paths, no `..`); the `ImageReader` interface; `factory.yaml`
    `roles.<role>.images`, a boolean, false by default.
  - Test: `agent_test.go`, `TestATaskRefusesAnImageOutsideItsFolder`.
- [ ] **RS-T04 `ygg-submit` and the check's files.** Layer `gleipnir`. Size S. Depends on: RS-T02.
  - Accept: `ygg-submit` refuses what `UI.Check` refuses (parity fixtures); `checks.Spec` takes a folder and file
    names, and returns the bytes of each, read as a regular file with a bound for each file and for all; a missing
    file, a link, a pipe and a file over the bound are errors.
  - Test: `checks/checks_test.go`, `TestReadsOnlyTheNamedFilesWithinTheBound`.
- [ ] **RS-T05 `opencode` attaches images.** Layer `gleipnir`. Size S. Depends on: RS-T03.
  - Accept: one `--file` for each image, in order; with `images: true` the session's configuration declares image
    input for an OpenRouter and a local model; with images and `images` false the session does not start.
  - Test: `opencode/opencode_test.go`, `TestImagesAreAttachedOrTheSessionIsRefused`.
- [ ] **RS-T06 `claude-code` attaches images.** Layer `gleipnir`. Size M. Depends on: RS-T03.
  - Accept: a task with images sends one user message with the prompt and one image block for each file, as the
    fixture of RS-T01; a task with none runs as today; the contract suite covers both adapters.
  - Test: `claudecode/claudecode_test.go`, `TestImagesGoInTheFirstMessage`.
- [ ] **RS-T07 The route list as a library, and the build rung.** Layer `midgard-react`. Size S. Depends on: RS-T02.
  - Accept: `lib/routes.mjs` holds the route listing and matching that `a11y.mjs` uses, with its tests unchanged;
    `web-screens-build.sh` builds the app when `YGG_SCREENS` lists a screen and does nothing when it lists none.
  - Test: `checks_test.go`, `TestScreensBuildRunsOnlyForListedScreens`.
- [ ] **RS-T08 The capture rung.** Layer `midgard-react`. Size M. Depends on: RS-T07.
  - Accept: `web-screens.sh` and `lib/screens.mjs` meet "Screens, capture" of the delta; `pack.yaml` adds
    `screens-build` and `screens` after `a11y` and names `leaf.captures: screens`; the implementer prompt says to
    build each screen at its address.
  - Test: `checks_test.go`, `TestScreensArePhotographedInBothModesBesideThePrototype`, with cases for an unrouted
    address, a redirect, a mock with a security scheme, an outside request and a page that never stops. If the cases
    take the task past M, the prototype side and the caption become a second pull request.
- [ ] **RS-T09 The address and the readiness rules.** Layer `odin`. Size M. Depends on: RS-T02.
  - Accept: `ui.md`, the gate page and the `ui-design` input show each address; `features.json` and the task input
    hold the task's screens; the DoR check refuses an unknown id, a screen in no task and a screen on a leaf with no
    user interface.
  - Test: `internal/engine`, `TestAScreenInNoTaskSendsThePlanBack`.
- [ ] **RS-T10 Capture and collect.** Layer `odin`. Size M. Depends on: RS-T04, RS-T08, RS-T09.
  - Accept: `YGG_SCREENS` and the prototype pages reach the capture rung; the files are read by Odin's names,
    validated, kept in the run folder with commit and hashes, and logged; a file left in `/tmp/ygg-captures` is never
    taken; a resume with missing files captures again.
  - Test: `internal/engine`, `TestOnlyTheExpectedCapturesAreKept`.
- [ ] **RS-T11 Delivery to the reviewers.** Layer `odin`. Size M. Depends on: RS-T05, RS-T06, RS-T10.
  - Accept: the `screens` input lists and attaches the kept files; they are written before the read-only snapshot
    and removed after the session; none is in a commit; a file the implementer left in the input folder is gone; a
    review does not start with a picture missing; a role that reads no images is refused before `ui-design`, and
    `ygg doctor` warns of it.
  - Test: `internal/engine`, `TestPlantedCapturesNeverReachAReviewer` and
    `TestAReviewerWithoutImagesRefusesAUIRun`.
- [ ] **RS-T12 The graph and the prompts.** Layer `voluspa`. Size S. Depends on: RS-T11.
  - Accept: the spec-compliance and quality reviewers declare `screens`; their prompts hold "Screens beside their
    prototypes (review)" of the delta and no longer say that no picture exists; `ui-design` asks for an address for
    each screen; `plan` asks for each task's screens and for contract examples.
  - Test: `prompts_test.go`, `TestTheScreenReviewersDeclareAndReadThePictures`.
- [ ] **RS-T13 Pointers and a smoke.** Layer `yggdrasil`. Size S. Depends on: RS-T12.
  - Accept: the submodule pointers hold the merged work; a run with scripted agents on the real engine, whose one
    screen task is built from a fixture of "Example Studio", keeps 8 pictures, and the founder looks at them. The
    script goes to `ouroboric/scripts/`, with its test.
  - Test: `scripts/tests/`, a test of the smoke's script with a stub engine.
- [ ] **RS-T14 A local model's projector (only if Q4 asks for it).** Layer `odin`. Size S. Depends on: RS-T05.
  - Accept: a model of the list may name its projector file, which `ygg models preset` passes to llama-server.
  - Test: `internal/models`, `TestAProjectorReachesThePreset`.
- [ ] **RS-T15 The projector on the GPU (only if Q4 asks for it).** Layer `ouroboric`. Size S. Depends on: RS-T14.
  - Accept: `ygg-models.sh setup` downloads the projector; a session on the GPU names the word of a generated
    picture, with the draft model on, or the example list says it must be off.
  - Test: `scripts/tests/`, a test of the download with a stub downloader.
- [ ] **RS-T16 The proof run's reviewer reads images.** Layer `ouroboric`. Size S. Depends on: RS-T11.
  - Accept: `ygg-proof-run.sh` writes `images: true` for an `opencode` reviewer when the operator says its model
    reads images, and its dry run prints it.
  - Test: `scripts/tests/`, `ygg-proof-run` writes the reviewer's `images` line.

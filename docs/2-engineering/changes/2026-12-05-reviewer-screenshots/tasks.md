---
title: Tasks for reviewer screenshots
status: accepted
date: 2026-12-05
related: [proposal.md, delta.md, ../2026-10-27-product-ui-from-design-system/tasks.md]
style: spec
---

# Tasks: reviewer screenshots

Each task starts from its repository's `origin/main`, writes its named test first and sees it fail, and ends with a
pull request opened with `ouroboric/scripts/pr-open.sh`. A repository bumps its `go.mod` only after its dependency
merged. Test fixtures name only "Example Studio". Sizes: S is under 100 changed lines, M is 100 to 400. The
RS-T00 to RS-T13 and RS-T16 to RS-T19 finish before UI-T10. RS-T14 and RS-T15, images for local models, were dropped
from this change.

```text
RS-T00 ── RS-T01 ──┬─ RS-T02 ──┬─ RS-T04 ─────────────┐
                   │           ├─ RS-T07 ── RS-T08 ───┤
                   │           └─ RS-T09 ─────────────┼─ RS-T10 ── RS-T11 ── RS-T12 ── RS-T13
                   └─ RS-T03 ──┬─ RS-T05 ─────────────┤
                               └─ RS-T06 ─────────────┘

RS-T11 ── RS-T16
RS-T08 ── RS-T17
```

- [x] **RS-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's approval.
  - Accept: the v0 spec holds the delta with the founder's answers; the UI-T08 task of the product UI change carries
    the new missing-component sentence; the two changes link each other.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: the backlog item for images for local models is B-227.
- [x] **RS-T01 Prove that an image reaches a headless session.** Layer `gleipnir`. Size S. Depends on: RS-T00,
      the founder's yes to Q5 (given 2026-12-05).
  - Accept: for `opencode` 1.18.32 with `--file` and a prompt on stdin, and for `claude` 2.1.284 with
    `--input-format stream-json`, a session on a generated picture of a random word answers that word; the exact
    command lines and event shapes are saved as fixtures; if one fails, work stops and the proposal changes; the
    `opencode` session takes 36 pictures; `qwen/qwen4-35b-a3b` and `qwen/qwen3.8-27b` are each asked to name a
    difference planted between two pictures, and the result of each is recorded; all within $0.10.
  - Test: `integration_images_test.go`, `TestAnAttachedImageReachesTheModel`, skipped unless the operator asks for
    paid sessions.
  - Done: gleipnir#37. `opencode` and `claude` both read a word from a picture. The first run failed: the blocky
    test font made `qwen/qwen3.8-27b` misread letters; the second run, in a smooth font, passed. `qwen/qwen3.8-27b` read
    both words and found the planted difference; `qwen/qwen4-35b-a3b` missed one letter of a word and found the
    difference. The reviewer model is `qwen/qwen3.8-27b`. 36 pictures take about 51k input tokens. Both runs cost
    about $0.012 on OpenRouter, within $0.10.
- [x] **RS-T02 The schemas of address, task screens, captures and the source.** Layer `gungnir`. Size M. Depends on:
      RS-T01.
  - Accept: `ygg.ui/v1` requires `screens[].address`, holds `screens[].states` (at most 2) and `Check` refuses a
    repeated or a forbidden address;
    `ygg.plan/v1` and the features file hold `tasks[].screens` (at most 3 views, an answer with each state); `pack.yaml` holds `leaf.captures`, which
    names a check of `leaf.checks`; a loop and a reviewer may declare `screens`.
  - Test: `schema/ui_test.go`, `TestUIRefusesAForbiddenAddress`; `schema/pack_test.go`,
    `TestCapturesNamesACheckOfTheLeaf`.
  - Done: gungnir#41.
- [x] **RS-T03 The adapter contract for images.** Layer `gungnir`. Size S. Depends on: RS-T01.
  - Accept: `Task.Images` (relative PNG paths, no `..`); the `ImageReader` interface; `factory.yaml`
    `roles.<role>.images`, a boolean, false by default.
  - Test: `agent_test.go`, `TestATaskRefusesAnImageOutsideItsFolder`.
  - Done: gungnir#42.
- [x] **RS-T04 `ygg-submit` and the check's files.** Layer `gleipnir`. Size S. Depends on: RS-T02.
  - Accept: `ygg-submit` refuses what `UI.Check` refuses (parity fixtures); `checks.Spec` takes a folder and file
    names, and returns the bytes of each, read as a regular file with a bound for each file and for all; a missing
    file, a link, a pipe and a file over the bound are errors.
  - Test: `checks/checks_test.go`, `TestReadsOnlyTheNamedFilesWithinTheBound`.
  - Done: gleipnir#40.
- [x] **RS-T05 `opencode` attaches images.** Layer `gleipnir`. Size S. Depends on: RS-T03.
  - Accept: one `--file` for each image, in order; with `images: true` the session's configuration declares image
    input for an OpenRouter and a local model; with images and `images` false the session does not start.
  - Test: `opencode/opencode_test.go`, `TestImagesAreAttachedOrTheSessionIsRefused`.
  - Done: gleipnir#39 and gleipnir#41 (the contract skip).
- [x] **RS-T06 `claude-code` attaches images.** Layer `gleipnir`. Size M. Depends on: RS-T03.
  - Accept: a task with images sends one user message with the prompt and one image block for each file, as the
    fixture of RS-T01; a task with none runs as today; the contract suite covers both adapters.
  - Test: `claudecode/claudecode_test.go`, `TestImagesGoInTheFirstMessage`.
  - Done: gleipnir#38.
- [x] **RS-T07 The route list as a library, and the build rung.** Layer `midgard-react`. Size S. Depends on: RS-T02.
  - Accept: `lib/routes.mjs` holds the route listing and matching that `a11y.mjs` uses, with its tests unchanged;
    `web-screens-build.sh` builds the app when `YGG_SCREENS` lists a screen and does nothing when it lists none.
  - Test: `checks_test.go`, `TestScreensBuildRunsOnlyForListedScreens`.
  - Done: midgard-react#42.
- [x] **RS-T08 The capture rung.** Layer `midgard-react`. Size M. Depends on: RS-T07.
  - Accept: `web-screens.sh` and `lib/screens.mjs` meet "Screens, capture" of the delta; `pack.yaml` adds
    `screens-build` and `screens` after `a11y` and names `leaf.captures: screens`; the implementer prompt says to
    build each screen at its address.
  - Test: `checks_test.go`, `TestScreensArePhotographedInBothModesBesideThePrototype`, with cases for an unrouted
    address, a redirect, a mock with a security scheme, an outside request and a page that never stops. If the cases
    take the task past M, the prototype side and the caption become a second pull request.
  - Done: midgard-react#43.
- [x] **RS-T09 The address and the readiness rules.** Layer `odin`. Size M. Depends on: RS-T02.
  - Accept: `ui.md`, the gate page and the `ui-design` input show each address and each state with its prototype;
    `features.json` and the task input hold the task's views; the DoR check refuses an unknown view, a screen or state
    in no task, a state's answer with no example, and a view on a leaf with no user interface.
  - Test: `internal/engine`, `TestAScreenInNoTaskSendsThePlanBack`.
  - Done: odin#65.
- [x] **RS-T10 Capture and collect.** Layer `odin`. Size M. Depends on: RS-T04, RS-T08, RS-T09.
  - Accept: `YGG_SCREENS` and the prototype pages reach the capture rung; the files are read by Odin's names,
    validated, kept in the run folder with commit and hashes, and logged; a file left in `/tmp/ygg-captures` is never
    taken; a resume with missing files captures again.
  - Test: `internal/engine`, `TestOnlyTheExpectedCapturesAreKept`.
  - Done: odin#67.
- [x] **RS-T11 Delivery to the reviewers.** Layer `odin`. Size M. Depends on: RS-T05, RS-T06, RS-T10.
  - Accept: the `screens` input lists and attaches the kept files; they are written before the read-only snapshot
    and removed after the session; none is in a commit; a file the implementer left in the input folder is gone; a
    review does not start with a picture missing; a role that reads no images is refused before `ui-design`, and
    `ygg doctor` warns of it.
  - Test: `internal/engine`, `TestPlantedCapturesNeverReachAReviewer` and
    `TestAReviewerWithoutImagesRefusesAUIRun`.
  - Done: odin#68.
- [x] **RS-T12 The graph and the prompts.** Layer `voluspa`. Size S. Depends on: RS-T11.
  - Accept: the spec-compliance and quality reviewers declare `screens`; their prompts hold "Screens beside their
    prototypes (review)" of the delta and no longer say that no picture exists; `ui-design` asks for an address for
    each screen; `plan` asks for each task's screens and for contract examples.
  - Test: `prompts_test.go`, `TestTheScreenReviewersDeclareAndReadThePictures`.
  - Done: voluspa#14.
- [x] **RS-T13 Pointers and a smoke.** Layer `yggdrasil`. Size S. Depends on: RS-T12.
  - Accept: the submodule pointers hold the merged work; a run with scripted agents on the real engine, whose one
    screen task is built from a fixture of "Example Studio", has one failure state, keeps 24 pictures, and the founder looks at them. The
    script goes to `ouroboric/scripts/`, with its test.
  - Test: `scripts/tests/`, a test of the smoke's script with a stub engine.
  - Done: [ouroboric#96](https://github.com/ouroboric-dev/ouroboric/pull/96) (the script),
    [gleipnir#42](https://github.com/ouroboric-dev/gleipnir/pull/42) (the scripted adapter reads images) and this pull
    request (the pointers at the merged work, and `go 1.26.0` in `go.work`). The smoke ran on 2026-12-06 with no patch:
    `ygg-smoke-captures.sh --build`, every check passed, 24 pictures (364 KiB), in
    `~/ygg-it/smoke-captures-20261206-143738.CAjh` (the pictures are in its `pictures/` folder). The founder looks at
    them.
- [x] **RS-T16 The proof run's reviewer reads images.** Layer `ouroboric`. Size S. Depends on: RS-T11.
  - Accept: `ygg-proof-run.sh` writes `images: true` for an `opencode` reviewer when the operator says its model
    reads images, and its dry run prints it.
  - Test: `scripts/tests/`, `ygg-proof-run` writes the reviewer's `images` line.
  - Done: ouroboric#95.
- [x] **RS-T17 Signed-in screens.** Layer `yggdrasil`. Size S. Depends on: RS-T08.
  - Accept: a short note says, with a run of the capture rung on a fixture of "Example Studio", which screens behind
    sign-in or a private link the mock already shows as signed in, and which are redirected; for those it proposes how
    to photograph them. The founder decides before any of it is built.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: [yggdrasil#160](https://github.com/ouroboric-dev/yggdrasil/pull/160) (the note only, `signed-in-screens.md`,
    beside this file). The founder decided on 2026-12-06: the prompt rule is yes (RS-T18), the sample session is yes
    (RS-T19), and a screen behind a guard that reads the browser is not allowed unless the sample session covers it.
- [x] **RS-T18 The guard rule in the implementer's prompt.** Layer `midgard-react`. Size S. Depends on: RS-T17.
  - Accept: the implementer's prompt says that the guard of a screen asks the API (for example `GET /me`) and never
    reads a token from the browser; the token goes in a request header; a private link carries its secret in the
    address and the API checks it.
  - Test: `prompts_test.go`, `TestPromptGuardsAskTheAPI`.
  - Done: [midgard-react#46](https://github.com/ouroboric-dev/midgard-react/pull/46).
- [ ] **RS-T19 The sample session in the capture rung.** Layer `midgard-react`. Size S. Depends on: RS-T17.
  - Accept: before it loads a built view, the rung writes `localStorage` `session=sample` and the cookie
    `session=sample`, and nothing else; the names are the rung's, never read from the leaf; a guard that reads
    another name still redirects, and the caption says so. The delta and §9.5 hold the sentence.
  - Test: `checks_test.go`, the subtest "the prepared session" of
    `TestScreensArePhotographedInBothModesBesideThePrototype`.
  - Done: [midgard-react#47](https://github.com/ouroboric-dev/midgard-react/pull/47) (open when this was written).

---
title: Reviewers see each built screen beside its prototype
status: draft
date: 2026-12-05
related: [delta.md, tasks.md, ../2026-10-27-product-ui-from-design-system/proposal.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../../backlog.md]
style: direction
---

# Change proposal: reviewers see each built screen beside its prototype

## Bottom line

Before the proof run (UI-T10), the factory photographs each screen that a task builds, in light and dark, against
fake data, and gives those pictures, beside pictures of the prototype, to the spec-compliance and quality reviewers.
It costs about 8,000 to 14,000 input tokens for each screen in each review session, and the reviewer model must be one
that reads images. Approving this proposal approves the defaults below; the open questions at the end can change them.

## Why

The accepted change [product UI from design system](../2026-10-27-product-ui-from-design-system/delta.md) requires
that each built screen is captured in both modes and shown beside its prototype to two reviewers. Task UI-T08 could
only deliver the prototypes: the reviewer prompts say "you are given no picture of the built screens", and the
reviewers compare from the code. Four pieces are missing:

1. The design output (`ygg.ui/v1`) records no address for a screen, so nothing knows what to open.
2. The plan (`ygg.plan/v1`) names a task's screens only in prose, so nothing knows which screens a task builds.
3. No step runs the built app against the contract mock and photographs it. The fidelity check opens only
   `/styleguide`.
4. Nothing carries an image from a step in the sandbox to a reviewer session, and neither agent adapter can send one.

## Decided by the founder

- **Decided 2026-12-05:** the screenshots are built before the proof run UI-T10. The design records each screen's
  address, a step photographs it in both modes against fake data, and the two reviewers get the images.
- **Decided 2026-12-05:** when the implementer needs a component that the approved design lacks, it reports itself
  blocked. There is no route back to design.

## What changes

The path of one screen, from design to review:

1. **Design.** Each screen gets an `address`, a concrete path with sample values, such as `/galleries/sample`.
   `ui.md` shows it, and the founder sees it at the UI gate.
2. **Plan.** Each task lists the ids of the screens it builds (`screens`, at most 3). The readiness check refuses a
   plan where a screen of the design is in no task.
3. **Capture.** Two new last rungs of the web ladder. The first builds the app from the attempt's commit. The second
   runs only factory code: it serves the build in front of a mock of the leaf's contract and photographs each listed
   screen and its prototype with the realm's pinned browser, in light and dark, at 390 and 1280 pixels wide. Each
   picture carries a caption that factory code draws: screen, mode, width, and "built" or "prototype". An address
   that the app does not route is a finding for the implementer.
4. **Collect.** Odin reads the pictures out of the sandbox by names that Odin itself chose, checks that each is a PNG
   within bounds, and keeps them in the run folder on the host, with their hashes.
5. **Review.** For the two reviewers, Odin writes the pictures into the leaf's git-ignored input folder, attaches
   them to the session's first message, and removes them after the session.

## What each repository changes

| Repository | Change |
| --- | --- |
| `gungnir` | `ygg.ui/v1`: `screens[].address`. `ygg.plan/v1` and the features file: `tasks[].screens`. `pack.yaml`: `leaf.captures`. Graph: the input source `screens`. `Task.Images`, the `ImageReader` interface, `factory.yaml` `roles.<role>.images` |
| `gleipnir` | `checks` reads named files back from the sandbox, bounded. `opencode` and `claudecode` attach images and say whether they can. `ygg-submit` holds the new schema rules |
| `midgard-react` | `web-screens-build.sh`, `web-screens.sh` and `lib/screens.mjs`; the route listing moves to a library that `a11y.mjs` shares; `pack.yaml` |
| `odin` | the address in `ui.md`; the readiness rules; the capture step; the `screens` input; the refusal of a reviewer that reads no images |
| `voluspa` | the two reviewers declare `screens`; the prompts of `ui-design`, `plan`, spec-compliance and quality |
| `yggdrasil` | the v0 spec, pointers |
| `ouroboric` | the proof run's reviewer setting, a smoke script; the model list's projector only if Q4 asks for it |
| `jormungandr`, `helheim-go`, `niflheim-local` | none |

`ygg.check/v1` and `ygg.review/v1` do not change. Images do not travel in a check result: a manifest written in the
sandbox would be one more thing to distrust, and Odin already knows which files it asked for.

## Which models read images

Checked on 2026-12-05 against the versions that `gleipnir` pins. "Read in the binary" means read in the program's
bundled code, with no session run.

| Role setup | Reads images? | Basis |
| --- | --- | --- |
| `opencode`, `openrouter/deepseek/deepseek-v4-flash` | no | read in the binary: the model catalog of OpenCode 1.18.32 gives input `text` only |
| `opencode`, `openrouter/qwen/qwen3.8-27b` | yes | the same catalog: input `text`, `image`, `video` |
| `opencode`, `local/<name>` | not today | `gleipnir`'s local configuration declares no input modalities, and OpenCode then replaces an image with the text "this model does not support image input". The example model list loads no projector file (`mmproj`). The example's Hugging Face repository holds `mmproj-F16.gguf` (928 MB) |
| `claude-code` | expected yes | Anthropic's models read images. `gleipnir` has no image code today, and attaching one through `claude -p` 2.1.284 is **not verified** |

`opencode run` 1.18.32 has a `--file` option that attaches files (read in its help text). That an attached image
reaches the model in a headless sandbox session is **not verified** for either adapter. Task RS-T01 proves it first,
and the design changes if it fails.

A text-only model that gets an image does not stop: OpenCode hands it an error sentence and the review goes on. So the
factory does not guess. An `opencode` role says `images: true` in `factory.yaml`, and a run of a UI product whose
screen reviewers do not read images is refused before the `ui-design` session.

## Widths and data

| Choice | Default | Alternatives |
| --- | --- | --- |
| Widths | 390 and 1280 px: 8 pictures for each screen | add 820 px, as the gate and the fidelity check use (12 pictures, about 40% more tokens); 390 px only (4 pictures) |
| Data | the success answer of the mock, from the contract's examples | add an empty and an error state, asked of the mock by name (up to 3 times the pictures); a loading state, by delaying the mock |
| Page height | the full page, cut at 1600 px | the first viewport only (cheaper, hides what is below); no cut |

Reviewers keep judging empty, loading and error states from the code, as they do today.

## Cost

Estimates, not measurements.

- **Tokens per picture.** Anthropic counts one token for each 28 by 28 pixel patch
  ([vision documentation](https://platform.claude.com/docs/en/build-with-claude/vision), read 2026-12-05). A picture
  390 wide is about 450 to 830 tokens; one 1280 wide about 1,560 to 2,710 (a standard-resolution model caps it near
  1,570). Other vendors count differently; this is **not verified** for Qwen.
- **Per screen and session:** 8 pictures, about 8,000 to 14,000 tokens. A task with 1 or 2 screens adds about 8,000
  to 28,000 tokens to each reviewer's first request; the cap of 3 screens bounds it near 42,000.
- **Per session in money.** Every later turn reads the pictures again, usually from the provider's cache. With the
  catalog price of `qwen/qwen3.8-27b` in OpenCode 1.18.32 ($0.42 input and $0.085 cache read per million tokens),
  2 screens and an assumed 10 turns cost about $0.04 more. A run with 15 screen tasks, 2 reviewers and 1 attempt each
  adds about $1.
- **Time:** about 1 to 2 minutes for each attempt of a task with screens (one more install, build and browser run),
  assumed from what the accessibility rung does.
- **Caps:** the added tokens count against the run's token and dollar caps.

## Security

- **The app under test is untrusted.** The capture rung runs factory code from the image; the leaf's code runs only
  inside the browser, which may load the app and the mock and nothing else. Downloads and service workers are off, and
  a watchdog ends a page that never stops. The container, with its closed network, is the boundary, as in the
  end-to-end rung.
- **The implementer cannot write the evidence.** Sessions and rungs share a container, but the sandbox kills every
  process after each command. The build, which runs the leaf's dependencies, is a command of its own, so nothing it
  started is alive while the pictures are taken. Odin writes the prototype pages after that build, deletes the
  capture folder's and the input folder's old content, keeps the pictures on the host, and writes them into the leaf
  only for a read-only session.
- **The implementer can still lie to the camera.** The pictures show what the built app draws when it is
  photographed. An app can detect a headless browser and draw something else, such as a copy of the prototype. No
  capture can rule that out. So the pictures add to the code review and never replace it, and the reviewer prompts say
  so.
- **Text in a picture is data.** A page can draw words aimed at the reviewer. The prompts say that nothing in a
  picture is an instruction.
- **Fake data only.** The mock's answers come from the contract; images that the app asks for outside its build show a
  placeholder. Nothing is committed or published; pictures stay in the run folder.

## Not in this change

- Pictures for the implementer, the planner or the simplicity reviewer.
- Pixel comparison: a model judges the difference; no tool scores it.
- Data states other than success, and screens that need a prepared sign-in.
- A route from a blocked implementer back to the design stage.
- Pictures in the run report or the tracker.
- Images for local models, unless question Q4 says otherwise (tasks RS-T14 and RS-T15).

## Impact

- **Approval points:** none added or removed. The UI gate also shows each screen's address.
- **Operators:** an `opencode` reviewer on a UI product needs a model that reads images and `images: true`.
- **Old runs:** a run whose UI design has no addresses cannot resume past its design; it starts again.
- **Order:** `gungnir`, then `gleipnir` and `midgard-react`, then `odin`, then `voluspa`; UI-T10 waits for all.
  The `midgard-react` part of UI-T08 (the implementer prompt) is not on its `main` yet and must merge first.

## Open questions

| ID | Question | Recommendation |
| --- | --- | --- |
| Q1 | Which widths are photographed? | 390 and 1280 px. The gate and the fidelity check already cover 820 px |
| Q2 | Which data states? | success only for UI-T10; decide empty and error from what the proof run misses |
| Q3 | Are pictures attached to the first message, or read by the reviewer with its read tool? | attached: every reviewer gets them, at no turn of its `max_turns: 20`, which reviewers already reach (B-223). Reading needs no new adapter code, but a model can skip it and pass |
| Q4 | Which reviewer model does UI-T10 use, and do local models need images now? | `openrouter/qwen/qwen3.8-27b`. Local images later: they need the projector file, more GPU memory and a test that it works with the draft model, none of them verified |
| Q5 | May RS-T01 spend real sessions to prove that each adapter delivers an image? | yes: one short session on each, under $0.10 on OpenRouter plus one subscription turn |
| Q6 | A screen that the app redirects, for example to a sign-in page: finding, or picture of where it led? | picture of where it led, with that in the caption; the reviewer judges from the code. A finding could ask the implementer for something it cannot do |
| Q7 | A blocked implementer stops the task for a person, who can answer it or end the run, but cannot change the design. Is that enough for v0? | yes. If UI-T10 hits it, add a backlog item for a route back through the UI gate |

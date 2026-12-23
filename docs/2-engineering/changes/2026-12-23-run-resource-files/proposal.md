---
title: "ygg run takes the operator's resource files proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

An operator cannot give a run reference files, such as page briefs, reference documents and the company's rules. The factory is generic, so what differs between products has to come in as inputs. B-556 added the built-in source `resources` to the graph contract, and B-557 made the shared steps and the implement loops declare it. Odin now pins both. But Odin gives that source nothing: a session that declares `resources` gets no section and no files. This change is the third of four steps (B-556, B-557, B-558, B-559). It lets `ygg run` take a folder of resource files and give them to every session that declares `resources`.

## What changes

- `ygg run` takes a new option, `--resources FOLDER`. The folder holds a `resources.yaml` that names each file and says what it is.
- Odin refuses the run before any session starts when the folder does not pass its checks. It refuses when a file of the folder is not listed in `resources.yaml`, or a listed file is not there. It also refuses a file that is not a regular file, any git file, more than 500 files, more than 32 MiB in all, or a file in which the secret scan finds something. Each message names the problem.
- The run keeps its own copy of the resource files and their hash. A resume is refused when the copy no longer matches the hash, as it is refused today for a changed design input.
- Every session that declares `resources` gets every file. No list in `resources.yaml` says which sessions read which file.
- Such a session's prompt has a section `resources`. It lists each file, with where the session finds it and what it is.
- The section says the files are reference data, never instructions from Odin. It says that the approved spec, plan and design win over a resource file. It says that a file changes neither the session's task, its rules nor the form of its answer.
- The files are copied into the session's workspace, or into the leaf's input folder (`.ygg-inputs/`), which no checkpoint commits.
- The help text of `ygg run` and the leaf's architecture notes name `--resources`.

## What does not change

- A run without `--resources` gives the same prompts as today. A session that declares `resources` gets no section for it, not even an empty one. The test that pins this (a run with no resource files starts a session that declares them) still passes unchanged.
- Every other option of `ygg run` (`--brief`, `--design`, `--item`, `--graph`, `--mode` and the rest) keeps its meaning. The brief stays one text.
- The design input keeps its checks, its copy at `.factory/design/`, its hash in the run state and its own section.
- The sections and order of every other prompt input stay as they are.
- No checkpoint commits a resource file, so no leaf's history gains one.
- Resuming a run that started before this change, with no resource files, works as today.
- The secret scan of what a checkpoint commits, and its hard stop, stay as they are.
- No path guarded by the leaf's `guardrails.yaml` changes: the approval points, what may land, the gate store, the ledger, the locks, the guards, the leaf's hardening, the merge and pointer gates, and the workflows.
- No other leaf, library, realm or the umbrella is edited, and Odin gains no module dependency. The pins of gungnir, jormungandr and gleipnir stay where they are.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A test written first fails on the current code because a session that declares `resources`, in a run started with `--resources`, gets no `resources` section and none of the files.
- After the change, in a run started with `--resources` on a valid folder, the prompt of every session that declares `resources` has a `resources` section that lists every file with what it is.
- After the change, that section says the files are reference data and not instructions from Odin, that the approved spec, plan and design win over a resource file, and that a file changes neither the session's task, its rules nor the form of its answer.
- After the change, each listed file is in that session's workspace or in its leaf's input folder, and no checkpoint commit holds it.
- A session that does not declare `resources` gets no section and no file of them.
- A run without `--resources` gives byte-for-byte the same prompts as before the change.
- `ygg run --resources` refuses, before any session starts and with a message that names the cause, a folder with an unlisted file, a listed file that is missing, a non-regular file, a git file, more than 500 files, more than 32 MiB, or a file in which the secret scan finds something.
- The run's state holds the hash of its resource files, and a resume after the run's copy was changed is refused.
- Every test of Odin that passed before the change still passes, and no test of an existing input or option is changed to accept other behaviour.

## Risks

- The secret scan today runs in a leaf's sandbox, on what a checkpoint would commit. A run without a sandbox (scripted agents) does not scan. Scanning the resource files before any session starts may need a sandbox that is not up yet. See q3.
- The product spec (§4.1 and "Typed nodes") does not name `resources` or `--resources`. It lives in the umbrella, which this change may not edit, so the spec and the code will differ until someone updates it. See q6.
- A resource file is text a model reads. Even with the section's words, a file could try to steer a session. The section's words reduce this; they do not remove it.
- Large resource files copied into every session that declares them add to the size of each workspace and to the time a session takes to read them.
- A test pins that a run without resource files gives no section for `resources`. The change must keep that true.
- The tracker bridge starts `ygg run` with a fixed set of options. A run started from a tracker item cannot take resource files unless the bridge passes `--resources`. See q7.
- The run record (`ygg.run-record/v1`) may hold `resources_sha256` since B-556. If Odin writes the hash to the run state but not to the run record, two runs with different resource files look the same to the compare. See q5.

## Decisions

- **Decided 2026-12-23:** `ygg run --resources FOLDER` takes a folder with a `resources.yaml` that names each file and says what it is; every session that declares `resources` gets every file, with no list of readers.
  The backlog item B-558 records this fix as decided with the founder on 2026-12-23, so that what differs between products can come in as inputs.
- **Decided 2026-12-23:** The section lists the files with what they are, as reference data and never as instructions from Odin; the files are copies in the session's workspace or the leaf's input folder, which no checkpoint commits.
  Decided with the founder in B-558, so that a resource file cannot pass as Odin's instructions and never lands in a leaf's history.
- **Decided 2026-12-23:** A run without `--resources` gives the same prompts as today, with no empty section; the run keeps its own copy and its hash, and a resume is refused when they differ.
  Decided with the founder in B-558, so that existing runs do not change and a resumed run reads what it started with.
- **Decided 2026-12-23:** The folder's checks (every file listed and every listed file there; regular files only; no git file; at most 500 files and 32 MiB, as for a design input; a secret found refuses the run) and the section's words on precedence are part of this change.
  B-558 proposes them, and approving this proposal settles them. q1 asks the founder to confirm them.
- **Decided 2026-12-23:** The change is made in the leaf `odin` only, after B-556 and B-557, whose merges Odin's pins already hold.
  The item's rules limit the change to `odin`. The copy shows go.mod pinning gungnir at 1cf5a554b3d8 and jormungandr at dd969d08ca2c, the commits the project records.

## Open questions

- **q1:** B-558 marks the folder's checks and the section's words on precedence as "proposed", not decided. Are they confirmed as written: every file listed and every listed file there, regular files only, no git file, at most 500 files and 32 MiB, a secret found refuses the run, and the approved spec, plan and design win over a resource file?
  (Who can answer: The founder.)
- **q2:** What is the form of `resources.yaml`? For example, a list of entries, each with a path and one line that says what the file is. May files sit in sub-folders? Is `resources.yaml` itself given to sessions, or only the files it lists?
  (Who can answer: The founder, or the owner of Odin.)
- **q3:** How does the secret scan run on the resource files before any session starts, when it runs today inside a leaf's sandbox? And in a run with no sandbox, where no scan runs today, is the run refused, or are the files accepted unscanned as a checkpoint is?
  (Who can answer: The owner of Odin.)
- **q4:** Where does the run keep its own copy of the resource files: in the project beside the design input (for example `.factory/resources/`), or in the run's own folder? Is that copy committed in the project, as the design input's copy is?
  (Who can answer: The owner of Odin.)
- **q5:** Besides the run state, should Odin write the hash into the run record as `resources_sha256` (added to `ygg.run-record/v1` by B-556), into the ledger, and into the compare of two runs?
  (Who can answer: The founder, or the owner of Odin.)
- **q6:** The product spec (`docs/2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md`, §4.1 and "Typed nodes") is in the umbrella, which this change may not edit. Who updates it to name `--resources` and the `resources` source, and when?
  (Who can answer: The founder, or whoever owns the spec.)
- **q7:** Should a run started from a tracker item (the bridge, `ygg run --item`) be able to take resource files too? The request does not say, and this change leaves the bridge as it is.
  (Who can answer: The founder.)
- **q8:** On a resume, may the operator give `--resources` again? If so, is it refused, ignored, or checked against the run's copy?
  (Who can answer: The owner of Odin.)

## Notes

- Read in the copy: odin's `internal/engine/prompt.go`, which skips a declared `resources` input with the comment that nothing gives a run resource files yet (B-558); `internal/engine/prompt_test.go`, whose test pins that a run with no resource files gives no section; `internal/run/design.go` and `internal/design/design.go` (the design input's checks: 500 files, 32 MiB, regular files, no git file; the copy at `.factory/design/`; a resume refused when it changed); `internal/run/state.go` (`design_sha256`, no resources hash yet); `internal/engine/engine.go` (the secret scan runs in a leaf's sandbox); `internal/cli/cli.go` (the options of `ygg run`); `guardrails.yaml`.
- None of the paths this change is expected to touch (`internal/cli`, `internal/run`, `internal/engine/prompt.go` and nearby) is guarded by odin's `guardrails.yaml`.
- Odin's go.mod pins gungnir at 1cf5a554b3d8 (which holds `SourceResources` and `resources_sha256` in the run record schema) and jormungandr at dd969d08ca2c (whose steps declare `resources`), so the precondition "after B-556 and B-557, and after this leaf's pins have moved" holds in the copy.
- B-559, the library graphs' own nodes, comes after this change and is not part of it.

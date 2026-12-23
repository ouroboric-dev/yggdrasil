---
title: "Odin gets ygg backlog proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The accepted tracker adapters design (2026-12-22) puts each project's work items in the tracker the team already uses, behind one adapter program for each kind of tracker. Today Odin sees only a brief file. The umbrella's scripts turn one item of backlog.md into a brief, and `ygg` cannot read, file or change an item in any tracker. Gungnir now holds the item, the stage map, the adapter protocol (describe, get, list, add, update, delete, with an optional target), the tracker blocks of umbrella.yaml and factory.yaml, and the fixed credential variable YGG_TRACKER_TOKEN. Odin is pinned to that Gungnir. What is missing is the layer in `ygg` that ties a project to its tracker and lets a person work on its items. `ygg run --item` (B-528) and what agents find (B-532) both need this layer first.

## What changes

- A new command group `ygg backlog` with five commands, as design §5.5 gives them: `list [--stage <stage>]... [--json]`, `get <key> [--json]`, `add --title <title> [--body-file <file>]`, `update <key> [--title <title>] [--body-file <file>] [--state <state> | --stage <stage>] [--comment <text>]` and `delete <key> [--yes]`.
- Every `ygg backlog` command takes `--project <dir>` and `--config <factory.yaml>`, as other `ygg` commands do. A `--body-file` of `-` reads standard input.
- `ygg backlog list` shows every item that is not in the stage `done` or `dropped`. With one or more `--stage`, it shows the items of those stages only.
- `ygg backlog get` shows one item by its key, with its stage worked out from the project's stage map.
- `ygg backlog add` files a new item in the first state that the map lists for `triage`, and prints the key the tracker gave it.
- `ygg backlog update` changes what the person names: the title, the body, the state and a comment. `--state` takes the tracker's own word. `--stage` takes one of ours and sets the first state that the map lists for it. It sends no expected state, and the project's `moves` setting does not limit it.
- `ygg backlog delete` asks the person to confirm, and `--yes` skips the question. `ygg` never deletes an item on its own.
- `ygg` reads the project's `tracker` block from umbrella.yaml: its type, its map from state words to stages, and `moves`. A project with no `tracker` block is refused, and the message says so.
- `ygg` finds the operator's tracker in the `trackers` list of factory.yaml by the project's git remote `origin`, or by its folder when it has no `origin`. A project with a `tracker` block and no matching entry is refused, and the message shows the entry to add.
- `ygg` runs the entry's adapter program once for each request. Each request carries the entry's `scope` and `url` as its `target`.
- The adapter runs in a small environment. Of the operator's credentials it gets only the one that the entry's `token_env` names, and gets it under the fixed name YGG_TRACKER_TOKEN, so an adapter need not know the operator's name for it.
- `ygg backlog` refuses a factory.yaml that lies inside the project's folder, since a run could change it.
- `ygg` ends an adapter that runs longer than a fixed time, and says the adapter timed out.
- An error the adapter answers (not found, credential refused, rate limited, unreachable, unsupported, moved, unknown state, transition refused, invalid) is shown to the person by its kind, and the command fails. An answer that is missing or does not parse is a failure too.
- The pinned command tree in Odin's tests gains the five lines `backlog list`, `backlog get`, `backlog add`, `backlog update` and `backlog delete`, and `ygg help` lists them.
- Odin's architecture doc says what `ygg backlog` does and where the tracker config comes from.

## What does not change

- `ygg view board` and the local tracker of spec §10.4 (Odin's `internal/tracker`, built on Gungnir's `Tracker` and its `Board`) stay as they are. That board shows a run's own tasks and is not the backlog.
- `ygg run` and its subcommands do not change. `ygg run --item`, the updates at a run's moments and the item copy in the ledger are B-528, not this change.
- No agent and no sandbox ever gets a tracker credential. The credential never appears in a request, an answer, a log, a run folder or the project.
- The schemas of umbrella.yaml and factory.yaml, the item, the stage map and the protocol stay as Gungnir defines them at the pinned commit. Odin does not widen or relax them, and the Gungnir pin does not move.
- A project with no `tracker` block, and a factory.yaml with no `trackers` list, behave as today for every command other than `ygg backlog`.
- Every command and alias already in `ygg help` and in the pinned command tree stays, with the same flags.
- No path that Odin's guardrails.yaml guards changes: the gates, landing, the ledger, locks, the guardrail check, merge, pointer, leaf hardening and the workflows.
- Odin gains no new module dependency. It already depends on Gungnir.
- The umbrella's scripts (backlog-brief.py, ygg-backlog-run.sh, ygg-run-prs.sh) and backlog.md are not touched.

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- A test written first fails because `ygg backlog` does not exist, and passes after the change.
- With a fake adapter program and a project whose umbrella.yaml has a `tracker` block, `ygg backlog list`, `get`, `add`, `update` and `delete` each send the matching request and print the answer.
- `ygg backlog list` with no `--stage` leaves out the items in `done` and `dropped`, and `list --stage done` shows only those in `done`.
- `ygg backlog add` sends the first state the map lists for `triage`.
- `ygg backlog update <key> --stage ready` sends the first state the map lists for `ready`, with no expected state, also when `moves` is false.
- `ygg backlog update` refuses `--state` and `--stage` given together.
- `ygg backlog delete <key>` sends no request when the person does not confirm, and `delete <key> --yes` sends one with no question.
- Every request the adapter receives carries the entry's `scope` and `url` in `target`, and no request carries the credential.
- The adapter's environment holds YGG_TRACKER_TOKEN set to the value of the variable that `token_env` names. It holds neither that variable under its own name nor any other credential from the operator's environment.
- A factory.yaml inside the project's folder makes `ygg backlog` fail with a message that says why, before any adapter runs.
- A project with a `tracker` block and no matching `trackers` entry fails with a message that shows the entry to add.
- An entry matches the project by its `origin` remote, and a project with no `origin` is matched by its folder.
- An adapter that runs past the time limit is stopped, and the command fails saying it timed out.
- Each error kind an adapter answers is shown to the person by its kind, and the command exits with a failure.
- `ygg help` lists the five `backlog` commands, and the command-tree test passes with them in its data file.
- Odin's tests, lint and guardrail check pass, and no guarded path of Odin changed.

## Risks

- The command-tree test pins `ygg help`. Adding the group without adding its five lines to the data file fails that test, and so does a different spelling.
- Matching a project by `origin` may miss when the remote is written another way (ssh or https, with or without `.git`). Then a project the operator configured is refused.
- An environment that is too small may break a real adapter. For example, a beads adapter needs `bd` on its path. One that is too large may leak a credential the operator keeps in another variable.
- Odin's docs tests check its docs for certain names, so a new command that the docs do not describe may fail them.
- The backlog still says B-525, B-526 and B-533 are open, but Gungnir at Odin's pin already holds what they add. If someone later changes those Gungnir parts, Odin's calls may stop matching.
- Nothing outside the tests exercises `ygg backlog` with a real adapter yet, since Bifrost does not exist in this copy. Faults in the real protocol traffic may show up only later (B-529).

## Decisions

- **Decided 2026-12-23:** The change stays in the leaf engine/odin, with no Gungnir change split out first
  The item asks for a Gungnir change only if the schema needs one. Gungnir at Odin's pinned commit already has the `tracker` block of umbrella.yaml, the `trackers` list of factory.yaml, `target`, `update`, `delete` and YGG_TRACKER_TOKEN
- **Decided 2026-12-23:** The commands are the five of design §5.5 (`list`, `get`, `add`, `update`, `delete`) with the flags written there
  The item names these commands, and §5.5 of the accepted design decides them
- **Decided 2026-12-23:** The adapter gets the one credential under the fixed name YGG_TRACKER_TOKEN
  The item asks for one fixed variable name, so an adapter need not know the operator's name for it, and Gungnir exports that name
- **Decided 2026-12-23:** A `trackers` entry is tied to a project by its `origin` remote, or by its folder when there is none, and `ygg backlog` refuses a factory.yaml inside the project
  The item names both, taking them from design §5.4
- **Decided 2026-12-23:** `ygg backlog update` sends no expected state, and the project's `moves` does not limit it
  Design §5.5 decides this: `moves` limits only what `ygg` does on its own during a run

## Open questions

- **q1:** How long is the adapter's time limit? Design §5.2 proposes 60 seconds but does not decide it. Is 60 seconds right, and may factory.yaml change it?
  (Who can answer: The founder, or whoever owns the tracker adapters design)
- **q2:** How is a `trackers` entry's `project` compared with the `origin` URL? The design's example writes `github.com/acme/shop`, but a remote may be `git@github.com:acme/shop.git` or `https://github.com/acme/shop.git`. And when there is no `origin`, is the folder compared as an absolute path?
  (Who can answer: The founder)
- **q3:** What else is in the adapter's small environment besides YGG_TRACKER_TOKEN? For example PATH, HOME or a locale, which a program like `bd` may need.
  (Who can answer: The founder, with the author of the Bifrost adapters)
- **q4:** Design §5.4 proposes that `ygg` refuse an adapter whose `describe` names a tracker type other than the project's. The item does not name this. Should B-527 check it?
  (Who can answer: The founder)
- **q5:** Design §5.4 proposes that `list` leave out an item whose state the map does not name, and say how many it left out, while `get` refuses that item. The item does not say. Should `list` do this, or fail?
  (Who can answer: The founder)
- **q6:** What does `ygg backlog delete` without `--yes` do when nobody can answer, because standard input is not a terminal? Refuse, or wait for a line?
  (Who can answer: The founder)
- **q7:** Should `ygg backlog update` and `delete` honour what the adapter's `describe` says it can do, and refuse before sending a request, or send it and show the adapter's `unsupported` answer?
  (Who can answer: The founder)

## Notes

- The backlog lists B-525, B-526 and B-533 as open and B-537 as open, but Gungnir at engine/gungnir 45b0a0e (the commit Odin's go.mod pins) already has the item, the stage map, `target`, `update` and `delete`, the umbrella.yaml and factory.yaml tracker blocks, the conformance suite package `trackertest` and TrackerTokenEnv. Their Status lines may need updating. This change does not touch backlog.md.
- B-535's text says the command tree includes `backlog list|get|add|update|delete`, but Odin's `internal/cli/testdata/command-schema.txt` in this copy has no `backlog` lines. This change adds them.
- Design §6 lists changes to the spec (§2.2, §10.4, §15.1, §15.2). The spec is in the umbrella, outside this leaf, so this change does not make them.
- No Bifrost adapter is in this copy, so the change is tested with a fake adapter program only.

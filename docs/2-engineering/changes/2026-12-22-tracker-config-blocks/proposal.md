---
title: "A place for the tracker in umbrella.yaml and factory.yaml proposal"
status: draft
date: 2026-12-22
related: []
---

## Why

The accepted tracker adapters design (§5.4) puts a project's tracker settings in two files. The committed umbrella.yaml holds what the team shares: the tracker's type, the map from its state words to stages, and whether moves are on. The operator's private factory.yaml ties each project to its tracker program, scope, URL and credential. Today Gungnir's schemas for both files refuse any field they do not know, and neither knows these blocks. So B-527 (`ygg backlog` in Odin) cannot read them. This was found when B-527 was run. The adapter also reads its credential from one fixed variable, YGG_TRACKER_TOKEN. Today only the test package trackertest names it, so Odin would have to import a test package to use it.

## What changes

- umbrella.yaml accepts an optional `tracker` block with `type` (required), `stages` (required) and `moves` (false when left out).
- The `stages` of the `tracker` block is the stage map that Gungnir already defines (B-525), and it is held to the same check: no unknown stage, no stage with no states, no empty state, no state listed twice.
- umbrella.yaml refuses any other field inside the `tracker` block.
- factory.yaml accepts an optional `trackers` list, with one entry for each project.
- Each `trackers` entry has `project` (required), `kind` (required, and only `command` is allowed), `command` (required), and the optional `scope`, `url` and `token_env`.
- `token_env` holds the name of an environment variable, never the credential itself.
- factory.yaml refuses any other field in a `trackers` entry, and refuses two entries for the same project.
- The loaded umbrella and factory files give their readers, such as Odin, the tracker block and the trackers list.
- Gungnir's main package exports the fixed name YGG_TRACKER_TOKEN, the variable the adapter reads its credential from, and trackertest.TokenEnv takes its value from it.

## What does not change

- An umbrella.yaml with no `tracker` block loads exactly as it does today.
- A factory.yaml with no `trackers` list loads exactly as it does today, with the same checks and error messages.
- Both schemas still refuse every unknown field, at the top and inside the new blocks.
- The stage map's own schema (tracker-stages) and its check keep their current rules.
- trackertest.TokenEnv keeps its name and its value, YGG_TRACKER_TOKEN, so the conformance suite and adapters behave as before.
- The board view, Tracker.Board(), and the tracker item and protocol contracts do not change.
- No other leaf changes: Odin, Gleipnir and Jormungandr stay as they are. Reading the blocks, matching a project and running the adapter stay for B-527.
- No module dependency is added.

## Leaves

The leaves the change expects to touch:

- engine/gungnir

## Success criteria

- A test that loads an umbrella.yaml with a `tracker` block fails before the change, with the schema refusing the unknown field `tracker`.
- A test that loads a factory.yaml with a `trackers` list fails before the change, with the schema refusing the unknown field `trackers`.
- After the change, the umbrella.yaml of the design's sketch loads, and its tracker type, stage map and moves can be read.
- After the change, an umbrella.yaml `tracker` block that leaves out `moves` loads with moves off.
- An umbrella.yaml `tracker` block without `type` or without `stages` is refused.
- An umbrella.yaml `tracker` block with an unknown field is refused.
- An umbrella.yaml whose `stages` names an unknown stage, a stage with no states, or a state under two stages is refused.
- After the change, the factory.yaml of the design's sketch loads, and each entry's project, kind, command, scope, url and token_env can be read.
- A `trackers` entry without `project`, `kind` or `command` is refused.
- A `trackers` entry whose `kind` is not `command` is refused.
- A `trackers` entry with an unknown field is refused.
- A factory.yaml with two `trackers` entries for the same project is refused.
- Gungnir's main package exports a name whose value is YGG_TRACKER_TOKEN, and trackertest.TokenEnv equals it.
- Every test of the leaf that passed before the change still passes.

## Risks

- The leaf's guardrails.yaml guards `schema/**` (every contract and file format). This change must edit schema/umbrella.schema.json and schema/factory.schema.json, so the run stops there for a person to approve. That stop is expected and is not to be planned around.
- Odin reads both files through Gungnir. When Odin moves its Gungnir pin, a mistake in the new blocks would break every project's load, not only those with a tracker.
- The schema and the Go types can drift apart: a field in one and not the other, or a default for `moves` that differs.
- If the stage map check runs only in the schema, a state listed under two stages would pass, since JSON Schema cannot see across stages.
- A test that pins the full set of umbrella.yaml or factory.yaml fields, or a document that lists them, may need to follow.

## Decisions

- **Decided 2026-12-22:** The tracker settings go in two places: an optional `tracker` block in umbrella.yaml and an optional `trackers` list in factory.yaml, with the fields of design §5.4's sketch
  The request asks for the two blocks of the accepted design's sketch, so a committed file never says what runs or where a credential goes
- **Decided 2026-12-22:** `kind` allows only `command`, and `token_env` holds a variable's name, never its value
  The request says so
- **Decided 2026-12-22:** YGG_TRACKER_TOKEN is exported from Gungnir's main package and trackertest.TokenEnv uses it
  The request says so, so that Odin need not import the test package
- **Decided 2026-12-22:** Only the leaf engine/gungnir changes
  The request's rules limit the change to that leaf, and the item can be done there alone

## Open questions

- **q1:** Which values may `tracker.type` take: any non-empty word, or only a fixed list such as `github`? The request says only that it is required.
  (Who can answer: The owner of the tracker adapters design)
- **q2:** Should `token_env` be held to the form of an environment variable name (for example upper case letters, digits and underscores), and may it name YGG_TRACKER_TOKEN itself?
  (Who can answer: The owner of the tracker adapters design)
- **q3:** How are two entries judged to be for the same project: by exact text of `project`, or after normalising it (for example a trailing `.git`, a scheme, or letter case)? Design §5.4 matches a project by its `origin` URL or its folder, and that matching is B-527's.
  (Who can answer: The owner of the tracker adapters design, with the author of B-527)
- **q4:** Should `project`, `command`, `scope` and `url` be refused when empty, and should `url` be checked to be a URL?
  (Who can answer: The owner of the tracker adapters design)
- **q5:** May a `tracker` block appear in any umbrella.yaml, or only in one that sets `root` (the top of a project)?
  (Who can answer: The owner of the tracker adapters design)
- **q6:** What should the exported name of YGG_TRACKER_TOKEN be in Gungnir's main package? The request fixes its value, not its name.
  (Who can answer: The Gungnir maintainer)

## Notes

- Today the umbrella and factory file types and their loaders live in Gungnir's `schema` package, which already imports the main package, where the stage map and its check live. So the umbrella type can use the stage map without a new dependency.
- Design §5.4 marks several points as proposed and not decided: matching an entry by `origin`, refusing a factory.yaml inside the project, and the small environment. They belong to B-527 in Odin and are not part of this change.
- No test or file in the copy uses the fields `tracker`, `trackers` or `token_env` today.

---
title: "A place for the tracker in umbrella.yaml and factory.yaml tasks"
status: draft
date: 2026-12-22
related: ["delta.md", "proposal.md"]
---

## tracker-config-blocks-T001: Export TrackerTokenEnv from package gungnir and use it in trackertest

- **Acceptance criteria:**
  - [ ] gungnir.TrackerTokenEnv is an exported constant equal to "YGG_TRACKER_TOKEN".
  - [ ] trackertest.TokenEnv keeps its name and value and is declared as gungnir.TrackerTokenEnv.
  - [ ] The trackertest bullet of docs/architecture.md reads `YGG_TRACKER_TOKEN` (`TokenEnv`, which takes its value from `gungnir.TrackerTokenEnv`).
  - [ ] go test ./... and go vet ./... pass, the existing trackertest tests unchanged.
- **Named test:** tracker_protocol_test.go TestTrackerTokenEnv; trackertest/trackertest_test.go TestTokenEnvIsGungnirTrackerTokenEnv
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Give the main package the name of the variable that holds a tracker adapter's credential, so callers need not import the test package trackertest.

Write the tests first:

- In tracker_protocol_test.go (package gungnir), add TestTrackerTokenEnv: it asserts TrackerTokenEnv == "YGG_TRACKER_TOKEN". It fails to compile before the change because TrackerTokenEnv does not exist.
- In trackertest/trackertest_test.go (package trackertest, which already imports gungnir), add TestTokenEnvIsGungnirTrackerTokenEnv: it asserts TokenEnv == gungnir.TrackerTokenEnv.

Then:

- In tracker_protocol.go, beside TrackerProtocolVersion, add the exported constant TrackerTokenEnv = "YGG_TRACKER_TOKEN", with a doc comment: the environment variable the adapter reads its credential from. It holds a variable's name, not a credential; keep the `//nolint:gosec // a variable name, not a credential` comment that trackertest/types.go uses.
- In trackertest/types.go, change the constant to `const TokenEnv = gungnir.TrackerTokenEnv`. Keep its name, its doc comment and its value. trackertest/run.go keeps using TokenEnv unchanged.
- In docs/architecture.md, in the bullet that starts "- Holds the tracker adapter suite, package `trackertest`", change "`YGG_TRACKER_TOKEN` (`TokenEnv`)" to "`YGG_TRACKER_TOKEN` (`TokenEnv`, which takes its value from `gungnir.TrackerTokenEnv`)". Change nothing else in the page: docs_test.go looks for `YGG_TRACKER_TOKEN` and for the bullet order.

No other file changes. No environment variable is read anywhere by this change.

## tracker-config-blocks-T002: Accept and load an optional tracker block in umbrella.yaml

- **Acceptance criteria:**
  - [ ] An umbrella.yaml with owner: acme, visibility: private and a tracker block of type github, four stages and moves: false loads; Tracker.Type is "github", Tracker.Stages["ready"] is ["ygg:ready"], Tracker.Moves is false; with moves: true, Moves is true; without moves, Moves is false.
  - [ ] ParseUmbrella returns an error naming the file for a tracker block with no type, type "", no stages, an unknown field, an unknown stage, a stage with no states, an empty state, a state twice under one stage, and a state under two stages (the message says the state "open" is listed under both triage and ready).
  - [ ] Save of an Umbrella with Tracker set writes a tracker key, and LoadUmbrella of that folder gives back an equal Tracker; Save with Tracker nil writes exactly the bytes it writes today, with no tracker key.
  - [ ] An umbrella.yaml with no tracker block loads with Tracker nil, and schema/umbrella_test.go and schema/umbrella_realm_test.go pass unchanged.
- **Named test:** schema/umbrella_tracker_test.go TestParseUmbrellaTracker
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-config-blocks-T001

### What the plan says

Let a project's umbrella.yaml hold the tracker settings its team shares: the tracker's type, the map from its states to stages, and whether moves are on.

Write the tests first, in a new file schema/umbrella_tracker_test.go (package schema). TestParseUmbrellaTracker parses, with ParseUmbrella("umbrella.yaml", data), this file:

owner: acme
visibility: private
tracker:
  type: github
  stages: {triage: [open], ready: ["ygg:ready"], done: ["closed:completed"], dropped: ["closed:not_planned"]}
  moves: false

It must load with no error: Tracker.Type == "github", Tracker.Stages[gungnir.TrackerStage("ready")] == ["ygg:ready"], triage ["open"], done ["closed:completed"], dropped ["closed:not_planned"], Tracker.Moves == false. Before the change it fails with the schema refusing the unknown field tracker. Add subtests: the same file with moves: true gives Moves true; the file without the moves line gives Moves false; type: gitlab and type: acme-jira load (any non-empty word, not a list); a file with root: true and the block loads, and one without root loads too (no rule ties tracker to root). Add TestParseUmbrellaRefusesABadTracker, a table where each case returns a non-nil error that contains "umbrella.yaml": no type; type: ""; no stages; an unknown field (token_env: X, also command and url); an unknown stage (in-progress: [open]); ready: []; ready: [""]; ready: [a, a]; triage: [open] with ready: [open], whose error also contains `the state "open" is listed under both triage and ready`. Add TestUmbrellaTrackerRoundTrips: Save to t.TempDir() an Umbrella with Tracker set (moves true), LoadUmbrella the folder, and compare Tracker with reflect.DeepEqual; then Save an Umbrella with Tracker nil and assert the file has no "tracker" key and equals the bytes the same Umbrella gives today (encode it the way Save does, or compare with a literal of the expected file).

Then:

- schema/umbrella.schema.json: add one top-level property "tracker": {"type": "object", "additionalProperties": false, "required": ["type", "stages"], "properties": {"type": {"type": "string", "minLength": 1}, "stages": {"$ref": "tracker-stages.schema.json"}, "moves": {"type": "boolean", "default": false}}}. compile in schema/schema.go already adds every embedded schema as a resource, so the $ref resolves. Keep the $id, every other property and the top-level additionalProperties false. Do not change schema/tracker-stages.schema.json.
- schema/umbrella.go: add to Umbrella the field `` Tracker *UmbrellaTracker `yaml:"tracker,omitempty"` ``, after Children or after Libraries, with a comment. Add the type UmbrellaTracker with Type string `yaml:"type"`, Stages gungnir.TrackerStages `yaml:"stages"` and Moves bool `yaml:"moves,omitempty"`, each with a short comment (Moves: off unless the file says moves: true).
- In ParseUmbrella, after parseYAML succeeds and before the return, when u.Tracker != nil call u.Tracker.Stages.Check(); on an error return fmt.Errorf("%s: tracker.stages: %w", file, err). Keep every other check and message of ParseUmbrella as it is.
- Save needs no change: omitempty on the pointer leaves the nil case byte for byte as today; the test proves it.

No other file changes. go.mod gains no module. go test ./... and go vet ./... pass.

## tracker-config-blocks-T003: Accept and load an optional trackers list in factory.yaml

- **Acceptance criteria:**
  - [ ] A factory.yaml that loads today, with a trackers entry for github.com/acme/shop (kind command, command bifrost-github, scope acme/shop, url <https://api.github.com>, token_env ACME_GITHUB_TOKEN), loads, and Trackers[0] holds those six values; an entry with only project, kind and command loads with Scope, URL and TokenEnv "".
  - [ ] ParseFactory returns an error naming the file for an entry without project, kind or command; kind http, Command or ""; an unknown field (token, type); project, command, scope or url set to ""; token_env "", "1TOKEN", "ACME-TOKEN" or "ghp abc".
  - [ ] Two entries with project "github.com/acme/shop" are refused with an error naming the file and saying trackers: project "github.com/acme/shop" is listed twice; "github.com/acme/shop" with "github.com/acme/shop.git", and with "GitHub.com/acme/shop", both load.
  - [ ] token_env: ACME_GITHUB_TOKEN loads whether or not that variable is set, and no field or error holds its value; token_env: YGG_TRACKER_TOKEN loads; url: not-a-url loads.
  - [ ] A factory.yaml with no trackers list loads with Trackers nil, and every existing schema/factory*_test.go passes unchanged.
- **Named test:** schema/factory_trackers_test.go TestFactoryTrackers
- **Layer:** engine/gungnir
- **Size:** M
- **Depends on:** tracker-config-blocks-T001

### What the plan says

Let the operator's private factory.yaml tie each project to its tracker program, scope, URL and the name of the variable that holds the credential.

Write the tests first, in a new file schema/factory_trackers_test.go (package schema), with the helpers the other factory tests use (factoryHead and ad, as in schema/factory_run_name_test.go). TestFactoryTrackers parses factoryHead plus:

```yaml
trackers:
  - project: github.com/acme/shop
    kind: command
    command: bifrost-github
    scope: acme/shop
    url: https://api.github.com
    token_env: ACME_GITHUB_TOKEN
```

It loads with no error and Trackers[0] has Project "github.com/acme/shop", Kind "command", Command "bifrost-github", Scope "acme/shop", URL `"https://api.github.com"`, TokenEnv "ACME_GITHUB_TOKEN". Before the change it fails with the schema refusing the unknown field trackers. Subtests: an entry with only project, kind and command gives Scope, URL and TokenEnv ""; two entries keep the file's order; factoryHead alone gives Trackers nil; url: not-a-url loads; token_env: YGG_TRACKER_TOKEN loads; with t.Setenv("ACME_GITHUB_TOKEN", "made-up-value") and with the variable unset, the file loads and fmt.Sprintf("%+v", f) does not contain "made-up-value". Entries for "github.com/acme/shop" and "github.com/acme/shop.git" load; entries for "github.com/acme/shop" and "GitHub.com/acme/shop" load. Add TestFactoryRefusesABadTracker, a table where each case returns a non-nil error that contains "factory.yaml": no project; no kind; no command; kind: http; kind: Command; kind: ""; an unknown field token: x; an unknown field type: github; project: ""; command: ""; scope: ""; url: ""; token_env: ""; token_env: 1TOKEN; token_env: ACME-TOKEN; token_env: "ghp abc"; and two entries with project github.com/acme/shop, whose error also contains `trackers: project "github.com/acme/shop" is listed twice`.

Then:

- schema/factory.schema.json: add one top-level property "trackers": {"type": "array", "items": {"type": "object", "additionalProperties": false, "required": ["project", "kind", "command"], "properties": {"project": {"type": "string", "minLength": 1}, "kind": {"enum": ["command"]}, "command": {"type": "string", "minLength": 1}, "scope": {"type": "string", "minLength": 1}, "url": {"type": "string", "minLength": 1}, "token_env": {"type": "string", "pattern": "`^[A-Za-z_][A-Za-z0-9_]*$`"}}}}, with a description that token_env is the name of an environment variable, never the credential. Keep the $id, every other property and the top-level additionalProperties false.
- schema/factory.go: add to Factory the field `` Trackers []FactoryTracker `yaml:"trackers"` `` with a comment. Add the type FactoryTracker with the string fields Project `yaml:"project"`, Kind `yaml:"kind"`, Command `yaml:"command"`, Scope `yaml:"scope"`, URL `yaml:"url"` and TokenEnv `yaml:"token_env"`; TokenEnv's comment says it names the variable and never holds the credential.
- In ParseFactory, after decodeStrict, add a check (a method such as f.checkTrackers()) that refuses two entries whose Project is the same exact text, with no normalising: return fmt.Errorf("%s: trackers: project %q is listed twice", file, p). Keep every other check, its order and its message as it is.
- ParseFactory never reads the environment for token_env: no os.Getenv or os.LookupEnv for it.

No other file changes. go.mod gains no module. go test ./... and go vet ./... pass.

## tracker-config-blocks-T004: Describe the tracker block, the trackers list and TrackerTokenEnv in the architecture page

- **Acceptance criteria:**
  - [ ] docs/architecture.md has a Responsibilities bullet directly after the trackertest bullet that names `tracker`, `UmbrellaTracker`, `TrackerStages.Check`, `trackers`, `FactoryTracker`, `token_env` and `TrackerTokenEnv`.
  - [ ] The bullet says type is any non-empty word, moves is false when left out, kind is only `command`, entries are one per project by the exact text of `project`, and token_env names the variable, never its value.
  - [ ] TestTheArchitecturePageNamesTheTrackerAdapterSuite and TestArchitectureNamesTheTrackerTarget in docs_test.go pass unchanged.
- **Named test:** docs_test.go TestTheArchitecturePageNamesTheTrackerConfigBlocks
- **Layer:** engine/gungnir
- **Size:** S
- **Depends on:** tracker-config-blocks-T001, tracker-config-blocks-T002, tracker-config-blocks-T003

### What the plan says

Say in the architecture page where a project's tracker settings live.

Write the test first: in docs_test.go add TestTheArchitecturePageNamesTheTrackerConfigBlocks, in the style of TestTheArchitecturePageNamesTheTrackerAdapterSuite. It reads docs/architecture.md and asserts the page contains "`UmbrellaTracker`", "`FactoryTracker`", "`TrackerTokenEnv`", "`token_env`", "`moves`" and "`TrackerStages.Check`", and that the bullet that starts "- Holds the tracker adapter suite" is followed (after its last line) directly by a bullet that contains "`UmbrellaTracker`". It fails before the change because the page names none of these.

Then, in docs/architecture.md, §Responsibilities, add one bullet directly after the bullet that starts "- Holds the tracker adapter suite, package `trackertest`". It says: a project's umbrella.yaml may hold an optional `tracker` block (`UmbrellaTracker`: `type`, any non-empty word; `stages`, the stage map, checked with `TrackerStages.Check`; `moves`, false when left out); the operator's factory.yaml may hold an optional `trackers` list (`FactoryTracker`), one entry for each project by the exact text of `project`, with `kind` (only `command`), `command`, and the optional `scope`, `url` and `token_env`, the name of the environment variable that holds the credential, never its value; and `TrackerTokenEnv` is `YGG_TRACKER_TOKEN`. Wrap lines as the page does (about 120 characters).

Do not change the tracker item and protocol bullet or the trackertest bullet: docs_test.go looks for their text and their order. No other file changes.

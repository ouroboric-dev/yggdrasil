---
title: "Pi adapter follow-ups: Node floor, shared acceptance table, idle timeout tasks"
status: draft
date: 2026-12-20
related: ["proposal.md"]
---

## pi-adapter-follow-ups-T001: Test that the work image's Node meets pi's floor of 22.19

- **Acceptance criteria:**
  - [ ] nodeVersionBelow("v22.18.0", "22.19") is true; nodeVersionBelow("v22.19.0", "22.19") and nodeVersionBelow("v24.1.2", "22.19") are false; a text that is not a node version is an error.
  - [ ] The message of a failure names the pinned image: it contains the value of NodeImage and the floor.
  - [ ] The integration test builds the tools stage of the work image (Containerfile target 'tools'), runs /opt/ygg/bin/node --version in it, and passes at floor 22.19.
  - [ ] With the floor set above the image's version (for example 99.0), the integration test fails with the image's name in the message.
- **Named test:** engine/gleipnir/sandbox/nodefloor_test.go: TestNodeFloorMessageNamesThePinnedImage
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Work in engine/gleipnir/sandbox. Pi 1.10.0 needs Node 22.19 or later; nothing tests the Node of the pinned image (NodeImage in images.go, used as ARG NODE_IMAGE of assets/Containerfile, stage 'tools'). Add a test so a later older pin fails.

New file sandbox/nodefloor_test.go (no build tag, package sandbox). It holds: const piNodeFloor = "22.19" with a comment that the floor lives here until another adapter needs a Node version; func nodeVersionBelow(version, floor string) (bool, error), which reads 'v22.19.0' style output of node --version and a 'major.minor' floor and compares major then minor; func nodeFloorMessage(version, floor string) string, which returns a sentence that contains NodeImage, the version and the floor. Its test TestNodeFloorMessageNamesThePinnedImage is written first and tests both functions (the cases in the criteria, and that the message contains NodeImage).

New file sandbox/integration_node_test.go with the first line '//go:build sandbox' (as integration_images_test.go has). Test TestToolsStageNodeMeetsPisFloor: pull NodeImage and build the tools stage with the driver's own means (see Driver.Pull and Driver.build in images.go, and how integration_stack_test.go gets a Driver; use podman build --pull=never --target tools --build-arg NODE_IMAGE=`NodeImage` and the Containerfile text from the package, plus the other ARGs that images.go passes for the pinned CLI versions), run '/opt/ygg/bin/node --version' in the built image, and fail with nodeFloorMessage when nodeVersionBelow(version, piNodeFloor) is true. Remove the built image at the end (t.Cleanup). Skip with t.Skip when podman is not on PATH, as the other integration tests do. Change no other file: not the Containerfile, not NodeImage.

## pi-adapter-follow-ups-T002: Write pi's idle timeout into settings.json from the role's inactivity

- **Acceptance criteria:**
  - [ ] For a role with inactivity 30m the generated settings.json holds "httpIdleTimeoutMs":1800000, with compaction still off and retry enabled with maxRetries 3.
  - [ ] For a role with inactivity 2m the value is 300000 (never below DefaultInactivity).
  - [ ] For a role with no inactivity or inactivity 0 the settings text is exactly {"compaction":{"enabled":false},"retry":{"enabled":true,"maxRetries":3}}.
  - [ ] A golden file pins the whole command, settings included, for a role with inactivity 30m.
- **Named test:** engine/gleipnir/pi/golden_test.go: TestGoldenOutcomes/inactivity-30m
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Work in engine/gleipnir/pi. Pi gives up on a silent model request after httpIdleTimeoutMs (default 300000 ms, in settings.json) whatever the role's inactivity says. Write that setting from the role's inactivity.

In config.go, add the field HTTPIdleTimeoutMs int `json:"httpIdleTimeoutMs,omitempty"` to settingsFile (after Retry; the compaction and retry fields and their order stay). Change settingsJSON() to settingsJSON(inactivity time.Duration) (string, error): when inactivity > 0, set HTTPIdleTimeoutMs to the milliseconds of max(inactivity, DefaultInactivity); when inactivity is 0 leave the field out. Update the comment of settingsFile: say why the field is there. In driver.go, Driver.Command calls settingsJSON(a.cfg-based value): pass the role's own inactivity, that is *a.cfg.Inactivity when it is set and above 0, and 0 when Config.Inactivity is nil (the default guard keeps pi's own default, so the settings stay as today) or points to 0. Do not use Agent.inactivity() for this, because it returns DefaultInactivity for nil. In openrouter_test.go the call settingsJSON() becomes settingsJSON(0).

Tests, written first: in pi_test.go keep wantSettings for the default case and add a table test of Command for inactivity nil, 0, 2m and 30m with their exact settings text (1800000 for 30m, 300000 for 2m). In golden_test.go add a case 'inactivity-30m' next to 'inactivity' that builds the same task with agentWith(t, dur(30*time.Minute)) but with a fake that ends at once with the stream of a normal success (see how the 'success' case is made), and add its file testdata/golden/inactivity-30m.json (written by the test's own update mode, then read by a person: its YGG_PI_SETTINGS holds httpIdleTimeoutMs 1800000). TestEveryGoldenFileHasACase must still pass. No other golden file changes.

## pi-adapter-follow-ups-T003: Add the shared acceptance table and check the submit tracker against every row

- **Acceptance criteria:**
  - [ ] sandbox/testdata/submit/acceptance/table.json holds rows of name, contract, text and accepted, covering: a bare acceptance, an acceptance with a note, a newline inside the note, an opening parenthesis with no closing one, another contract's acceptance, and an unknown contract's error text.
  - [ ] The tracker test runs every row through NewTracker(contract), Call, Result with isError false, and passes when Last() is non-nil exactly where accepted is true.
  - [ ] Changing one row's accepted value makes the test fail and names that row.
  - [ ] The test fails when the table has no rows or a row has no name.
- **Named test:** engine/gleipnir/submit/acceptance_test.go: TestTrackerAnswersTheSharedAcceptanceTable
- **Layer:** engine/gleipnir
- **Size:** S
- **Depends on:** nothing

### What the plan says

Work in engine/gleipnir. The pi bridge (sandbox/assets/pi-bridge.js, isAcceptance) and submit.Tracker (submit/submit.go, isAcceptance) each decide what a submit acceptance is, and must agree. Add one table both are tested against. Neither rule changes.

New file sandbox/testdata/submit/acceptance/table.json: a JSON array of objects {"name": string, "contract": string, "text": string, "accepted": bool}. 'contract' is the session's contract; 'text' is the text of a submit tool result that is not an error. Rows (at least): 'bare' (contract ygg.review/v1, text 'accepted: the document is a valid ygg.review/v1', true); 'note' (the same text + ' (a note)', true); 'note-with-parentheses' (a note that itself holds a parenthesis pair, true); 'trailing-newline' (bare text + '\n', true: both sides trim); 'newline-in-note' (' (a note\nthe errors)', false); 'open-parenthesis' (bare text + ' (', false; and one with a note that never closes, false); 'text-after-note' (bare + ' (a note) and more', false); 'other-contract' (accepted text of ygg.plan/v1 under contract ygg.review/v1, false); 'unknown-contract' (contract ygg.nothing/v1, text the error line a server gives for an unknown contract, for example 'unknown contract ygg.nothing/v1', false). Keep every row's text to characters both rules treat the same: no U+FEFF, no U+0085 (a difference there is not fixed in this change; if you suspect one, say so in your final message). The existing files under sandbox/testdata/submit/parity are not touched.

New file submit/acceptance_test.go (package submit): TestTrackerAnswersTheSharedAcceptanceTable reads ../sandbox/testdata/submit/acceptance/table.json, fails when it holds no row or a row has no name, and for each row runs t.Run(name) with NewTracker(row.contract), Call('a', json {"output":{}}), Result('a', row.text, false), and compares Last() != nil with row.accepted. Write the test first with a row whose accepted value is wrong to see it fail for that row, then fix the row. Add a short comment that the table is also read by sandbox/pibridge_test.go. Change no other file.

## pi-adapter-follow-ups-T004: Check the pi bridge against the same acceptance table through the stub driver

- **Acceptance criteria:**
  - [ ] For every row of sandbox/testdata/submit/acceptance/table.json, the bridge run under the stub driver with that row's contract and a fake submit server that answers with that row's text returns terminate true exactly where accepted is true.
  - [ ] The fake server's answer is not an error result, so only the text decides.
  - [ ] A row the bridge answers differently from the table makes the test fail and names that row.
  - [ ] The existing pibridge_test.go tests still pass.
- **Named test:** engine/gleipnir/sandbox/pibridge_test.go: TestPiBridgeAnswersTheSharedAcceptanceTable
- **Layer:** engine/gleipnir
- **Size:** M
- **Depends on:** pi-adapter-follow-ups-T003

### What the plan says

Work in engine/gleipnir/sandbox. Run the bridge on the rows of testdata/submit/acceptance/table.json (created by the task before this one; fields name, contract, text, accepted). assets/pi-bridge.js does not change.

The bridge starts its server from the path in YGG_PI_SUBMIT_BIN (see piRunWith in pibridge_test.go). Add testdata/pi-stub/fake-submit.mjs (new): a node script that speaks the MCP lines the bridge sends over stdio, one JSON-RPC message per line, as the real server does (ygg-submit.mjs in assets shows the shapes): it answers 'initialize' with protocolVersion 2025-06-18, capabilities {tools:{}} and serverInfo; ignores notifications; answers 'tools/list' with one tool named 'submit' with inputSchema {type:'object'}; and answers 'tools/call' with {content:[{type:'text', text: process.env.YGG_FAKE_SUBMIT_TEXT}]} and no isError. It reads no other input. It needs no package.

In pibridge_test.go add TestPiBridgeAnswersTheSharedAcceptanceTable. It reads the table, fails when it is empty, and for each row runs t.Run(name): write a small shell wrapper like the one in piRun (exec node <path of testdata/pi-stub/fake-submit.mjs>) with YGG_FAKE_SUBMIT_TEXT set to row.text, which means piRun's environment needs the variable: add an optional way to pass extra environment to piRunWith (for example a variadic env ...string appended to cmd.Env) without changing the callers that exist. Run piRunWith(t, dir, row.contract, wrapper, pidfile, scenario) with one step piCall('ygg_submit', {output:{}}) and compare out.result(t,0).Terminate with row.accepted; also check IsError is false. Write the test first with the fake server missing, see it fail on that, then add the fake. Update the header comment of driver.mjs only if its usage text changes (it should not). Add one line to the comment of TestPiBridgeTerminatesByTheTrackersRule saying the table is the shared proof. Do not change assets/pi-bridge.js or submit/submit.go; if a row differs between the sides, remove that row from the table, keep the other test green, and say which row in the final message.

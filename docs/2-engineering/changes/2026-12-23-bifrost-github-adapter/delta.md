---
title: "bifrost-github: a tracker adapter for GitHub Issues delta"
status: draft
date: 2026-12-23
related: ["proposal.md"]
---

## Requirements

- **R1** (modified), in Bifrost architecture (docs/architecture.md) §Responsibilities
  - Will read: Task tracker adapters live in `trackers/`, and code that only they share in `trackers/internal/`. `bifrost-backlog`, in `trackers/backlog/`, adapts a `backlog.md` file in the operator's working copy (see §bifrost-backlog). `bifrost-beads`, in `trackers/beads/`, adapts a beads database through the operator's installed `bd` program (see §bifrost-beads). `bifrost-github`, in `trackers/github/`, adapts the issues of one GitHub repository through GitHub's REST API (see §bifrost-github).
  - Reads now: Task tracker adapters live in `trackers/`, and code that only they share in `trackers/internal/`. `bifrost-backlog`, in `trackers/backlog/`, adapts a `backlog.md` file in the operator's working copy (see §bifrost-backlog). `bifrost-beads`, in `trackers/beads/`, adapts a beads database through the operator's installed `bd` program (see §bifrost-beads).
- **R2** (added), in Bifrost architecture §bifrost-github (new section, after §bifrost-beads)
  - Will read: Bifrost has a program `bifrost-github`, built from `trackers/github/cmd/bifrost-github`. It speaks Gungnir's tracker adapter protocol version 1: it reads one JSON request (`gungnir.TrackerRequest`) on standard input, writes one JSON answer (`gungnir.TrackerAnswer`) on standard output, and exits. Errors are in the answer's `error` field with a Gungnir error kind, not in the exit code. It uses Gungnir's types and defines no protocol type or interface of its own.
- **R3** (added), in Bifrost architecture §bifrost-github
  - Will read: `describe` answers `tracker: "github"`, `versions: [1]`, `fields: ["url", "labels"]` (exactly these two optional fields), and `can` with `comment`, `edit`, `state`, `add` and `delete` all true. `describe` works with or without `mapped_states`.
- **R4** (added), in Bifrost architecture §bifrost-github
  - Will read: `describe` asks GitHub about the repository of `target.scope` and answers `public: "no"` when GitHub says the repository is private, `public: "yes"` when GitHub says it is not private, and `public: "unknown"` when GitHub's answer does not say. When asking fails, `describe` answers that error (for example `credential_refused` or `unreachable`), not `unknown`.
- **R5** (added), in Bifrost architecture §bifrost-github
  - Will read: `target.scope` names the repository as `owner/repo`, for example `acme/shop`. A request whose scope is missing or is not of the form `owner/repo` is refused with the error `invalid`. `target.url` names the GitHub API base, for example `https://api.github.com` or a GitHub Enterprise API address; when the request has no `target.url`, the adapter uses `https://api.github.com`.
- **R6** (added), in Bifrost architecture §bifrost-github
  - Will read: Every operation except `describe` needs `mapped_states`. A `get`, `list`, `add`, `update` or `delete` request without `mapped_states` (missing or empty) changes nothing and is refused with the error `invalid`, whose message says the adapter needs a `ygg` that sends `mapped_states` (B-575). The adapter never guesses which labels are states, and never reads every open issue as `open` because the field is missing.
- **R7** (added), in Bifrost architecture §bifrost-github
  - Will read: Which labels are states comes only from `mapped_states`. A label is a state label when its name is a word of `mapped_states`; the words `open`, `closed:completed` and `closed:not_planned` are never treated as labels. A label not in `mapped_states` is never a state, whatever its prefix: the adapter has no fixed prefix (such as `ygg:`) that makes a label a state. Example: with `mapped_states` `["open", "ygg:ready", "closed:completed"]`, an open issue with the labels `ygg:ready` and `bug` has state `ygg:ready`, and an open issue with only `ygg:active` and `bug` has state `open`.
- **R8** (added), in Bifrost architecture §bifrost-github
  - Will read: An issue's `state` is: for an open issue, its one state label, or `open` when it has no state label; for a closed issue, `closed:completed` when GitHub's state reason is `completed` (or none), and `closed:not_planned` when it is `not_planned`. An open issue with two or more state labels is invalid: `get` of it answers the error `invalid`, and `list` leaves it out and counts it in `left_out`. The adapter gives only these state words and never maps a state to a stage.
- **R9** (added), in Bifrost architecture §bifrost-github
  - Will read: An item's `key` is `owner/repo#<number>`, for example `acme/shop#12`. Its `ref` is the issue's GitHub node id (`node_id`). `url` is the issue's `html_url`. `labels` holds the issue's labels that are not state labels, and is left out when there are none. The adapter fills no `parent`, `depends_on`, `priority`, `type` or `approved`. A request `key` that is not of the form `owner/repo#<number>`, or that names another repository than `target.scope`, is refused with `invalid` (for example key `other/repo#3` with scope `acme/shop`).
- **R10** (added), in Bifrost architecture §bifrost-github
  - Will read: `get` answers the one issue of `key`. An issue that does not exist, and a key that is a pull request, answer `not_found`. An issue whose state is invalid (R8) answers `invalid`. The `body` it answers has the adapter's own markers (R14) removed.
- **R11** (added), in Bifrost architecture §bifrost-github
  - Will read: `list` answers every issue of the repository whose state is one of the request's `states`, read over every page GitHub gives, and leaves out pull requests. When any page cannot be read, `list` fails whole with that error and answers no items. `left_out` counts the issues it left out because their state is invalid. A list with no matching issue answers `items: []`.
- **R12** (added), in Bifrost architecture §bifrost-github
  - Will read: An `update` with `state` sets the state as follows, and adds or removes no label that is not a state label. A state label of `mapped_states`: reopen the issue when it is closed, remove its other state labels, add that label. `open`: reopen the issue when it is closed and remove its state labels. `closed:completed` or `closed:not_planned`: close the issue with state reason `completed` or `not_planned` and remove its state labels, so that a later reopen does not bring back an old label. Any other state is refused with `unknown_state`, which lists `open`, `closed:completed`, `closed:not_planned` and the label words of `mapped_states`. With `expected`, when the issue is no longer in that state, the adapter changes nothing and answers `moved` with `state` set to the issue's current state.
- **R13** (added), in Bifrost architecture §bifrost-github
  - Will read: An `update` with `title` or `body` edits the issue's title or body; a body written by `add` keeps the adapter's `add` marker. An `update` with `comment` and `id` writes a GitHub comment on the issue; the same `id` sent again edits that comment in place, so the issue holds one comment for that id.
- **R14** (added), in Bifrost architecture §bifrost-github
  - Will read: `add` keeps its request `id` as a hidden HTML comment marker in the issue body, and an `update` comment keeps its `id` as a hidden marker in the comment. The adapter finds an existing marker by listing the repository's issues, or the issue's comments, over every page; it never uses GitHub's search API. Only the adapter's own marker, in the place the adapter writes it, selects an issue or a comment: a marker-like text inside a caller's title, body or comment never selects another issue or comment. `get` and `list` return bodies without the adapter's own marker.
- **R15** (added), in Bifrost architecture §bifrost-github
  - Will read: `add` opens a new issue with the request's `title` and `body`, in the request's `state` as R12 sets it, and with the request's `labels`, and answers the new item. The same `id` sent again opens no second issue and answers the issue the first `add` made. `add` refuses a request label that is a word of `mapped_states` with `invalid`, and refuses a request with `parent` or `depends_on` with `unsupported`; in both cases it opens no issue.
- **R16** (added), in Bifrost architecture §bifrost-github
  - Will read: `delete` removes the issue of `key` when the token has admin rights on the repository; after it, `get` of that key answers `not_found`. When the token lacks those rights, `delete` removes nothing and answers `unsupported`.
- **R17** (added), in Bifrost architecture §bifrost-github
  - Will read: GitHub's answers map to error kinds: a refused or missing credential (401, or 403 that is not a rate limit) gives `credential_refused`; a rate limit (429, or 403 with `x-ratelimit-remaining: 0`) gives `rate_limited`; a host that cannot be reached gives `unreachable`; a missing issue gives `not_found`. A refused write that delete does not cover follows the conformance suite's expectation for the fault `write_refused`.
- **R18** (added), in Bifrost architecture §bifrost-github
  - Will read: The adapter reads its credential only from the environment variable `gungnir.TrackerTokenEnv` (`YGG_TRACKER_TOKEN`). It sends the credential only to the host of the API base of R5. It follows no redirect to another host and no pagination link (`Link` header) to another host, with or without the credential. The credential never appears in an answer, an error message, a log line on standard error, or a request to another host.
- **R19** (added), in Bifrost architecture §bifrost-github
  - Will read: The adapter runs on the operator's machine, never in a sandbox. The section says it has been tried only against a fake GitHub API in the tests, not against real GitHub, and that GitHub Enterprise is not tested. It says that a state is a label named in `mapped_states`, `open`, `closed:completed` or `closed:not_planned`; that scope is `owner/repo` and url the API base; and that `delete` needs a token with admin rights.
- **R20** (added), in Bifrost architecture §bifrost-github (tests)
  - Will read: `trackers/github` has a test that builds `bifrost-github` and runs Gungnir's conformance suite (`trackertest.Run`) against the program, with a fake GitHub API served by the test on a local address. No test uses real GitHub, a real repository or a real token; tokens in tests are made-up values. This test fails on the parent commit, where no `bifrost-github` program exists to build.
- **R21** (added), in Bifrost architecture §bifrost-github (tests)
  - Will read: In that conformance run no case is reported `failed`. A case the setup cannot provoke is reported `skipped`, never `passed`. The setup implements `trackertest.LabelSetup`, so the case `unmapped-label` runs and is reported `passed`, not skipped.
- **R22** (added), in Bifrost architecture §bifrost-github (tests)
  - Will read: Tests against the fake GitHub API show each of: an open issue with no state label has state `open`; `get` of an open issue with two state labels answers `invalid`, and `list` leaves it out with `left_out` 1; a label not in `mapped_states` is never the state; a request without `mapped_states` other than `describe` answers `invalid`; `list` returns issues from every page and no pull request; a key of another repository answers `invalid`; `describe` answers tracker `github` and versions `[1]`, and `public` `no`, `yes` or `unknown` as R4 says; `delete` without admin rights answers `unsupported`.
- **R23** (added), in Bifrost architecture §bifrost-github (tests)
  - Will read: Tests show the credential rules of R18: a fake API that redirects to another host, and one whose `Link` header points to another host, receive no request with the credential at that other host; and the made-up token appears in no answer, no error message and no line on standard error.
- **R24** (added), in Bifrost architecture §Depends on
  - Will read: Bifrost's `go.mod` requires `github.com/ouroboric-dev/gungnir` at `v0.0.0-20261223153558-2e407a6d3cb7`, with `go.sum` as `go mod tidy` writes it (no hand-written checksum). It adds no other module: its direct requirements stay only Gungnir.
- **R25** (added), in Bifrost architecture §bifrost-backlog and §bifrost-beads
  - Will read: After the Gungnir move of R24, `go test ./...` and `go vet ./...` in `integrations/bifrost` pass and report nothing, and the existing tests of `bifrost-backlog` and `bifrost-beads` pass under the newer conformance suite without being loosened. Their behaviour and program names do not change. No file under `.github/workflows/` changes.

## Leaves

The leaves the change touches:

- integrations/bifrost

## Notes

- Decisions applied: q1 (R6), q2 (R3), q3 (R19, R20), q4 (R7, R8, R12), q5 (R4), q6 (R3, R9, R15), q7 (R13, R14), q8 (R9), q9 (R5, R18), credential (R18, R23), gungnir (R24, R25), label-case (R21).
- Requiring mapped_states (R6) is the owner's decision q1; the protocol leaves the field optional, so this is a tightening in this adapter only, not a protocol change. Until B-575 lands in Odin, ygg backlog and ygg run get `invalid` from bifrost-github.
- R17's mapping of HTTP statuses to error kinds is not named by the proposal; it follows from the protocol's error kinds and the conformance suite's faults (rate_limited, credential_refused, write_refused, unreachable, transition_refused). The plan step should check each fault case against what the fake GitHub API can provoke; a fault it cannot provoke is skipped (R21).
- The pinned Gungnir version moves from v0.0.0-20261223101921-18d844deef89 to v0.0.0-20261223153558-2e407a6d3cb7 (gungnir leaf commit 2e407a6d3cb76015a93f7ccad910ebde4f293c6d), a pseudo-version allowed for github.com/ouroboric-dev/ modules until B-408.
- B-530 stays open after this change until a trial against real GitHub, which needs the operator's OK (decision q3).
- The architecture page names trackers/internal/ but it does not exist; this delta does not require creating it. Shared code may go there if the plan finds any.

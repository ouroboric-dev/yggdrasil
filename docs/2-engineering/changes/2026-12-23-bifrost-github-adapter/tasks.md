---
title: "bifrost-github: a tracker adapter for GitHub Issues tasks"
status: draft
date: 2026-12-23
related: ["delta.md", "proposal.md"]
---

## bifrost-github-adapter-T001: bifrost-github program with describe, the safe GitHub client and the newer Gungnir

- **Acceptance criteria:**
  - [ ] describe against the fake GitHub API answers tracker `github`, versions `[1],` fields `["url","labels"],` can with comment, edit, state, add and delete all true, with or without mapped_states.
  - [ ] describe answers public `no` for a private repository, `yes` for a public one, `unknown` when the repository JSON has no `private` field, and `credential_refused` (401) or `unreachable` (no server) when asking fails.
  - [ ] A request whose scope is missing or not `owner/repo` answers `invalid`; with no target.url the adapter uses `https://api.github.com`.
  - [ ] A redirect to another host is not followed: the other host receives no request, and the made-up token appears in no answer and no stderr line.
  - [ ] go.mod requires github.com/ouroboric-dev/gungnir v0.0.0-20261223153558-2e407a6d3cb7 with go.sum from `go mod tidy`, and go test ./... and go vet ./... pass for the whole module.
- **Named test:** trackers/github/describe_test.go: TestDescribe
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** nothing

### What the plan says

Build the program bifrost-github and its first operation, describe.

**Gungnir.** In `go.mod`, move the requirement of `github.com/ouroboric-dev/gungnir` from v0.0.0-20261223101921-18d844deef89 to v0.0.0-20261223153558-2e407a6d3cb7 and run `go mod tidy` so it writes `go.sum`. Write no checksum by hand. Add no other module. Then run `go test ./...` and `go vet ./...`: the existing tests of trackers/backlog and trackers/beads must still pass under the newer conformance suite without any change that loosens them (the new case `unmapped-label` is skipped for them, which is fine). If one fails and cannot be fixed without changing their behaviour or loosening a test, stop and report it.

**New files.**

- `trackers/github/cmd/bifrost-github/main.go` (new): like `trackers/beads/cmd/bifrost-beads/main.go`. `main` calls `run(stdin, stdout, stderr)`; `run` reads one JSON `gungnir.TrackerRequest` (at most 16 MiB, one object, nothing after it), calls `github.Handle(req, os.Getenv(gungnir.TrackerTokenEnv))`, writes the encoded `gungnir.TrackerAnswer` and a newline, and exits 0. A request that does not parse is said on stderr (one line, prefix ` bifrost-github: `) with exit 1. Errors of an operation are in the answer's `error`, never in the exit code. `main_test.go` (new) beside it tests `run`.
- `trackers/github/github.go` (new, package `github`): `Handle(req gungnir.TrackerRequest, token string) gungnir.TrackerAnswer` and `Encode`. The answer always has `version: 1` and the request's `op`. Use only Gungnir's types; define no protocol type or interface.
- `trackers/github/client.go` (new): the HTTP client.
- `trackers/github/internal/fakegithub/fakegithub.go` (new): a fake GitHub REST API on `httptest`, with exported methods to add repositories and issues and to set faults. Later tasks extend it.
- `trackers/github/describe_test.go` (new): `TestDescribe` and the credential tests.

**Target.** `target.scope` is `owner/repo`: exactly one `/`, both parts non-empty, made of letters, digits, `-`, `_` and `.`, at most 100 characters each. Missing or other: error `invalid`, message `scope must be owner/repo`. `target.url` is the API base, for example `https://api.github.com` or `https://ghe.example.com/api/v3`; a trailing `/` is dropped. When it is empty, use `https://api.github.com`. It must be an absolute `http` or `https` URL with a host, no user info, no query and no fragment; otherwise `invalid`.

**Client.** Each request goes to `<base><path>` with headers `Accept: application/vnd.github+json`, `X-GitHub-Api-Version: 2022-11-28` and, when the token is not empty, `Authorization: Bearer <token>`. Timeout 30 s per request; read at most 10 MiB of a response. Set `CheckRedirect` so that a redirect to another scheme or host than the base's is not followed (`http.ErrUseLastResponse`); a redirect on the same host is followed, at most 5. The adapter reads the token only from the variable `gungnir.TrackerTokenEnv` (`YGG_TRACKER_TOKEN`), passed in by `main`. The token never appears in an answer, an error message or a stderr line: error messages name the status code and at most 200 characters of GitHub's `message`, never the request headers.

**Error mapping** (function `kindOf(resp, err)` in client.go): network error, timeout, a redirect to another host or a 5xx: `unreachable`; 401: `credential_refused`; 429, or 403 with header `x-ratelimit-remaining: 0`: `rate_limited`; any other 403: `credential_refused`; 404 or 410: `not_found`; 422 or another 4xx: `invalid`.

**describe.** Answers `tracker: "github"`, `versions: [1]`, `fields: ["url","labels"]` and `can: {comment, edit, state, add, delete: true}`. It works with or without `mapped_states`. It calls `GET /repos/{owner}/{repo}`: `"private": true` gives `public: "no"`, `"private": false` gives `"yes"`, a JSON object without `private` gives `"unknown"`. When the call fails, describe answers that error kind (for example `credential_refused` or `unreachable`), not `unknown`.

Every other op answers `unsupported` for now (later tasks build them).

**Fake.** `fakegithub.New()` starts a server; `AddRepo(owner, repo string, private *bool)`; it serves `GET /repos/{owner}/{repo}` (`{"full_name":..., "private":..., "permissions":{"admin":...}}`), answers 401 `{"message":"Bad credentials"}` when the `Authorization` header is not `Bearer <the token set with SetToken>`, and can be set to answer a rate limit (403 with `x-ratelimit-remaining: 0`). It records every request it receives (method, path, headers) for tests.

**Tests** (written first; they fail now because the package does not exist and the pinned Gungnir lacks `MappedStates`): describe's fields and public answers against the fake; scope `acme`, `acme/shop/x` and empty give `invalid`; a bad url gives `invalid`; a fake whose `/repos/acme/shop` redirects (307) to a second `httptest` server: the second server receives no request, and the made-up token (for example `made-up-token-0000`) is in neither the answer nor stderr of `run`.

## bifrost-github-adapter-T002: get answers one issue with its state from mapped_states

- **Acceptance criteria:**
  - [ ] With mapped_states `["open","ygg:ready","closed:completed"],` get of an open issue labelled `ygg:ready` and `bug` answers state `ygg:ready` and labels `["bug"];` an open issue with only `ygg:active` and `bug` answers state `open` and labels `["ygg:active","bug"].`
  - [ ] get of an open issue with two state labels answers `invalid`; get of a closed issue answers `closed:completed` (reason completed or none) or `closed:not_planned`.
  - [ ] get without mapped_states (missing or empty) answers `invalid` with a message naming B-575 and sends no request to GitHub.
  - [ ] get of a missing issue or of a pull request answers `not_found`; a key `other/repo#3` with scope `acme/shop`, or a key not of the form `owner/repo#<number>`, answers `invalid`.
  - [ ] The answered item has key `acme/shop#12`, ref the issue's node_id, url its html_url, and a body without the adapter's last-line marker.
- **Named test:** trackers/github/get_test.go: TestGet
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-github-adapter-T001

### What the plan says

Build `get` in package `github` (`trackers/github/github.go`, function `Handle`), in a new file `trackers/github/issue.go`, with the fake in `trackers/github/internal/fakegithub/fakegithub.go` extended. Today `Handle` answers `unsupported` for every op but describe.

**mapped_states is required.** Every op except describe (get, list, add, update, delete) checks first that `req.MappedStates` is not missing or empty. If it is, the adapter sends no request to GitHub, changes nothing and answers error `invalid` with the message `bifrost-github needs mapped_states: use a ygg that sends them (B-575)`. Put this check in `Handle` so every later op has it.

**State words.** The words `open`, `closed:completed` and `closed:not_planned` are never labels. A label is a state label exactly when its name is a word of `mapped_states` other than those three. No prefix (such as `ygg:`) makes a label a state. Function `stateOf(issue, mapped) (string, error)`: an open issue's state is its one state label, or `open` when it has none; two or more state labels: an invalid-state error. A closed issue is `closed:not_planned` when `state_reason` is `not_planned`, else `closed:completed`. The adapter never maps a state to a stage.

**Key.** A request key is `owner/repo#<number>` with number a positive integer of at most 10 digits. A key of another form, or whose `owner/repo` differs from `target.scope` (compare case-insensitively), answers `invalid` (example: key `other/repo#3` with scope `acme/shop`).

**get.** Calls `GET /repos/{owner}/{repo}/issues/{number}`. 404 or 410: `not_found`. An issue whose JSON has a `pull_request` field is a pull request: `not_found`. Invalid state: `invalid` with a message naming the state labels. Other errors map as in `kindOf` of `client.go`. The item (`gungnir.TrackerWireItem`): `key` `owner/repo#<number>` (scope as the request gives it), `ref` the issue's `node_id`, `title`, `body` (null is ""), `state`, `url` the `html_url`, `labels` the label names that are not state labels in GitHub's order, left out when none. No `parent`, `depends_on`, `priority`, `type` or `approved`.

**Marker removal** (function `stripMarker(body string) string`, used by get and list): when the body's last line matches `^<!-- ygg-add-id=[0-9a-f]* -->$`, remove that line and the `\n\n` before it (or the whole body when the marker is all of it). Nothing else is removed: a marker-like line elsewhere in the body stays.

**Fake.** Add issues (number, node_id, title, body, state, state_reason, labels, html_url, pull_request flag) to a repository and serve `GET /repos/{o}/{r}/issues/{n}` (404 `{"message":"Not Found"}` for none).

**Tests** (`trackers/github/get_test.go`, new, written first): every case of the criteria, with the example mapped_states `["open","ygg:ready","closed:completed"];` a request without mapped_states sends nothing to the fake (check its recorded requests).

## bifrost-github-adapter-T003: list answers every matching issue over every page

- **Acceptance criteria:**
  - [ ] list with states `["open"]` over a fake that serves three pages answers the open issues of every page and no pull request.
  - [ ] An open issue with two state labels is left out and counted: left_out 1.
  - [ ] A list with no matching issue answers `items: []`.
  - [ ] When a page fails (for example 500 on page 2), or a `Link` next URL points to another host, list answers an error and no items, and the other host receives no request.
  - [ ] list without mapped_states answers `invalid`.
- **Named test:** trackers/github/list_test.go: TestList
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-github-adapter-T002

### What the plan says

Build `list` in package `github` (`trackers/github/github.go`, `Handle`; `trackers/github/issue.go` holds `stateOf` and `stripMarker` from get). Today list answers `unsupported`. The check that `mapped_states` is present is already in `Handle`.

**Paging.** Add to `trackers/github/client.go` a function `getAll(path string)` that reads every page: first `GET <base>/repos/{owner}/{repo}/issues?state=all&per_page=100`, then each URL of the `Link` header's `rel="next"` entry until there is none. A next URL whose scheme or host differs from the API base's is not requested, with or without the credential: list fails with `unreachable` and the message `the next page is on another host`. At most 1000 pages; more fails with `invalid`. When any page fails, the whole list fails with that page's error kind (see `kindOf`) and answers no items. Comments of later tasks use `getAll` too.

**list.** Leaves out every entry with a `pull_request` field. For each issue, `stateOf`: an invalid state (two or more state labels) is left out and counted in `left_out`; else the issue is in the answer when its state is one of `req.States`. Items are built as get builds them (key, ref, title, body with `stripMarker`, state, url, labels). No match answers `items: []` (an empty, non-nil slice). `left_out` counts only the invalid issues of any state.

**Fake.** Serve `GET /repos/{o}/{r}/issues` with `state` and `per_page` (default 30, max 100) and `page`, issues and pull requests together, newest first, with a GitHub-style `Link` header (`<url>; rel="next"`). Add knobs to fail a given page with 500, and to write a next link to another base URL.

**Tests** (`trackers/github/list_test.go`, new, written first): 250 issues with per_page 100 give three pages, and all open ones come back; a pull request is never an item; left_out 1 for one doubly-labelled issue; empty result is `[]` in the JSON; a failing second page gives an error and no items; a next link to a second `httptest` server gives an error and that server sees no request.

## bifrost-github-adapter-T004: update sets an issue's state by label, reopen or close

- **Acceptance criteria:**
  - [ ] update with state `ygg:ready` on a closed issue labelled `ygg:active` and `bug` reopens it and leaves labels `bug` and `ygg:ready` only.
  - [ ] update with state `open` reopens and removes state labels; `closed:completed` / `closed:not_planned` close with that state_reason and remove state labels; `bug` is kept in every case.
  - [ ] update with state `ygg:nope` (not in mapped_states) answers `unknown_state` with states listing open, closed:completed, closed:not_planned and the label words of mapped_states, and changes nothing.
  - [ ] update with expected `ygg:ready` on an issue now in `open` changes nothing and answers `moved` with state `open`.
- **Named test:** trackers/github/update_test.go: TestUpdateState
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-github-adapter-T002

### What the plan says

Build the state part of `update` in package `github` (`trackers/github/github.go`, `Handle`; new file `trackers/github/update.go`). Today update answers `unsupported`. Use `stateOf` and the key check of `trackers/github/issue.go`. An update answers only `version` and `op`, or an error.

**Words.** `open`, `closed:completed` and `closed:not_planned` are never labels; every other word of `mapped_states` is a state label. A requested state that is none of these answers `unknown_state`, changes nothing, and lists in `error.states`: `open`, `closed:completed`, `closed:not_planned`, then the label words of mapped_states in their order.

**Flow.** `GET /repos/{owner}/{repo}/issues/{number}` (a pull request or 404: `not_found`). With `expected`: compute the current state; when it differs from `expected` (or is invalid), change nothing and answer `moved` with `error.state` the current state (for an invalid state, answer `invalid`). Then one `PATCH /repos/{owner}/{repo}/issues/{number}` with:

- a state label L: `state: "open"` when the issue is closed, `labels`: the issue's labels that are not state labels, plus L.
- `open`: `state: "open"` when closed, `labels`: the labels that are not state labels.
- `closed:completed` / `closed:not_planned`: `state: "closed"`, `state_reason: "completed"` / `"not_planned"`, `labels`: the labels that are not state labels.

Send `labels` in the PATCH only when it differs from the issue's labels. Never add or remove a label that is not a state label. An update without state, title, body or comment answers nothing changed (no PATCH). Errors of GitHub map with `kindOf` of `client.go`; a 403 refusal of the write answers `credential_refused`.

**Fake.** Serve `PATCH /repos/{o}/{r}/issues/{n}` with `title`, `body`, `state`, `state_reason`, `labels` (labels replace the set; closing without a reason gives `completed`; reopening sets `state_reason` `reopened`). Add a knob that refuses writes (POST, PATCH, DELETE) with 403 `{"message":"Resource not accessible by integration"}`.

**Tests** (`trackers/github/update_test.go`, new, written first), with mapped_states `["open","ygg:ready","ygg:active","closed:completed","closed:not_planned"]:` each criterion, and that a refused write answers an error.

## bifrost-github-adapter-T005: update edits title and body and writes one comment per id

- **Acceptance criteria:**
  - [ ] update with title and body changes the issue's title and body; a body that ends with the add marker `<!-- ygg-add-id=<hex> -->` keeps that marker as its last line after the edit.
  - [ ] update with comment `first` and id `c1` writes one GitHub comment whose last line is `<!-- ygg-comment-id=6331 -->`; the same id with comment `second` edits that comment, and the issue holds one comment for c1.
  - [ ] A comment by another update whose text contains `<!-- ygg-comment-id=6331 -->` inside its text (not its last line) is never selected for id c1.
  - [ ] update with comment but no id answers `invalid` and writes nothing.
- **Named test:** trackers/github/update_test.go: TestUpdateEditAndComment
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-github-adapter-T004

### What the plan says

Extend `update` in `trackers/github/update.go` (package `github`) with `title`, `body` and `comment`. State changes already work there. A request may hold any of them together; apply title, body and state in the one `PATCH /repos/{owner}/{repo}/issues/{number}`, then the comment.

**Markers.** Add to `trackers/github/issue.go`: `addMarker(id)` is `<!-- ygg-add-id=` + lower-case hex of the id bytes + ` --> `; `commentMarker(id)` is `<!-- ygg-comment-id=` + hex + ` --> `. A marker counts only as the last line of a body; a body the adapter writes is `text + "\n\n" + marker`, or the marker alone when the text is empty.

**Title and body.** `title` replaces the title. `body` (a pointer: "" is an empty body) replaces the body: when the issue's current last line is an add marker, the new body is the request body plus that same marker; when it has none, the new body is the request body plus the empty marker `<!-- ygg-add-id= -->`, so that a marker-like last line of the caller's text can never select the issue. An empty title (when given) answers `invalid`.

**Comment.** A comment needs `id` (empty: `invalid`, nothing written). Read every comment of the issue with `getAll` of `client.go`: `GET /repos/{owner}/{repo}/issues/{number}/comments?per_page=100`, every page, never the search API. The comment of this id is the one whose body's last line is exactly `commentMarker(id)`. If there is one, `PATCH /repos/{owner}/{repo}/issues/comments/{comment_id}` with `body: comment + "\n\n" + marker` (skip the PATCH when it is already that). Otherwise `POST /repos/{owner}/{repo}/issues/{number}/comments` with that body. A marker-like text inside the caller's comment is never the last line, so it never selects another comment.

**Fake.** Serve issue comments: list with paging and `Link`, create, and `PATCH /repos/{o}/{r}/issues/comments/{id}`; expose an issue's comments for tests.

**Tests** (`trackers/github/update_test.go`: `TestUpdateEditAndComment`, written first): each criterion; a comment found on the second page of comments is edited, not duplicated.

## bifrost-github-adapter-T006: add opens one issue per id with labels and state

- **Acceptance criteria:**
  - [ ] add with id `a1`, title, body, labels `["bug"]` and state `ygg:ready` opens one issue labelled `bug` and `ygg:ready`, whose body's last line is `<!-- ygg-add-id=6131 -->`, and answers the item with state `ygg:ready`, labels `["bug"]` and a body without the marker.
  - [ ] The same add sent again opens no second issue and answers the issue the first add made, even when it is on a later page or closed.
  - [ ] add with state `closed:not_planned` answers an item with that state; add with a body containing `<!-- ygg-add-id=6131 -->` in its text for another id opens a new issue.
  - [ ] add with a label that is a word of mapped_states answers `invalid`; add with parent or depends_on answers `unsupported`; neither opens an issue.
- **Named test:** trackers/github/add_test.go: TestAdd
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-github-adapter-T005

### What the plan says

Build `add` in package `github` (`trackers/github/github.go`, `Handle`; new file `trackers/github/add.go`). Today add answers `unsupported`. Use `addMarker`, `stripMarker`, `stateOf` of `trackers/github/issue.go` and `getAll` of `client.go`.

**Checks, before any write.** `id` and `title` are required: missing gives `invalid`. A request with `parent` or any `depends_on` answers `unsupported` with a message that bifrost-github does not set them. A request label that is a word of `mapped_states` answers `invalid`. A `state` that is not `open`, `closed:completed`, `closed:not_planned` or a label word of mapped_states answers `unknown_state` as update does. An empty state means `open`.

**Once per id.** Read every issue with `getAll` of `GET /repos/{owner}/{repo}/issues?state=all&per_page=100` (every page, never the search API), pull requests left out. The issue of this id is the one whose body's last line is exactly `addMarker(id)`. When it exists, answer it as get does and write nothing.

**Open.** `POST /repos/{owner}/{repo}/issues` with `title`, `body`: request body + `"\n\n"` + `addMarker(id)` (the marker alone when the body is empty), and `labels`: the request's labels plus the state label when the state is one. Then, for `closed:completed` / `closed:not_planned`, `PATCH` the issue with `state: "closed"` and the matching `state_reason`. Answer the new item as get builds it (key `owner/repo#<number>`, ref `node_id`, url `html_url`, labels without state labels, body without the marker).

**Fake.** Serve `POST /repos/{o}/{r}/issues` (201, new number and node_id, html_url `<base>/{o}/{r}/issues/{n}`); writes refused by the write knob.

**Tests** (`trackers/github/add_test.go`, new, written first): each criterion, with mapped_states `["open","ygg:ready","closed:completed","closed:not_planned"];` the repeated add finds its issue on page 2 of 150 issues.

## bifrost-github-adapter-T007: delete with admin rights, and Gungnir's conformance suite against the program

- **Acceptance criteria:**
  - [ ] delete with a token that has admin rights removes the issue, and get of that key then answers `not_found`.
  - [ ] delete when permissions.admin is false removes nothing and answers `unsupported`.
  - [ ] TestConformance builds bifrost-github, runs trackertest.Run against it with the fake GitHub API on 127.0.0.1 and a made-up token, and no case is `failed`.
  - [ ] In that run `unmapped-label` is `passed`, and `errors/transition_refused` is `skipped`, not passed.
- **Named test:** trackers/github/conformance_test.go: TestConformance
- **Layer:** integrations/bifrost
- **Size:** M
- **Depends on:** bifrost-github-adapter-T003, bifrost-github-adapter-T006

### What the plan says

Build `delete` in package `github` (`trackers/github/github.go`, `Handle`; new file `trackers/github/delete.go`) and the conformance test. Today delete answers `unsupported` always.

**delete.** Check the key as get does. `GET /repos/{owner}/{repo}`: when `permissions.admin` is not true, remove nothing and answer `unsupported` with the message `deleting an issue needs a token with admin rights on the repository`. Then `GET /repos/{owner}/{repo}/issues/{number}` (404, 410 or a pull request: `not_found`) for its `node_id`, and `POST` GraphQL `{"query":"mutation($id:ID!){deleteIssue(input:{issueId:$id}){clientMutationId}}","variables":{"id":"<node_id>"}}` to the GraphQL address on the same host: when the API base path ends in `/api/v3`, replace that with `/api/graphql`; otherwise `<base>/graphql`. A GraphQL answer with `errors` answers `unsupported` when an error's `type` is `FORBIDDEN`, else `invalid`. Answer only `version` and `op`.

**Fake** (`trackers/github/internal/fakegithub`): serve `POST /graphql` for deleteIssue (only when the repository's admin flag is true; else `{"errors":[{"type":"FORBIDDEN","message":"..."}]}`); a deleted issue answers 410 to GET and is gone from lists. Add `Label(key, word)` to put a label on an issue.

**Conformance** (`trackers/github/conformance_test.go`, new, written first): like `trackers/beads/conformance_test.go`. The test builds `./cmd/bifrost-github` into `t.TempDir()` with `go build` and calls `trackertest.Run` with `Config{Program, Env: nothing but what the program needs, Setup}`; it fails on any case reported `failed`, and asserts that `unmapped-label` is `passed`. The setup type implements `trackertest.Setup` and `trackertest.LabelSetup`, over a new fake for each Seed:

- Seed: repository `acme/shop`, admin true; stages map to states triage `open`, ready `ygg:ready`, active `ygg:active`, review `ygg:review`, done `closed:completed`, dropped `closed:not_planned` (label states as labels, closed ones closed with the reason). ManyPages adds 120 issues in the first item's state (per_page 100 is served by the fake with paging). Keys `acme/shop#<n>`, Missing `acme/shop#9999`, Target `{Scope: "acme/shop", URL: <fake URL>}`, Token a made-up value such as `made-up-github-token-0000`.
- Inspect: the issue's state (as stateOf with the setup's words), title, body without the last-line add marker, and comments oldest first without their last-line comment marker; a deleted or unknown key is an error.
- Fault: `rate_limited`: the fake answers 403 with `x-ratelimit-remaining: 0`; `credential_refused`: plan Token `wrong-made-up-token`, which the fake answers with 401; `write_refused`: the fake refuses writes with 403; `unreachable`: plan Target URL of a closed listener on 127.0.0.1; `transition_refused`: `trackertest.ErrUnsupported`. Faults hold until Cleanup.
- Label: puts the word on the issue as a label (it is not in mapped_states). Cleanup closes the fakes.

No test uses real GitHub, a real repository or a real token.

Also add `TestDelete` in `trackers/github/delete_test.go` (new) for the first two criteria.

## bifrost-github-adapter-T008: Architecture page names bifrost-github and its rules

- **Acceptance criteria:**
  - [ ] docs/architecture.md §Responsibilities names `bifrost-github`, in `trackers/github/`, adapting the issues of one GitHub repository through GitHub's REST API.
  - [ ] A section `## bifrost-github` follows `## bifrost-beads` and says what a state is, that scope is owner/repo and url the API base, that delete needs a token with admin rights, that it runs on the operator's machine never in a sandbox, and that it was tried only against a fake GitHub API and GitHub Enterprise is not tested.
  - [ ] go test ./... passes, including the existing TestArchitectureDocs of trackers/beads and the new docs test.
- **Named test:** trackers/github/docs_test.go: TestArchitectureDocs
- **Layer:** integrations/bifrost
- **Size:** S
- **Depends on:** bifrost-github-adapter-T007

### What the plan says

Document bifrost-github in `docs/architecture.md`. Keep its front matter (`title`, `status`, `date`); set `date` to 2026-12-23.

**§Responsibilities.** After the sentence on `bifrost-beads`, add: `` `bifrost-github`, in `trackers/github/`, adapts the issues of one GitHub repository through GitHub's REST API (see §bifrost-github). ``

**New section `## bifrost-github`,** after `## bifrost-beads` and before `## Source`. It says, in short sentences:

- It speaks Gungnir's tracker adapter protocol version 1, built from `trackers/github/cmd/bifrost-github`, with `tracker.type: github`.
- `scope` is the repository as `owner/repo` (example `acme/shop`); `url` is the API base (example `https://api.github.com`, the default when none is given).
- A state is a label named in `mapped_states`, or `open`, `closed:completed` or `closed:not_planned`. A label not in `mapped_states` is never a state; an open issue with two state labels is invalid and `list` leaves it out. Every request but describe needs `mapped_states` (B-575).
- key is `owner/repo#<number>`, ref the issue's node id; it fills `url` and `labels`.
- `delete` needs a token with admin rights; without them it answers `unsupported`. Deleting cannot be undone.
- The token comes only from `YGG_TRACKER_TOKEN` and goes only to the API base's host.
- It runs on the operator's machine, never in a sandbox.
- It has been tried only against a fake GitHub API in the tests, not against real GitHub; GitHub Enterprise is not tested.

Do not change the existing sections' words except the Responsibilities sentence above. Do not write `tested with` (the beads docs test forbids it).

**Test** (`trackers/github/docs_test.go`, new, written first, package `github`): reads `../../docs/architecture.md`, checks that `## bifrost-github` comes after `## bifrost-beads`, that §Responsibilities holds `trackers/github/`, and that the section holds `tracker.type: github`, `owner/repo`, `mapped_states`, `closed:not_planned`, `admin rights`, `never in a sandbox`, `fake GitHub API` and `GitHub Enterprise is not tested`.

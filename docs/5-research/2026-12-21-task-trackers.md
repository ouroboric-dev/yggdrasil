---
title: "Research: letting each operator and project choose its task tracker"
status: draft
date: 2026-12-21
related: [2026-12-21-robin-comparison.md, curation.md, research-task-triage-and-decomposition.md, ../1-product/charter.md, ../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md, ../2-engineering/changes/2026-12-19-backlog-run-flow/proposal.md]
style: research
---

# Research brief: a flexible task tracker

Prepared 2026-12-21. The question was how the factory lets one operator use Jira, another GitHub Issues, and others Linear,
beads or a plain file, without depending on any of them.

**Answer [ANALYSIS]:** keep the tracker at the edge. The factory **reads one item, freezes a copy of it in the run, and
reports back at a few points**. It never mirrors a tracker and never takes over a team's board. That needs a small Go
interface with built-in adapters for a **file** and **GitHub**, and one adapter that calls **an external command**, so that
beads or an in-house tracker needs no change to Odin. The claim on an item lives in git and not in the tracker, because
most trackers have no safe way to claim. The spec's rule that "Odin MUST be the only writer" must change: it does not
survive a team that already works in Jira.

## How to read the evidence labels

- **[MEASURED]**: run on 2026-12-21, under the conditions given.
- **[READ]**: read in source code or in the owner's own documentation on 2026-12-21. Our code was read at each repo's `main`.
- **[REPORTED]**: an issue in the project's own tracker, not reproduced here.
- **[ANALYSIS]**: reasoning from the above.
- **[UNVERIFIED]**: not confirmed; do not rely on it.

## 1. What we have

### Two different things are called tracking

- **Intake:** a source of work that the factory reads. "Which item do I build, and what does it say?"
- **Projection:** the factory's own state, written outward for people. "Where is that work now?"

The spec has one interface for both, and only projection was built in Odin.

| | Built **[READ]** | Specified, not built |
| --- | --- | --- |
| **Projection** | `ygg board`, from `features.json` and `run.json`. `Tracker` in `gungnir/tracker.go` has one method, `Board()`; `odin/internal/tracker/local.go` is its only implementation. It writes nothing | A `github` tracker: one milestone for each brief, one issue for each task, sub-issues that mirror the repo tree (spec §10.4, §15.2) |
| **Intake** | Scripts outside Odin. `backlog-brief.py` turns one item of `backlog.md` into a brief, `ygg-backlog-run.sh` runs it and `ygg-run-prs.sh` opens the pull requests. Odin sees only a brief file | An `agent-ready` label as the human approval of outside work (spec §15.1) |
| **Approval of the source** | The operator names the item on the command line. The hard stop `external-input` exists, and Odin uses it only when a stage says it lacks an input | `external-input` for "work not from a human-approved source" |

`odin/internal/task` is not part of this: it loads benchmark tasks for grading.

### The file backlog as it is today **[MEASURED]**

`docs/2-engineering/backlog.md` holds 461 items in 521 kB.

- `backlog-brief.py --list` accepts 232 and refuses 229: 101 span leaves, 87 resolve to no leaf and 41 are done.
- 52 items have no `Status` line. The rest start with more than 15 different words, such as `reasoned`, `proved`,
  `requirement` and `decided`. Most say how sure the reviewer was, not whether the item can start.
- No field holds a dependency. One item states one in prose.
- New items all go at the end of one section with "the next number", so two branches that add an item conflict, or take the
  same number **[ANALYSIS]**.

The text is good intake for an agent. The state is not machine-readable, and that is the part a common model must add.

### What the spec assumes, and where it fails

Spec §10.4 says that issues own status, files own the plan, "Odin MUST be the only writer", and the tracker reads back only
approved work and approvals. That comes from MIP-0063, a standard for a repo with an empty issue list.

**[ANALYSIS]** It holds when the factory creates every issue. It fails in a team's Jira for three reasons:

1. **People already write there.** They edit, reassign, re-prioritise and close. Automations and Git integrations do too.
2. **Their workflow is theirs.** The statuses, required fields and allowed moves differ for each project.
3. **One issue for each factory task floods a shared board.** A run's tasks are the factory's own plan, not the team's work.

What does survive: agents never touch the tracker, files own the plan, and what comes back is limited.

## 2. The trackers

### 2.1 Side by side

**[READ]** unless marked. The sources of the limits and prices are GitHub's [rate limits][ghrate] and
[dependencies][ghdep50]; Jira's [rate limits][jirarate], [webhooks][jirahook], [service accounts][jiratok] and
[prices][jiraprice]; and Linear's [rate limits][linrate], [webhooks][linhook] and [prices][linprice]. The others are in §2.2.

| | GitHub Issues and Projects | Jira Cloud | Linear | beads 1.4 | Plain files |
| --- | --- | --- | --- | --- | --- |
| **Hierarchy** | Sub-issues, 8 levels, at most 100 for each parent | Epic, standard, subtask by default; levels can be configured | Parent and sub-issues; projects, initiatives | Epic, task, sub-task in the id (`bd-a3f8.1`) | What the format says |
| **Dependencies** | Blocked by and blocking, 50 of each. Not on GitHub Enterprise Server's docs | Issue links; `Blocks` is one type among many | `blocks`, `duplicate`, `related`, `similar` | Typed edges; `bd ready` computes unblocked work | Ours: prose. Backlog.md: a field |
| **States** | Open or closed. Finer states need a label or a Projects field | Custom for each project, moved by *transitions*. Each status has one of three categories | Custom for each team, each with one of 7 types | A built-in set, and custom ones | Any |
| **Stable id, readable key** | Database id, number | Id, key | UUID, `ENG-123` | A hash id, one for both | The id in the file |
| **Bot identity** | GitHub App, one-hour token | Service account with a scoped token of at most 365 days, or OAuth | OAuth with `actor=app`; not a billed seat | None: whoever can push the database | None: whoever can commit |
| **Rate limit** | 5,000 requests an hour; 80 writes a minute, 500 an hour | Points for apps: 65,000 an hour, shared by all of an app's tenants; 20 writes in 2 seconds on one issue | 2,500 requests an hour with a key, 5,000 with an OAuth app | None | None |
| **Changes** | Webhooks, not retried by GitHub; polling with ETags is free of the limit | Webhooks, up to 5 retries; those registered by REST expire after 30 days | Webhooks, 3 retries; asks clients not to poll | Pull | `git pull` |
| **Safe claim** | None: writes take no condition | None found | None found | Yes, in one database | None, but git gives one (§4.2) |
| **Offline** | No | No | No | Yes | Yes |
| **Client in Go** | [go-github][gogh], BSD, active | [go-jira][gojira] and [go-atlassian][goatl], MIT, community | None official; the SDK is TypeScript | It is Go; `--json` on the command line | – |
| **Price** | Issues on the free plan | Free to 10 users, then from $8.48 a user a month | Free to 250 issues, then from $10 a user a month, billed yearly | Free, MIT | Free |
| **Leaving** | API | API; CSV export not checked **[UNVERIFIED]** | CSV of the workspace, API | JSONL export, "not a backup" | Nothing to leave |

### 2.2 What matters about each

- **GitHub.** Sub-issue and dependency calls take the issue's database id and not its number ([sub-issues][ghsub],
  [dependencies][ghdep]). GitHub "does not automatically redeliver" a failed webhook ([docs][ghhook]). Conditional requests
  are not supported for writes ([best practices][ghbest]), so two clients can both assign themselves. Projects now has REST
  endpoints for organisations, open to Apps ([items][ghitems]).
- **Jira Cloud.** A status changes only through a transition that the workflow offers to that user at that moment
  ([API][jiraissues]). Search does not show a write at once unless the caller asks to reconcile the issue
  ([docs][jirasearch]), so read by key after a write. Rich text is a JSON tree, [ADF][adf], not Markdown.
- **Jira Data Center** goes read-only on 2029-03-28, and new customers could not buy it after 2026-03-30 ([Atlassian][jiradc]).
  Leave it to the external command.
- **Linear** fits agents best. An issue is *delegated* to an app while a person stays the assignee, and an agent session
  shows `pending`, `active`, `awaitingInput`, `error`, `complete` or `stale` ([agents][linag], [sessions][linaig]). It
  assumes a server that answers a webhook in 5 seconds and shows activity within 10. Odin is a command and not a server, so
  the first adapter would use issues, comments and states, and leave sessions out.
- **beads** no longer keeps issues in a file in git. The source of truth is a Dolt database; `.beads/issues.jsonl` is an export,
  "not the source of truth or a backup" ([README][beads], read at `d021f43`). It is synced under `refs/dolt/data` on the git
  remote. `bd update --claim` is atomic in one database, with a lease and `bd reclaim`. Across clones it is not: a claim made
  after another clone closed the item reopened it with no warning ([#7783][b7783], **[REPORTED]**). It is active, with 29,800
  stars and 4 to 8 releases a month this autumn, and an upgrade to 1.4 is a one-way migration.
- **Backlog.md** ([repo][backlogmd], MIT, 7,800 stars, 2.0.3 on 2026-12-20) keeps one Markdown file for each task with YAML
  front matter, and gives a board, a web page and `--json`. It is the most adopted tool whose files a person can read and
  git can merge.
- **Task Master** ([repo][taskmaster]) is under MIT with the Commons Clause. [Curation](curation.md) already says not to
  vendor it. Its last release is from 2026-03-31.
- **GitLab** has issue links with `blocks` and `is_blocked_by` on an API open to every tier ([API][gllinks]). Whether the
  blocking types need a paid tier was not settled **[UNVERIFIED]**. Leave it to the external command.

## 3. How others stay neutral

### 3.1 OpenAI's Symphony: a narrow reader **[READ]**

[Symphony][symphony] is a specification with a reference implementation in Elixir, Apache-2.0, an "engineering preview". It
began with Linear alone; the [generic tracker interface][symcommit] came on 2026-07-18, four months later. It now has
adapters for Linear, GitHub, Jira, Asana and GitLab. Its [§11][symspec] is the closest thing to our problem:

- **Two required operations:** fetch issues by states, and fetch issues by ids.
- **A small common record:** `id`, `identifier`, `title`, `state` and `dispatchable` are required. Description, priority,
  labels, `blocked_by`, URL and dates are best effort.
- **`dispatchable` is computed by the adapter,** so the core never interprets a tracker's blockers or board rules.
- **States keep the tracker's own names.** The project's config lists which are active and which are terminal.
- **No common writes, on purpose:** "Do not add generic comment/state/attachment CRUD merely to make providers look
  alike". The agent writes instead, through a tool that the host runs with the host's credential.

**[ANALYSIS]** The read side is right for us. The write side is not: the tool passes the agent's requests on with whatever
the token can reach, and our agents must not touch the tracker. Symphony claims items in the memory of one process, so it
does not cover two operators.

### 3.2 beads: full two-way sync in Go **[READ]**

`internal/tracker/tracker.go` defines an `IssueTracker` with fetch, create, update and a field mapper, plus optional
interfaces for extra abilities. It has six adapters and a shared [conformance suite][bconf] with a scripted HTTP server. The size
is the lesson: 1,400 to 5,100 lines for each adapter, and a sync engine of 2,200. What broke, all **[REPORTED]**:

| What broke | Report |
| --- | --- |
| A pull from GitHub wiped an item's metadata | [#8850][b8850] |
| Closed items were created open on GitHub and never closed, because creating an issue takes no state | [#6773][b6773] |
| Jira refused a priority name that the project does not use; the whole update was dropped and the tool said "complete" | [#8700][b8700] |
| An issue written just before a sync was never pulled | [#6806][b6806] |
| A tracker address in **synced** config could send the operator's token to another server | [#7560][b7560] |

### 3.3 Robin: no common core **[READ]**

Robin handles GitHub and Linear in separate code: about 1,300 lines for Linear and 360 for GitHub issues, with no shared
item type. It has no Jira integration of its own. Linear writes go through Linear's MCP tools, called by the agent. Two ideas are worth
taking: it claims each webhook delivery once, with an expiry (`openswe/event_claims.py`), and it fences text from anyone who
is not a known user as untrusted (`mda/rt/github_issues.py`).

### 3.4 MCP servers, and common schemas

- **MCP makes the transport common, not the model [READ].** GitHub's server has `issue_read` and `list_issues`
  ([README][ghmcp]); Atlassian's has `getJiraIssue` and `transitionJiraIssue` ([tools][jiramcp]). A caller still needs a
  mapping for each. The tools are described for a model to choose from.
- **A standard vocabulary exists.** [OSLC Change Management 3.0][oslc], from OASIS, defines a change request with properties
  such as `inProgress`, `fixed` and `closed` beside a free `state`. **[ANALYSIS]** Its idea is the useful part: keep the
  native state and add a few predicates that every tool can answer. No tool read here was seen to use it.

**[ANALYSIS]** The pattern across all of them: a common core of about five fields plus native state works. Common writes,
common priorities and two-way sync are where the faults are.

## 4. The options

### 4.1 Compared **[ANALYSIS]**

| | a. Go interface, adapters | b. MCP servers | c. External command | d. File is canonical, synced | e. Snapshot in, report out |
| --- | --- | --- | --- | --- | --- |
| **Agents hold no credentials** | Yes, Odin calls | Yes, if Odin and not the agent is the client | Yes, the command runs on the host | Yes | Yes |
| **Item text is data** | One place to fence it | Tool descriptions and results are more outside text | One place | One place | Best: one frozen, hashed copy |
| **State in files and git** | Needs e | Needs e | Needs e | Yes | Yes |
| **No lock-in** | Yes | Depends on each vendor's server | Best: anyone can add one | Yes | Yes |
| **Offline with a file** | Yes | No | Yes | Yes | Yes |
| **Who owns status** | Must be decided | Must be decided | Must be decided | Two owners: conflicts | Clear: the tracker owns its own, the run owns the run's |
| **Cost** | An adapter each | Little code, a mapping each, a server to trust and pin | A protocol to keep stable | Highest (§3.2) | Low |

- **The case for d** is real for a team that wants one local store. beads shows that the sync is a product of its own.
- **The case for b** is reach. It is better as something an external command may use inside than as our contract.
- **a, c and e are not rivals.** e says what happens, a is how Odin calls it, and c is one implementation of a.

### 4.2 Claiming an item once

No hosted tracker read here documents a conditional write for claiming, so "assign it to me if nobody has it" is a race.
Creating a git ref is not:

```text
git push --force-with-lease=refs/ygg/claims/<item>: origin <commit>:refs/ygg/claims/<item>
```

**[MEASURED]** 8 clones raced to create the same ref, 25 times, against a bare repository on local disk. Exactly one won every
time. Each clone must push its own commit: with the same commit, the losers would be told that nothing needed doing.

This works for every tracker and with none, and offline in one clone. Its limits: both operators must push to the same
project remote, and it was not tried on GitHub **[UNVERIFIED]**. beads keeps its data in a custom ref on git hosts, which
suggests that such refs are accepted.

### 4.3 Who owns status **[ANALYSIS]**

Split it instead of choosing an owner:

- **The run's state is Odin's:** `run.json`, `features.json` and the ledger. Nobody edits it in a tracker.
- **The item's state is the team's.** Odin may *ask* for a move at a few named points, and only if the item is still in the
  state where Odin last saw it. If a person or an automation moved it, Odin leaves it, says so in its comment and goes on.
- **A tracker that cannot be reached never fails a run.** The report is kept, and can be sent again.

## 5. Recommendation

**[ANALYSIS]** throughout.

### 5.1 The common item

Seven required fields. An adapter that cannot fill one refuses the item.

| Field | Why the factory needs it |
| --- | --- |
| `ref` (tracker, scope, stable id) | Names the claim; survives a renamed or moved issue |
| `key` | What a person reads, and what branch names and pull requests use |
| `title` | The heading of the brief |
| `body`, as Markdown | The brief. Always fenced as data |
| `state` | The tracker's own word, never translated away |
| `phase`: `triage`, `ready`, `active`, `review`, `done` or `dropped` | The one thing the core may branch on. Comes from the project's map |
| `revision` | Tells whether the item changed after it was approved or read |

Optional, empty when the tracker lacks them: `url`, `parent`, `depends_on`, `priority` (kept as text), `labels` and
`approved` (who and when). As in Symphony, the adapter also answers `eligible` with a reason when it is false.

Left out on purpose: comments (anyone may be able to write one), assignee rules, estimates, sprints, attachments and custom
fields. The leaf an item belongs to is the factory's question and not the tracker's.

### 5.2 The interface

```go
type Items interface {
    Get(ctx context.Context, key string) (Item, error)
    List(ctx context.Context, phase Phase) ([]Item, error)
    Report(ctx context.Context, ref Ref, r Report) error // a comment, and maybe a move
    Can() Abilities                                      // depends_on, parent, comment, move, approved
}
```

`Tracker.Board()` stays as it is, a local view. `Can()` lets Odin say "this tracker has no dependencies" instead of
showing an empty list as a fact.

Four report points: `started`, `needs you`, `delivered` (a pull request is open) and `ended` (merged, given up or
cancelled). One comment is edited in place. **Moves are off until the project maps them**, because Linear, GitHub and Jira
can already move an item when its pull request merges, and two movers fight.

### 5.3 A run, with this

1. The operator runs `ygg run --item ENG-123`. Naming the item is the approval that `external-input` asks for.
2. Odin reads the item, takes the claim, and writes `item.json` and the brief into the run folder. The ledger gets their hash.
3. The run uses that copy only. A resume never reads the tracker again.
4. At each gate Odin compares `revision`. If the item changed, the gate file says so, and the person decides.
5. Odin reports, and releases the claim when the item is done or the operator drops it. A stale claim is shown by
   `ygg doctor` and cleared by a person, not by a timer.

### 5.4 Where the configuration lives

| | Holds | Example |
| --- | --- | --- |
| **The project**, committed | Which tracker, its scope, the state map, which moves are on | `kind: jira`, `scope: ENG`, `ready: [Selected for Development]` |
| **The operator**, outside the project | The name of the credential, and **the host it may be sent to** | `jira: { host: example.atlassian.net, token_env: JIRA_TOKEN }` |

The host belongs to the operator because of the beads report in §3.2: whoever can change a file in the project could otherwise send
the operator's token anywhere. Odin refuses when the two differ. A state that the map does not name is an error when the
config loads, not a guess.

### 5.5 How the model maps, and what is lost

| Field | File | GitHub | Jira | Linear | beads |
| --- | --- | --- | --- | --- | --- |
| `ref`, `key` | Id in the file; both the same | Database id, `owner/repo#12` | Id, `ENG-12` | UUID, `ENG-12` | `bd-a1b2`; both the same |
| `body` | As it is | As it is | **Lossy:** ADF to Markdown; macros and panels | As it is | Several fields joined |
| `phase` | A `phase` line, **new for `backlog.md`** | **Lossy:** open and closed only, so `ready` and `review` need a label or a Projects field | From the status, by the map. The category alone cannot tell `triage` from `ready` | From the state's type; `review` needs the map | From the status and `bd ready` |
| `revision` | Hash of the item's text | `updated_at` | `updated`, by key and not by search | `updatedAt` | `updated_at` |
| `depends_on` | Prose today; a field in one-file-per-item | Blocked by | `Blocks` links, inward. **Lossy:** a site may use another link type | `blocks` relations | `blocks` edges |
| `priority` | None today | **None:** a label or a field | Names differ for each site | 0 to 4 | 0 to 4 |
| `approved` | The commit | Who set a label **[UNVERIFIED]** | Change log **[UNVERIFIED]** | History **[UNVERIFIED]** | Audit trail |
| `move` | A commit, so a pull request | Close, or a label | **May be refused** by the workflow, or need a field | Yes | Yes |

### 5.6 Which adapters, in which order

1. **File.** It keeps offline work and today's flow. It reads `backlog.md` as it is, plus one new `Phase` line. For new
   projects, offer one file for each item with front matter, in Backlog.md's layout if a closer look at its format allows:
   operators then get its board for free, and we depend on nothing.
2. **GitHub.** Our repos are there, and the bot identity is planned (spec §15.1).
3. **External command.** One JSON request on standard input, one JSON answer on standard output, for the four methods. Prove it
   with beads, whose command line speaks JSON. It opens every other tracker to people who are not us.
4. **Jira**, before Linear. It is the hardest case: custom workflows, refused moves, ADF. If the model holds there, it holds.
5. **Linear.** It may never need to be built in, if the external command is good enough.

For four calls, the standard library's HTTP client is probably enough. Symphony's clients are about 400 lines for GitHub and
530 for Jira.

### 5.7 The conformance test for every adapter

One suite, run against a scripted server or folder. Each case comes from a fault seen above:

1. Each required field is filled, or the item is refused with the field named.
2. A state outside the map is an error, never `ready`.
3. A list over several pages is complete; a failed page fails the whole list.
4. A write that the tracker refuses is reported as failed, never as done.
5. A read by key after a write shows the write.
6. A move is skipped when the item is no longer in the expected state.
7. The same report sent twice leaves one comment.
8. Rate limit, refused credential, missing item and no network are four different errors.
9. The credential goes to the operator's host only, also after a redirect, and appears in no output.
10. A body with instructions, control characters or a closing fence stays inside the fence.
11. `Can()` tells the truth: each ability it claims has a passing case.

### 5.8 What must change in the spec

| Where | Change |
| --- | --- |
| §2.2, §10.4 | Split intake (`Items`) from the board (`Tracker`) |
| §10.4 "Odin MUST be the only writer" | Odin is the only writer of **run state**. It is one writer among others of an item, at named points, and never overwrites a person's move |
| §10.4 "issue = a task", milestones, sub-issues that mirror the tree | One item for one run by default. An issue for each task is an option for a project that wants it |
| §10.4 "the tracker MUST read back only …" | Stays, and gains the snapshot, its hash and the check of `revision` |
| §15.1 `agent-ready` label | Naming the item is the approval. A label may approve only when the adapter can say who set it, and the item has not changed since |
| §15.2 | "The GitHub tracker" becomes one adapter. Its lessons stay |
| New | The claim, the config split of §5.4 and the external command's protocol |

"Agents MUST NOT touch issues" stays word for word. The decision of 2026-10-11 to reject beads "because it is built for
agents to write issues" stands for beads as **our** store. It is no reason to refuse an operator who already uses it: Odin
would be the caller, not the agent.

### 5.9 The seams with proposals and triage

A separate brief covers proposals. The two meet here:

- **One word, two meanings.** `ready` here means approved and free to build. In the proposals brief it means ready for a
  person to decide. The design must rename one of them.
- **Triage state** lives in the tracker, as the phase `triage`. What the triage *found* (size, questions, route) is a
  document in the project, linked from the item.
- **An approved proposal becomes items** through one step that creates them. No method above creates an item. Add `Create`
  only when that design needs it.
- **Approval of a proposal** and **approval of an item** are different acts. An item that carries out an approved proposal
  should link it, so a gate can show both.
- **B-511:** an item is `delivered` when its pull request opens and `done` when it merges. Whoever follows the pull request
  reports the last step.
- **B-512:** the item is what a step that picks the graph would read, so `labels` and `priority` should reach it.

## 6. The cheapest experiment

Two parts, with no change to Odin:

1. **Does the model hold?** Write a 100-line script for each of GitHub, Jira's free plan and beads that prints the item of
   §5.1 as JSON for 20 real issues. Count the fields that need a hand-made rule. **The design is wrong if** the required
   fields need rules beyond the state map.
2. **Does the flow hold?** Give `ygg-backlog-run.sh` a brief made from a GitHub issue and take the claim with a ref on a
   scratch GitHub repo. Start two runs on one item at once. **The claim is wrong if** both start, or GitHub refuses the ref.

## 7. Questions for the founder

1. **May Odin move a team's items,** or only comment, until a project turns moves on? This brief proposes only comments.
2. **One item for each run,** or does anyone want the factory's tasks as issues?
3. **Our own backlog:** stay with one file, move to one file for each item, or move to GitHub Issues? 461 items are near the
   edge of what one file serves well.
4. **May a label approve work,** or must an operator always name the item? The first allows a queue that runs unattended.
5. **Jira before Linear?** The order above is by what it teaches us, not by who asked.

### The founder's answers, 2026-12-21

These change the recommendation above, which stays as it was written.

- **1. Not Odin's job.** Odin is the engine. Reading, claiming and moving items may belong to a new component or product, and
  a move may be a script or a tool call inside a graph. So §5.2 describes an interface that somebody needs, and not one
  that Odin must hold. The item model, the state map, the claim, the split of the configuration and the conformance cases do
  not depend on where the code lives.
- **4. A label approves work.** Factories that pick their own work are an end goal, and come after a solid foundation. For
  now an operator starts every run. Before anything starts by itself, the adapter must be able to say who set the label.
- **3. Later.** Our own backlog is looked at again when the final solution is in.
- **2 and 5** were not answered.

The design goes on as [B-514](../2-engineering/backlog.md#b-514-the-factory-has-no-way-to-work-with-an-operators-task-tracker-discovery-needed).

## 8. What was not verified

- No tracker was called with credentials. All hosted facts come from documentation.
- Custom refs on GitHub, with our bot's token, and under a real network.
- Who set a label or a state, on GitHub, Jira and Linear: the APIs were not read for it.
- Whether Jira or Linear has a conditional write that their documentation did not show in the pages read.
- The beads reports were read and not reproduced. Its code was read and never run.
- GitLab's tier for blocking links, and Jira's CSV export.
- GitHub Enterprise Server: the dependencies page does not list it, and later versions were not checked.
- How complete Backlog.md's file format is as a contract. Only its README and one example were read.

[gogh]: https://github.com/google/go-github
[gojira]: https://github.com/andygrunwald/go-jira
[goatl]: https://github.com/ctreminiom/go-atlassian
[ghsub]: https://docs.github.com/en/rest/issues/sub-issues
[ghdep]: https://docs.github.com/en/rest/issues/issue-dependencies
[ghhook]: https://docs.github.com/en/webhooks/using-webhooks/handling-failed-webhook-deliveries
[ghbest]: https://docs.github.com/en/rest/using-the-rest-api/best-practices-for-using-the-rest-api
[ghitems]: https://docs.github.com/en/rest/projects/items
[ghmcp]: https://github.com/github/github-mcp-server
[jiraissues]: https://developer.atlassian.com/cloud/jira/platform/rest/v3/api-group-issues/
[jirasearch]: https://developer.atlassian.com/cloud/jira/platform/search-and-reconcile/
[adf]: https://developer.atlassian.com/cloud/jira/platform/apis/document/structure/
[jiradc]: https://www.atlassian.com/licensing/data-center-end-of-life
[jiramcp]: https://support.atlassian.com/atlassian-rovo-mcp-server/docs/supported-tools/
[linag]: https://linear.app/developers/agents
[linaig]: https://linear.app/developers/agent-interaction
[beads]: https://github.com/gastownhall/beads/tree/d021f43ba033056bf87a02768f85747f418f96b8
[bconf]: https://github.com/gastownhall/beads/tree/d021f43ba033056bf87a02768f85747f418f96b8/internal/tracker/conformance
[b7783]: https://github.com/gastownhall/beads/issues/7783
[b8850]: https://github.com/gastownhall/beads/issues/8850
[b6773]: https://github.com/gastownhall/beads/issues/6773
[b8700]: https://github.com/gastownhall/beads/issues/8700
[b6806]: https://github.com/gastownhall/beads/issues/6806
[b7560]: https://github.com/gastownhall/beads/issues/7560
[backlogmd]: https://github.com/MrLesk/Backlog.md
[taskmaster]: https://github.com/eyaltoledano/claude-task-master
[gllinks]: https://docs.gitlab.com/api/issue_links/
[symphony]: https://github.com/openai/symphony
[symcommit]: https://github.com/openai/symphony/commit/7af5a7648c
[symspec]: https://github.com/openai/symphony/blob/8001b52e3062495a16e520e4ceaf8f9de868c4d0/SPEC.md#11-issue-tracker-integration-contract
[oslc]: https://docs.oasis-open-projects.org/oslc-op/cm/v3.0/os/change-mgt-vocab.html
[ghrate]: https://docs.github.com/en/rest/using-the-rest-api/rate-limits-for-the-rest-api
[ghdep50]: https://github.blog/changelog/2025-08-21-dependencies-on-issues/
[jirarate]: https://developer.atlassian.com/cloud/jira/platform/rate-limiting/
[jirahook]: https://developer.atlassian.com/cloud/jira/platform/webhooks/
[jiratok]: https://support.atlassian.com/user-management/docs/manage-api-tokens-for-service-accounts/
[jiraprice]: https://www.atlassian.com/software/jira/pricing
[linrate]: https://linear.app/developers/rate-limiting
[linhook]: https://linear.app/developers/webhooks
[linprice]: https://linear.app/pricing

---
title: Tracker adapters design doc
status: accepted
date: 2026-12-22
related: [../roadmap.md, ../../2-engineering/backlog.md, ../../5-research/2026-12-21-task-trackers.md, ../../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md, 2026-12-21-multi-leaf-changes-design.md]
style: direction
---

# Tracker adapters design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Sonnet 5.6), from a conversation held 2026-12-22 |
| **Within** | Gungnir holds the item and the adapter contract, Odin holds the item layer and `ygg backlog`, a new repo (Bifrost) holds our adapters |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

This design answers [B-514](../../2-engineering/backlog.md#b-514-the-factory-has-no-way-to-work-with-an-operators-task-tracker-discovery-needed).
The research behind it is the [task trackers brief](../../5-research/2026-12-21-task-trackers.md).

## 1. Summary

The factory gets one idea of a work item, and a fixed set of things it can do with one: list, get, add, update and
delete. `ygg` knows only that. A separate program, an **adapter**, translates it for one tracker. The operator's config
names the adapter and holds the credential.

```text
ygg  ──►  item layer  ──►  adapter  ──►  tracker system
          (our words,       (a client,      (the operator's: hosting,
           `ygg backlog`)       ours or theirs)  URL, credentials)
```

`ygg run --item <key>` starts a run from an item and reports progress back. Items that agents find during a run are
filed for a person to sort.

## 2. Intent

**Decided.** Ouroboric's choice of tracker must never become a requirement for an operator. The factory therefore gets
its own adapters and anti-corruption layer first, and any tracker plugs into that. Ouroboric keeps `backlog.md` for now
and can change later without changing the factory.

## 3. Goals, non-goals, anti-goals

### Goals

- List, get, add, update and delete items through one layer, whatever the tracker.
- Three adapters: `backlog.md`, GitHub Issues and beads.
- A person or a third party can write an adapter for any other tracker, in Go, without changing Odin.
- A run can start from an item and report its progress with no script between.
- What agents find is not lost.

### Non-goals

- Hosting or installing a tracker. **Decided:** we ship clients. The operator provides the system, its URL and its
  credentials.
- Claiming an item so that two runs do not take it. A person starts every run today.
- Runs started by a label. Approval by label is the direction (B-514), and it comes after this.
- Jira, Linear, Plane and other trackers.
- Deploy integrations.
- Noticing by itself that a pull request merged.
- Mirroring a tracker, or two-way sync.

### Anti-goals

- A tracker's credential, or the tracker itself, inside reach of an agent.
- A file of the project deciding which program runs on the operator's machine, or where a credential is sent.
- `ygg` code that asks which tracker it is talking to.
- A status change that undoes a person's.

## 4. What is there today

- The umbrella's `scripts/backlog-brief.py` turns one item of `backlog.md` into a brief, `ygg-backlog-run.sh` runs
  it and `ygg-run-prs.sh` opens the pull requests. Odin sees only a brief file. The accepted change "Which scripts
  become ygg commands" left these out of `ygg`, because they depend on Ouroboric's backlog.
- `gungnir.Tracker` has one method, `Board()`, which shows the factory's own tasks. It writes nothing and is not
  intake. It stays as it is.
- `backlog.md` has no machine-readable state: `Status` lines are free text, and many items have none.
- Spec §10.4 says Odin is the only writer of a tracker. That cannot hold where a team already works in one.

## 5. The design

### 5.1 The item

**Decided**, except where marked. An adapter that cannot fill a required field refuses the item. `stage` is the one field
`ygg` fills, from the map of §5.4.

| Field | Required | What it is |
| --- | --- | --- |
| `ref` | yes | A permanent identity that survives renames and moves |
| `key` | yes | What a person types and reads: `B-522`, `owner/repo#12`, `bd-a1b2` |
| `title` | yes | One line |
| `body` | yes | Markdown. Always data, never instructions to an agent |
| `state` | yes | The tracker's own word, unchanged |
| `stage` | yes | `triage`, `ready`, `active`, `review`, `done` or `dropped`: the only status `ygg` acts on |
| `url`, `parent`, `depends_on` | no | |
| `priority`, `labels` | no | The tracker's own words |
| `type` | no | The tracker's own word. No first adapter fills it. A fixed set and a mapping come when something acts on it |
| `approved` | no | Who and when |

The adapter says which optional fields it supports, so "none" and "cannot know" differ. Comments, assignees, estimates,
sprints, attachments and custom fields are left out.

**Proposed:** `ygg`, not the adapter, computes an item's **revision**, as a hash of `title` and `body`. It tells whether
the item changed after it was read, the factory's own status updates do not change it, and no adapter can get it wrong.
This replaces the `revision` field of the research brief.

### 5.2 The adapter contract

**Decided.** `ygg` runs the adapter once for each request: one JSON request on standard input, one JSON answer on
standard output, then the program exits. Each request carries a protocol version and everything it needs.

**Decided** (2026-12-22, after the first plan of `ygg backlog`): the operations are those of a create, read, update and
delete interface. An update replaces the earlier `report`, which was shaped around what a run says and not around what a
tracker holds. No adapter existed yet, so the protocol stays version 1.

**Decided** (2026-12-24, with the beads adapter's container setup): version 2 adds two things a version 1 request or
answer must not hold, since an adapter that only speaks version 1 could not act on them. A request's `target` MAY carry
`settings`, the map of the entry's settings as the operator wrote them (§5.4); an answer MAY carry up to three texts
about the adapter's own copy of the tracker: `not_sent` (a change is unsent, and why), `stale` (a read could not bring
its copy up to date, and why) and `as_of` (the time of the last pull, for a read answered from the copy). `ygg` sends
version 2 only for an entry that has `settings`; an entry with none still gets version 1, as before. `describe` is always asked in version 1, so every adapter can answer it, and its answer's `versions` say which
versions the adapter speaks. An answer carries the version of its own request, or version 1 when the adapter does not
speak the version asked.

| Operation | Does |
| --- | --- |
| `describe` | Says the protocol versions and abilities: which optional fields, and whether it can comment, change the title and body, change the state, add and delete. Says whether the tracker is public |
| `get` | One item by key |
| `list` | Every item in the states given. A list that cannot be completed fails whole. May say how many items it left out |
| `add` | A title and a body, and optionally labels, type, parent and dependencies, in the state given (the `triage` one). The tracker assigns the key |
| `update` | Changes what the request holds of: title, body, state and a comment. With an expected state, it changes nothing if the item is no longer in it |
| `delete` | Removes one item. An adapter whose tracker cannot, or does not let this credential, says so |

- **Decided:** the states and the rules for moving between them are the tracker's. `ygg` models no state machine. It
  asks for a state, and the adapter passes back the tracker's answer.
- Errors are part of the answer, not exit codes: not found, credential refused, rate limited, unreachable, unsupported,
  moved by someone else, unknown state, transition refused, invalid. An answer that is missing or does not parse is a
  failure.
- **Proposed:** unknown state names the states there are, when the adapter can list them. Transition refused carries the
  tracker's reason.
- `add` carries an id of its own, and so does the comment of an `update`. The same id sent twice leaves one item, or one
  comment, edited in place.
- **Decided** (2026-12-23): An adapter ignores a request field that it does not know. A future field that must not be
  ignored needs a new protocol version.
- Standard error is a log. A credential never appears in any output.
- **Proposed:** `ygg` ends an adapter that runs longer than a fixed time (60 seconds).

What is said (the operations, the item, the errors) is kept apart from how it gets there. Running a program is the first
**kind** of connection. A service over HTTP or an adapter built into `ygg` can be added later without changing the
others. The operations, the item and the errors are the part that is hard to change once others write adapters.

MCP is not the contract: each vendor's server shapes things its own way, so this translation would still be needed. An
adapter may use MCP inside.

### 5.3 Where the code lives

**Decided.** Adapters are part of Yggdrasil and outside the `ygg` program. They are not a realm: a realm answers "what
am I building?", and the runtime realm's services run in the sandbox, while an adapter runs on the operator's machine
with a credential. They get a group of their own, **Bifrost**, in one repo with one program for each integration:

```text
yggdrasil/integrations/bifrost/
  trackers/
    backlog/     → bifrost-backlog
    github/      → bifrost-github
    beads/       → bifrost-beads
    internal/    shared by trackers only
  deploy/        later
```

An adapter moves to a repo of its own when it needs its own release pace, maintainers or licence. The program's name is
all `ygg` sees, so a move changes nothing for an operator. Only the founder creates the repo.

| Part | Where |
| --- | --- |
| The item, the protocol's schemas and the conformance suite | Gungnir (**proposed**: third parties need them without Odin) |
| The item layer, `ygg backlog`, `ygg run --item`, unsent updates | Odin |
| Our adapters | Bifrost |
| The note to agents about what they find | Voluspa's prompts |

### 5.4 Configuration

**Decided.** Two places, and the operator's config ties each project to its tracker. So two projects can use the same
kind of tracker with different credentials and paths, and a committed file can never say what runs, where a credential
goes or what it writes to.

| Where | Holds |
| --- | --- |
| **The project**, committed (`umbrella.yaml`) | What the team shares: the type of tracker, the map from its state words to stages, and which moves are on |
| **The operator**, private (`factory.yaml`) | One entry for each project: the program, the board, repository or path there, the URL, and the name of the environment variable that holds the credential |

The shape, to be settled in the change proposal:

```yaml
# umbrella.yaml
tracker:
  type: github
  stages: {triage: [open], ready: ["ygg:ready"], done: ["closed:completed"], dropped: ["closed:not_planned"]}
  moves: false
# factory.yaml
trackers:
  - project: github.com/acme/shop
    kind: command
    command: bifrost-github
    scope: acme/shop
    url: https://api.github.com
    token_env: ACME_GITHUB_TOKEN
```

**Decided** (2026-12-24, with the beads adapter's container setup): an entry MAY also carry `settings`, a map of
strings to strings that an adapter alone reads and checks; `ygg` passes it through unchanged. It exists for an adapter
that needs more from the operator than a command, a scope, a URL and a credential, such as how to run its program and
whether to keep the tracker's own copy current:

```yaml
# factory.yaml
trackers:
  - project: github.com/acme/shop
    kind: command
    command: bifrost-beads
    scope: /srv/tracker
    settings:
      run: container
      image: localhost/acme-beads:bd1.4.2
      remote: git+ssh://git@github.com/acme/tracker.git
      socket: /srv/agent/agent.sock
      fingerprint: SHA256:AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
```

An entry with `settings` is sent in version 2 of the protocol (§5.2); one with none keeps using version 1, so an
adapter that knows nothing of `settings` still works exactly as it does today. What each setting means, and which
values it takes, is the adapter's own to decide and to check: `ygg` reads one of them alone. With `run: container` it
passes `CONTAINER_HOST`, set to the config's `sandbox.engine`, to the adapter, and it refuses the entry when the config
names no `sandbox.engine` or has `sandbox.mounts`.

- **Proposed:** an entry matches a project by the URL of its git remote `origin`, or by its folder when it has none. A
  project with a `tracker` and no matching entry is refused, and the message shows the entry to add.
- **Proposed:** the adapter's `describe` says its tracker type, and `ygg` refuses one that differs from the project's.
- For a tracker that is a file or a local database, the entry's `scope` names the folder of the operator's working copy,
  because a run may work in a clone that is thrown away.
- **Proposed:** `ygg` gives the adapter a small environment with the one named credential, and refuses a `factory.yaml`
  that lies inside the project, since a run could change it.
- **Proposed:** `ygg` alone applies the map. An adapter speaks only in the tracker's state words, so no adapter rebuilds
  it. The map lists the states of each stage, and the first one listed is the one a change of stage sets. A state belongs to one
  stage.
- **Decided** (2026-12-23): every request carries `mapped_states`, each state word of the map once, so that an adapter
  can tell a state from any other word the tracker holds, such as a GitHub label. It says nothing about stages: `ygg`
  still applies the map.
- **Proposed:** an item has one `state`. For GitHub an open issue's state is its one mapped label, or `open` with none,
  and a closed issue is `closed:completed` or `closed:not_planned`. An issue with two mapped labels is invalid.
- A state that the map does not name is an error, never `ready`. `get` refuses the item. **Proposed:** `list` leaves it
  out and says how many it left out, so one odd item does not break the list.

### 5.5 Commands and the run

**Decided.** `ygg backlog` works on the items of the project's tracker. The word names what every tracker holds: `task`
is already one step of a run's plan, and `Tracker` is the run's board.

```text
ygg backlog list   [--stage <stage>]... [--json]
ygg backlog get    <key> [--json]
ygg backlog add    --title <title> [--body-file <file>]
ygg backlog update <key> [--title <title>] [--body-file <file>] [--state <state> | --stage <stage>] [--comment <text>]
ygg backlog delete <key> [--yes]
```

- All take `--project` and `--config`, as other `ygg` commands do. A file of `-` is standard input.
- `list` shows every item that is not `done` or `dropped`, unless stages are named.
- `add` files the item in the first state of `triage`.
- `--state` is the tracker's own word. `--stage` is ours, and sets the first state the map lists for it.
- `delete` asks for a yes, and `--yes` skips the question. **Decided:** `ygg` never deletes an item on its own. An item
  nobody will do goes to `dropped`.
- **Decided:** the project's `moves` limits only what `ygg` does on its own during a run. A change a person asks for with
  `update` goes through, and `ygg` sends no expected state with it.

`ygg run --item <key>` does this:

1. Reads the item and keeps a copy in the run, with its hash in the ledger. An item that is not in `ready` is refused,
   as is a tracker that cannot be read. Naming the item is the person's approval.
2. Updates the item for the moment `started`.
3. Works from the copy. A resume does not read the item again. At each stop it reads it once to compare the revision,
   tells the person if it changed, and updates the item for `needs you`.
4. Updates it for `delivered` or `ended`.
5. Files what agents found (§5.7).

| Moment | Stage asked for |
| --- | --- |
| `started` | `active` |
| `needs you` | unchanged |
| `delivered` (a pull request is open) | `review` |
| `ended`: merged | `done` |
| `ended`: given up or cancelled | `ready` |

**Proposed**, on how a run can stop:

| What happens to the run | Moment | Stage asked for |
| --- | --- | --- |
| A stop at a gate, or a pause on quota | `needs you` | unchanged |
| A failure that `ygg run resume` can continue | `needs you` | unchanged |
| Done with some tasks given up | `needs you`, naming them | unchanged |
| A rejection that ends the run, or `ygg run rm` of an unfinished run | `ended`, given up | `ready` |

A new run takes only a `ready` item. A run that died without a report leaves it `active`, and a person moves it back.

Each moment is an `update`: a comment, and the stage of the table when moves are on. **Proposed**, on the moments: a run
that ends done without a pull request of its own is `delivered`, and whatever opens the pull request adds its link with
`ygg backlog update`. So does whatever follows it, after a merge.

- **Proposed:** `--brief` may be given with `--item`, as the operator's own notes added to the item. Ouroboric's rules
  of a run ("change one leaf") come in that way.
- **Proposed:** the item's key is the run's reference in its name.
- `ygg` only comments until the project turns moves on. Many trackers move an item themselves when a pull request
  merges, and two movers fight.
- A move is skipped when the item is no longer where `ygg` last saw it, and the comment says so.
- One comment for each run, edited in place.
- A tracker that cannot be reached after the start never fails a run. The update is kept in the run folder and sent
  again at the next command on that run, or by hand.

### 5.6 The three adapters

| | `backlog.md` | GitHub Issues | beads |
| --- | --- | --- | --- |
| **Needs from the operator** | A working copy | A repository and a token | Either `bd` installed and its database set up, or an image that holds `bd` with the database folder mounted into a container |
| **`state`** | A new `Stage:` line in the item | Open or closed, or a label that the map names (**proposed**) | The `bd` status |
| **A comment** | A `Report:` line in the item | A comment | A comment |
| **A change of state** | Changes the `Stage:` line | Sets the label or closes | `bd update` |
| **`add`** | Appends an item with the number of the `Next id:` line, and raises the line | A new issue | `bd create` |
| **`delete`** | Removes the item's section | Needs admin rights, else unsupported | `bd delete` |

- **Decided:** the file is `backlog.md` in the folder that `scope` names. A `Stage:` line holds one of `triage`, `ready`,
  `active`, `review`, `done` and `dropped`. The tracker type is `backlog.md`.
- **Decided:** the backlog file holds one `Next id: B-nnn` line near its top, so that the number of a deleted item is
  never given again. `add` takes it and raises it, and `delete` leaves it. Two branches that add at once conflict on
  that line. A file with no such line gets one from the first `add`, one above its highest number.
- **Decided:** `bifrost-backlog` edits the file in the operator's working copy and never runs git. A person commits.
  Until then `make sync` skips that repository.
- An item of `backlog.md` with no `Stage:` line is refused by `get`, and `list` says how many it left out.
  **Proposed:** existing items get a line in one change of their own: `done` for those done, `triage` for the rest, and
  a person promotes what is ready.
- beads is fast-moving and one of its upgrades cannot be undone, so its adapter names the `bd` versions it was tested
  with.
- **Decided** (2026-12-23), for beads only: if the real `bd` can edit a comment, `bifrost-beads` edits it in place. If
  it cannot, the same id sent with other text adds a further comment, and the same text sent again adds none. This is
  beads' exception to the rule that a comment sent twice with the same id leaves one comment (§5.2).
- **Decided** (2026-12-24, with the beads adapter's container setup): an entry's `settings` (§5.4) choose which way
  `bd` runs, `host` (on the operator's `PATH`, the default) or `container` (an image the operator names, with no part
  of beads installed on the host), and whether the adapter keeps the tracker current. A read answers from the local
  copy, and syncs with the remote first only when that copy is old or holds a change that was not yet sent; a change
  pulls before it works and pushes after. See [use beads as a tracker](../../3-using/how-to/use-beads-as-a-tracker.md)
  for how to set either way up.

### 5.7 What agents find

**Decided.** An item an agent finds is filed at once, in `triage`, and only a person can make it `ready`. Agents never
touch the tracker: they write what they found as part of their output, and `ygg` files it when the run ends, also when
it failed. Duplicates are accepted and sorted in triage.

**Proposed:** a find is something an agent saw outside its task and names in a list of its own, from any agent role.
Review findings, fixed or overruled, are not finds: they belong to the run.

**Proposed** limits, because this text comes from an agent that read outside content:

- Only a title and a body are taken. An agent sets no label, type, parent or dependency, so it can never set a label
  that later counts as approval.
- At most 20 items for one run, and the rest are counted in the report.
- A private project's finds are never filed to a public tracker (spec §15.1 says this of the factory's repo). The run
  keeps them and says so.

This needs a new kind of output in the engine and a line in the graph's prompts.

**Proposed**, the same care for what `ygg` writes by itself about a run. A project is private when its umbrella or any
leaf of it is. A tracker whose adapter cannot tell whether it is public counts as public. From a private project to a
public tracker, such a comment carries only the moment and the run's id: no task titles, reasons, paths or costs.
**Decided:** what a person writes with `ygg backlog` is sent as written.

## 6. Approaches considered, and the order of work

| Where the adapters live | Trade | Verdict |
| --- | --- | --- |
| A component with a command of its own (`bifrost list`) | Outside the engine, but a second command to learn | Rejected: the founder wants `ygg backlog` |
| Built into `ygg`, adapters included | One install, but the engine carries every tracker's code and credential | Rejected |
| A protocol only, with no layer in `ygg` | Small, but each adapter rebuilds the status map and the safety rules | Rejected |
| **The layer in `ygg`, every adapter outside it** | One install for the layer and one for each adapter used | **Chosen** |

For how `ygg` talks to an adapter: a long-running process (pushes changes, but must be managed) and an HTTP service
(someone must host it, even for a file) were set aside for one program run for each request. For the repos: one repo for
each adapter was set aside until an adapter needs it.

Order of work, each step usable without the next:

1. Gungnir: the item, the protocol and the conformance suite.
2. Bifrost: `bifrost-backlog`, and the `Stage:` lines.
3. Odin: `ygg backlog`, then `ygg run --item` and its updates.
4. Bifrost: `bifrost-github`, then `bifrost-beads` through the same suite.
5. Odin and Voluspa: what agents find.

GitHub and beads follow `backlog.md` quickly, because one adapter alone would let its shape leak into the contract.

### The conformance suite

The research brief's cases (§5.7), run against any adapter program with a tracker seeded for the test: required fields
filled or refused, a list over several pages is complete, a refused write is a failure,
a change of state is skipped when the item moved, an unknown
state and a refused transition are told apart, a delete removes the item or says it cannot, the same id twice leaves one
comment or item, the four errors differ, the
credential goes to the operator's host only and appears nowhere, hostile body text stays data, and each ability claimed
has a passing case. The map's cases (an unknown state, two states) are Gungnir's own tests, since adapters do not
apply it.

**Decided** (2026-12-22, when the suite was planned): adapters are written in Go. The suite is a Go package that an
adapter's author runs with `go test`. The author implements a Go interface that seeds a scratch tracker, reads an item's
state and comments back, and where it can provokes a fault. A case that setup cannot provoke is reported as skipped,
never as passed. The suite still runs the adapter as a program, over the protocol. There is no `ygg` command for it,
since `ygg` cannot load an author's Go code.

**Decided** (2026-12-23): every request of the suite carries `mapped_states`, built from the states its setup seeded. The
`describe` case seeds one item of each of the six stages, so that the first request already holds the state word of every
stage. A setup's `Seed` must therefore manage all six.

### What changes in the spec

| Where | Change |
| --- | --- |
| §2.2, §10.4 | Split intake (items, through adapters) from the board (`Tracker`) |
| §10.4 "Odin MUST be the only writer" | Odin is the only writer of run state. On an item it is one writer among others, at named points, and never undoes a person's move |
| §10.4, §15.2 | One item for one run. The GitHub tracker of §15.2 becomes one adapter, and its lessons stay |
| §15.1 | Naming the item is the approval, for now |
| New | The item, the protocol, the two config places, and what agents find |

"Agents MUST NOT touch issues" stays word for word.

## 7. What comes after

- Approval by label, and with it runs that start by themselves and a claim on the item (B-514).
- Jira or Plane.
- Following a pull request to report the merge (B-511).
- Choosing a graph from an item's type or labels (B-512).
- Proposals that arrive as items (B-515).
- Multi-leaf chains report each leaf's pull request. The move to `done` waits for the last one.

## 8. Open questions

- Whether Ouroboric's own tracker stays `backlog.md`. Decided later, on experience with the layer.
- Whether one file for each item would serve `backlog.md` better, since two branches can take one number.

## 9. Success

- Ouroboric starts a run with `ygg run --item B-nnn`, and the item's stage and comment follow the run.
- The same commands work on a GitHub repository and on a beads database by changing config only.
- An adapter written outside our repos passes the suite and works with no change to `ygg`.
- No tracker credential is in a sandbox, a run folder, a log or the project.

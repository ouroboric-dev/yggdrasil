---
title: The run view's dashboard gets usage below the run and routes that approve and reject
status: implemented
date: 2026-12-19
related: [delta.md, tasks.md, ../../../specs/2026-12-09-graph-editor-watch.md, ../../../backlog.md]
style: direction
---

# Change proposal: the data and the writes the new run view needs

## Bottom line

The new run view (Odin `internal/graphserve/runpage`, behind `--new-page`, built 2026-12-18 and 2026-12-19) is on its
final shape, and two things in it do not work because the engine gives it nothing to work with:

1. **The Cost column is a dash on every row but the Total.** The `ygg.run-view/v1` contract carries `usage` for the
   whole run only (B-486). The ledger has the numbers for each session; the reader does not sum them.
2. **Approve and Reject send nothing.** Every route of the server is a GET (B-485). A person who reads a gate on the
   page still goes to `ygg approve` or `ygg reject --reason`.

This change gives the page a `usage` under the run, in the contract and in the reader, and two POST routes that do what
the two commands do. It changes the page by four lines: the Cost cell, and the decide box's two buttons. It adds no
column. A third gap, a node for a loop's implementer and checks (B-484 part 2), is the data the Cost and Time cells of a
loop's rows need, so it goes first and is a task of this change.

## What the page needs, read from the shipped build

| Cell of the table | Gets it from | Today |
| --- | --- | --- |
| Time, a stage, task, node, reviewer | `time` of the view's nodes, items, tasks | works |
| Time, a loop's implementer and checks | none: the loop has no node for either | dash (B-484 part 2) |
| Rounds | `loop.attempt`, `returns` | works |
| Cost, every row | none below `run.usage` | dash (B-486) |
| Total time, Total cost | `run.time`, `run.usage` | works |
| Approve, Reject | none: no write route | sends nothing (B-485) |

The page has no Turns or Tokens column, and the founder says the design is on its final version. So this change adds no
column. The contract carries `turns`, tokens and `compactions` because they are fields of the same `Usage` that holds
the cost, and a second contract change later to add them would cost more than the fields do now.

## What changes

1. **A node for a loop's implementer and checks** (B-484 part 2): `<loop>-implementer` and `<loop>-checks` in the run
   view, with `state`, `time`, `runs` and `last`, as the reviewers have. The page's `loopParts` stops guessing.
2. **`usage` under the run** (B-486): an optional `usage` on `RunViewRun`, `RunViewNode`, `RunViewItem` and
   `RunViewTask`, from the ledger's session events. The page draws it in the Cost cell.
3. **`POST api/approve` and `POST api/reject`** (B-485): each starts the matching `ygg` command as a detached
   process, answers 202, and the page reads the new state from its next poll.

## The routes

| Route | Body | Answers |
| --- | --- | --- |
| `POST /g/<key>/api/approve?run=<id>` | `{"gate": "<node>", "note": "<text>"}` (`note` optional) | `202 {"run","gate","started"}` |
| `POST /g/<key>/api/reject?run=<id>` | `{"gate": "<node>", "reason": "<text>"}` | `202`, or `422` with no reason |

Both answer `409` when the run has no gate waiting, when the named gate is not the pending one, or when a process holds
the run's lock (the second of two answers to one gate). Both answer `403` to a request from another origin or with no
`application/json` body, and `404` to an unknown run.

## Decisions

**Proposed**, each for the founder's review. The founder agreed to all of them on 2026-12-19, including the two that were open:

- **A detached process, not the engine in the request.** `advance` walks a run for hours; a request cannot wait for it,
  and a server that ran the engine in-process would own the run's lock and die with the page. The route runs the
  `ygg` binary that serves the page, with the project and the run, and returns.
- **The server never decides a gate on its own.** It names the gate in the request, and the page sends the one it shows.
  A late click on a gate that has moved on is refused, so it is never applied to the next gate.
- **Where the process's output goes** (decided): a file in the run's folder, such as `answer-<gate>.log`, which the run view
  reads and shows under the decide box while the process runs and after it fails. The alternative is to discard it
  and rely on the ledger. The ledger holds the run's events but not a refusal that happens before the first one (a
  held lock, a bad flag), so this proposal asks for the file.
- **Whether the process outlives the server** (decided): the proposal says it does (its own process group), because a run
  that stops when the page closes would surprise the person who clicked Approve and left. The cost is a process the
  page cannot stop; the page already offers no stop or resume.
- **Local only.** The page is served on this machine only, as the watch design settled for its first version. The
  routes add the same-origin check because a form on another site must not be able to approve a gate. A server other
  machines reach is a separate decision (watch design §3, B-242's open question), and so is B-037's "who approved".
- **Usage from the ledger, not from `run.json`.** `run.json` holds the run's total only. The ledger holds each
  session's, and a resume replays its lines, so the reader counts a session once by its `seq`.
- **Local sessions keep the ledger's cost.** `local_sessions` is part of the usage, as `ygg metrics` has it. A local
  session keeps the cost its line gives (0 for a model with no bill), so the rows add up to `ygg metrics`.

## Goals, non-goals and anti-goals

**Goals.** Every row of the stages table that has a session shows its cost; the nodes add up to the run's total. A person
approves or rejects a gate from the page with the same effect as the command.

**Non-goals.** A Turns or Tokens column, a chart, or any change to the page's layout. Stop, resume or retry from the
page. A server for other machines. Who approved (B-037). The loop's per-attempt usage (the run keeps it in `runs`, so it
can be read later without a new contract).

**Anti-goals.** A route that approves without naming the gate. A route that rejects without a reason. A second
detached process on a gate that one holds. A page that holds a rule: the arithmetic stays in Go, as the watch design
requires.

## Risks

- **The ledger does not place every session** (`unplaced` lines, B-312's shared node ids). The view counts them in a
  line of their own, and a test holds the sum of the parts to the run's total, so a drift shows.
- **A published contract changes.** The fields are optional and additive, so an older page reads a newer view. A
  newer page reads an older view as it does today: a dash.
- **A write route in a read-only server.** The watch design says "the page changes nothing". This change removes that
  sentence for these two routes and for nothing else; the delta says so, and a test lists the routes that write.

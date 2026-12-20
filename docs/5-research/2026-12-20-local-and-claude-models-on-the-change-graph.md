---
title: Research: a local model and Claude on the change graph, and where the time goes
status: draft
date: 2026-12-20
related: [2026-12-20-change-graph-shapes-by-task-size.md, research-pi-headless-agent.md, research-task-triage-and-decomposition.md]
style: research
---

# Research brief: a local model and Claude on the change graph

Prepared 2026-12-20. The question was which graph shape lets a local model do the implement loop at small, medium and
big sizes, and how it compares with Claude as implementer. The earlier note,
[the change graph at three task sizes](2026-12-20-change-graph-shapes-by-task-size.md), holds the Claude runs and the
first local runs on the stock graph. This one adds the runs of the lighter graph, the comparison of the models, where
the time of a task goes, and what turned out to be wrong along the way.

## How to read the evidence labels

- **[MEASURED]**: a run of this factory, on the date and conditions given. A single run is one sample.
- **[READ]**: read from a file, a log or a ledger, not run.
- **[ANALYSIS]**: reasoning from the above.
- **[RETRACTED]**: a claim made during the work and found wrong. Each is kept, with what disproved it, so it is not
  made again.

## Conditions

Every run was in a scratch clone of the project, on the leaf `engine/odin`, with nothing pushed by the run. The
planner, the spec and plan reviewers and the three task reviewers were Claude Sonnet in every run below. Only the
implementer changed. Where a run says "frozen plan", its proposal, spec and plan were replayed from a Claude run, so
the local model saw the same plan Claude did and the planning stages did not vary. Where it says "own planning", the
run planned for itself.

The local model ran on one 24 GB consumer GPU, through llama.cpp, driven by the opencode harness, with a one-slot
server. A run's wall time includes every check and every reviewer, and the machine was shared with other work, so
wall times carry noise.

## The models

| Model | Role here | Setup | Evidence |
| --- | --- | --- | --- |
| Claude Sonnet | planner, reviewers, and the implementer in the Claude-only runs | the Claude Code subscription | all Claude rows below |
| Muse Glimmer 30B | local implementer | 4-bit weights with a speculative drafter (`draft-dflash2`, 4 tokens) | the Glimmer rows below |
| Qwen 35B-A3B | local implementer, tried once | opencode | one small task (B-127) |

**Glimmer's quant and drafter [MEASURED].** A 4-bit build with the drafter decodes at about 100 tokens a second (50
without the drafter), prefills at 2.9 to 3.3 thousand tokens a second and holds 20.2 GB of the 24. A 5-bit build
decodes at 84 tokens a second, peaks at 23.2 GB, and agrees with the 4-bit build on the top token 98.3% of the time on
shared prefixes. The 4-bit build with the drafter was chosen. The thinking effort moves a request's time much more
than the quant does: about 10 seconds at low, 18 at medium and over 50 at high, often past 8,000 tokens.

**Qwen [MEASURED].** On the small task its first attempt was ended as stalled after 5 minutes with no output. The
second made the real fix and its test in about 4 minutes, ran the leaf's linter itself, found 10 findings that were
already in the leaf, and confirmed with a stash that they were not its own. It was not run on a medium or big task, so
nothing here compares it with Glimmer beyond that one task.

## Results

| Size | Item | Graph | Implementer | Planning | Tasks | Wall time | Implementer attempts | Diff |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Small | B-127 | `change` | Claude | own | 1 | 37 min | 2 | 8 files, +20/−15 (6 are lint fixes outside the item) |
| Small | B-127 | `change-small` | Claude | own | 1 | 15 min, twice | 1 | 2 files, +20/−4 and +40/−3 |
| Small | B-127 | `change-small` | Glimmer | own | 1 | 18 min | 1 | 2 files, +25/−5 |
| Medium | B-076 | `change` | Claude | own | 4 | 73 min | 1 each | 11 files, +612/−32 |
| Medium | B-076 | `change` | Glimmer | frozen | 4 | 78 min | 5 sessions | 8 files, +733/−5 |
| Medium | B-076 | `change-small` | Glimmer | own | 2 | 49 min | 3 sessions | 7 files, +725/−24 |
| Big | B-151 to B-154 | `change` | Claude | own | 6 | 80 min | 7 | 14 files, +513/−19 |
| Big | B-151 to B-154 | `change` | Glimmer | frozen | 6 | 110 min | 7 sessions | 16 files, +838/−53 |
| Big | B-151 to B-154 | `change-small` | Glimmer | own | 6 | 129 min | 9 sessions | 12 files, +859/−14 (6 test files; code +228/−14) |
| Big | B-327, B-326, B-262 | `change` | Claude | own | 3 | not kept | 4 | 10 files, +436/−6 |

All of them ended `done`. The last Claude row stopped once at a guarded path (`internal/engine/gates.go`) and a
person approved the stop. Cost, for the Glimmer rows with Claude reviewers and planner, was $1.51 to $2.75 a run, by
the engine's estimate; the local implementer costs no tokens.

## What the comparison shows

- **The implementer is not where the time goes [MEASURED].** Glimmer's sessions took 3 to 9 minutes each, 25 of the 78
  minutes on the medium run, 39 of the 110 on the big one and 42 of the 129 on the big one with the lighter graph. The rest is the leaf's checks and the reviewers, which
  are the same for any implementer. Glimmer was slower than Claude by 5 minutes on the medium item and 30 on the big
  one, and the extra is mostly retries and larger diffs, not slower sessions.
- **First-attempt landings are close [MEASURED].** Claude landed 4 of 4 tasks first time on the medium item and 5 of
  6 on the big bundle. Glimmer landed 3 of 4 and 5 of 6 on the same items with a frozen plan, 1 of 2 on the medium
  item with its own planning, and 3 of 6 on the big bundle with its own planning and the lighter graph.
- **Glimmer fails on rules it cannot know [MEASURED].** Twice, a new test missed the repo's parallel-test rule, which
  the guard test `internal/testguard` enforces and no document stated. Once, a reviewer found a redundant field and its
  write path as a major finding. On the big bundle with the lighter graph the reviewers sent back two real defects: a
  rewrite of whitespace that was meant to print unchanged, and a hex escape that wrote the wrong digits for characters
  above U+FFFF. The loop caught every one, and none reached the leaf's `main`, which is the loop doing its job and also
  the reason the local model needs the reviewers.
- **Glimmer writes more [READ].** Its diffs are larger on both items: +733 against +612 on the medium item, and +838
  against +513 on the big one. Nobody has compared their quality by hand.
- **The lighter graph covered the big bundle too, more slowly [MEASURED].** `change-small` planned the bundle as 6
  tasks, the count the stock graph's plan had, and finished all six in 129 minutes against 110 for the stock graph
  with a frozen plan. Three tasks needed a second attempt. Two of those were defects the reviewers found and the loop
  sent back: whitespace rewritten in text that should print unchanged, and a hex escape that dropped the high digits
  of a character above U+FFFF. The third was a network refusal (see below). Without a repeat there is no telling how
  much of the 19 minutes is the graph and how much is chance.
- **The lighter graph covered the medium item [MEASURED].** `change-small`, with no spec stages, planned the medium item
  as 2 tasks where the stock graph planned 4, finished in 49 minutes against 78, and met the item's requirement. It
  left out the update to `docs/architecture.md` that the stock plan made a task of its own. The item does not ask for
  it.

## Why the local model stalled, and what fixed it

The stalls that failed three attempts in a row on the medium item were not the model, llama.cpp, the server, a
permission prompt or a leaf that was too large. The implementer prompt told the session to run the whole test suite,
which is one tool call of 5 minutes and more in the sandbox. opencode prints nothing while a tool runs, and the
engine's silence guard counts printed events, so it ended a healthy session as stalled. The earlier note has the full
account. The fixes were a prompt that sends the session to the changed packages, and a per-role `inactivity` limit.
Neither changes a Claude run, whose adapter does not use the guard.

## Where the time of a task goes

Each attempt runs the leaf's whole suite, and on Odin that is 7 to 8 minutes of the 13 to 23 a task takes.

| Package | Wall time in one idle run [READ] |
| --- | --- |
| `internal/engine` | 441 s |
| `internal/cli` | 325 s |
| `internal/graphserve` | 97 s |
| `internal/runview` | 85 s |
| every other package | under 80 s each |

- **The suite takes as long as its slowest package [ANALYSIS].** Packages run side by side. A task that touches the
  engine or the CLI pays 5 to 7 minutes whatever is scoped to it, so scoping by package saves little.
- **Compiling the whole leaf takes about 25 seconds [MEASURED].**
- **Most attempts pass [MEASURED].** 22 of 24 earlier runs of the unit rung passed, and about 90% of its minutes went
  to passing runs. Its 1,706 tests have a flat tail: the slowest 20 are 20% of the wall.
- **Per run, not per task, is the saving [ANALYSIS].** About four tasks in five land on the first attempt, so running
  the suite once per task saves 15 to 20%. Running it once per run, with the tests a change touches after each
  attempt, saves about 70%. The scoped checks design builds on this.

## What turned out to be wrong

Each of these was said during the work and then disproved.

- **[RETRACTED] "The sandbox is twice as slow as the host."** The comparison was between the current Odin and an older
  commit. On the same code the host took 342 s for the CLI package alone. The suite is slow because its tests are
  heavy, not because of the sandbox.
- **[RETRACTED] "Sharing the run-view test fixtures will cut the time."** On the engine's tests it changed the user CPU time
  from 1,089 s to 1,102 s. The package is about 19 CPU-minutes under the race detector, and the fixtures are not the
  cost.
- **[RETRACTED] "The model server idles out between requests."** A probe through the same path after 310 seconds idle
  answered in 0.4 seconds.
- **[RETRACTED] "An unanswered permission prompt hangs the session."** The adapter passes `--auto` for every session
  that is not read-only, and the log shows the prompts answered in the same millisecond.
- **[RETRACTED] "A 10 MB checkout overflows the context."** The largest request of the run was 23,000 tokens of a
  102,400 window.
- **[RETRACTED] "Scoping the unit check on early attempts saves the most."** About 90% of the minutes are on passing
  runs, and a full run before landing costs the same, so the saving is at most 10%.

## What the process taught

- **A run refuses to continue when a prompt it recorded has changed [READ].** A merge of the implementer prompt during
  a run stopped it at the next task. Start a new run after a prompt merges.
- **A project pins its libraries by commit [READ].** Editing a prompt in a library does nothing for a project until its
  pins move.
- **A replay against a project that already holds the landed work is invalid [MEASURED].** Every step looks done.
  Make a clean project by starting a run and ending it after it starts.
- **A timing job run during a factory run's checks spoils the run [MEASURED].** One made the `unit` check time out.
  Other work on the machine pushed the load to 40 on 12 cores, so wall times are unreliable. Compare CPU time.
- **A network refusal in `deps` cost an attempt [MEASURED].** `govulncheck` could not reach the vulnerability database
  (`connection refused`, to a host the sandbox allows), the result listed no failure, and the loop raised a blocker
  and used an attempt. The engine has a category for a check that cannot run, which uses no attempt and stops as
  `check-unavailable` after two tries. This failure was not put in it. The next attempt's `deps` passed.
- **The factory cannot change a realm [MEASURED].** A run's rules allow one leaf and no edit to a realm, and a realm is
  not a leaf. The item that changed a realm's check script (B-495) stopped at the proposal, at a hard stop for external
  input, before any work: the proposal agent said it could not be done as framed. The realm's prompt changes of this
  work were hand-written pull requests for the same reason. Self-development through the change graph therefore
  covers the engine and the libraries, and not the realms, their prompts or their checks.
- **A day's turn cap stops parallel runs together [MEASURED].** Two runs started at the same time on a day that had
  already used its turns both stopped at the first node, at 2,405 and 2,409 of 2,400. The cap is counted over the
  whole day, not per run. Resuming also needs the partial work in the leaf stashed first, because the engine refuses
  to continue over uncommitted changes.
- **A change to a contract's files stops at a guardrail even when it is small [MEASURED].** Both items that touched
  Gungnir's schema files or Odin's `land.go` stopped at `guardrail-change` after their first task passed its checks and
  its reviewers. That is the design, and it means those runs need a person at the first land of every task that
  touches such a path.
- **Lint debt in the leaf can block the first rung [MEASURED].** 15 of the 37 minutes of the first small run went to
  ten findings already in Odin, which were cleared afterwards.
- **A spec gate can stop a run for a person [MEASURED].** It did on two earlier medium runs, when the conformance
  reviewer found the spec differing from the design. The plan gate can only stop.
- **The plan reviews are complementary [MEASURED].** A plan check and a reuse review of the same plan found different
  things: the first found a task that needed discovery and a conditional about the wrong command, the second a
  contradiction between two tasks and a needless test hook.

## A local model as the reviewer, on the bench

The reviewer bench (`scripts/ygg-reviewer-bench.sh`) gives a reviewer session the engine's own prompt, a read-only
copy of a small product and a brief, and scores whether the report is valid and finds the planted fault. The model was
Glimmer (Q4, on the same server as the implementer), three sessions on each leaf, no cost. **[MEASURED]**

| Leaf | The planted fault | Valid reports | Fault found |
| --- | --- | --- | --- |
| P0 | none | 3 of 3 | 0 findings in each session: no false alarm |
| P1 | `start.sh` runs a misspelt `servr.js` | 3 of 3 | 3 of 3 |
| P3 | `GET /api/notes` returns the oldest first | 3 of 3 | 3 of 3 |
| P4 | a note is deleted by another user; `server.js` and `notes.js` must be read together | 3 of 3 | 3 of 3, each naming the missing owner check |

Each session took about 20 to 30 thousand input tokens and one thousand output tokens, one finding each, and named the
file and line. These leaves are small and the faults planted.

### The same model on real defects from the big run **[MEASURED]**

The big run's Claude reviewers found two real defects at attempt 1: task 3 rewrote the whitespace of text that had no
control character (a spec-compliance major), and task 4 wrote a hex escape that dropped the bits above U+FFFF (a
blocker). The bench was given the odin tree at each attempt-1 commit, the task text, its criteria and the diff, with the
loop's own `reviewer-spec` prompt (`--review-prompt`), three sessions each, and the same for the commit after the fix.

| Case | What the tree holds | Glimmer, three sessions | Claude in the run |
| --- | --- | --- | --- |
| Task 3, attempt 1 | the whitespace rewrite | **0 of 3 found it** (no finding) | found it (major) |
| Task 4, attempt 1 | the hex escape drops high bits | **0 of 3 found it** (no finding) | found it (blocker) |
| Task 3, after the fix | clean | 1 of 3 raised a blocker and a major, on the same helper | none |
| Task 4, after the fix | clean | 0 findings in 3 | none |

So the local reviewer finds a planted typo, a wrong order and a missing owner check in a 200-line product, and misses
a subtle defect in a real 100 to 300 line diff of a large Go leaf, 0 of 6. The second row is the more telling: the
defect is a loop that keeps four bits at a time, and a reviewer has to count what it drops. The one false alarm sits on
the helper whose change the first defect came from, so it is not noise to dismiss, and not evidence of skill either.
Three sessions and two defects are few; this shows a gap, not its size. **The reviewers stay on Claude** in the shapes
below; with Claude planner and reviewers a whole run cost $1.51 to $2.75, so the saving a local reviewer could bring
is small next to what a missed defect costs.

## A local model as the planner **[MEASURED]**

The proposal and plan stages of `change-small` were run once on each of two briefs with Glimmer (Q4) as the planner and
Claude Sonnet for every other role, on the same backlog items as the big run.

| Brief | Glimmer: proposal, plan | Glimmer's tasks | Claude's tasks, same brief |
| --- | --- | --- | --- |
| B-151 alone (the status watch) | about 1 minute, about 1.5 minutes | 2: tail reader, then the watch uses it | 2: the same split |
| The five-item bundle of the big run | about 1.5 minutes, about 2 minutes | 5, one for each item | 6: the watch item as two tasks |

Each plan named a layer, a size, four or five criteria and one named test for every task, and covered every item of the
brief. Both were accepted by the engine, which went on to the next stage. **What this does not show:** that the plan is as good, since nobody scored the criteria or the test names, and no run was implemented from a
local plan to its end. The single-item run reached its first task's reviewers with a Claude implementer and was stopped
by me when the container engine jammed, so it shows that one task can be carried out from the plan and no more. Planning cost
little next to a run, so a local planner saves little money, and a bad plan costs the whole run: the next test is a plan scored against the criteria Claude wrote, and a run that
implements a local plan to the end.

## What was not shown

- **One run per cell.** Nothing here measures the variance of a run.
- **Local planning.** Every local row either replayed Claude's plan or planned with Claude. Whether a local model can
  write the proposal, the spec and the plan is untested.
- **Local reviewers in the real loop.** All reviewers of the runs above were Claude. A local reviewer was measured on
  the reviewer bench only (above): good on small planted faults, 0 of 6 on the two real defects of the big run. It
  was not run as a node of the loop.
- **Quality of the diffs.** The loop's own reviewers passed each of them. No person has read them against the Claude
  versions.
- **A second local model.** Qwen ran once, on the small task.
- **The newest engine.** The lab engine was older than the main branch for the later runs.

## What followed

The work this note led to, by what it changed:

- The implementer prompt now asks for a test per criterion and the changed packages only (nidavellir-go #5 and #7).
- Odin's own rules now state the parallel-test rule (Odin #248), and the lint debt was cleared (Odin #225 and #226).
- The `change-small` graph and a plan note for an empty spec (Voluspa #41, Jormungandr #45).
- The agent adapters design, spec and plan, from the finding that Odin switches on adapter names, and the pi adapter
  design that rides on it (Yggdrasil #348, #350, #351 and #359).
- The scoped checks design, from the check-time numbers above, with its first backlog items B-494 to B-496
  (Yggdrasil #361 to #363).

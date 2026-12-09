---
title: The reviewers of one attempt run side by side
status: proposed
date: 2026-12-10
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-08-review-loop/proposal.md, ../2026-12-06-ui-design-per-screen/proposal.md, ../../specs/2026-12-09-process-library.md]
style: direction
---

# Change proposal: the reviewers of one attempt run side by side

## Bottom line

When an attempt's checks all pass, the loop asks all of its reviewers at once, each in a sandbox of its own, and
takes their reports in the graph's reviewer order. A round of reviews then lasts as long as its slowest reviewer,
not the sum of the three, and costs the same.

**The founder chose this on 2026-12-10**: "the reviewers of one attempt run side by side", with a sandbox for each
reviewer and no change to any guardrail. Results stay as they are for the same reports, and a resume asks only the
reviewers that have not answered. A quota still pauses the run, and an unreadable reviewer still escalates to a
person. One risk is new: near a dollar or token cap, the round can pass it by more than one session ("The budget of
a round", below).

## Why

- **Reviews take most of a task's wall time.** In the paid run of 2026-12-09/10, reviews took 375 minutes of wall
  time: spec compliance 146, simplicity 139, quality 90. The implementer took 86 and the checks 118.
- **Their order buys nothing.** Since 2026-12-08 every reviewer looks at every attempt whose checks pass, whatever a
  reviewer before it found (v0 spec §9.5; `odin/internal/engine/everyreviewer_test.go`). No reviewer's input depends
  on another's report: a reviewer is told the findings it raised itself (`Book.OpenFrom`) and the checks that
  passed. The book takes from a report only that reviewer's own findings (`jormungandr/review.go`, `Book.review`).
- **Today one reviewer can't run beside another.** Each command in a sandbox empties the container's HOME before it
  starts and kills every process in the container when it ends (`gleipnir/sandbox/driver.go:259-296`, `emptyHome`
  and `killAll`). Both are guardrails: what one session writes never shapes the next (decision 4), and nothing a
  command started outlives it. Three reviewers in the leaf's sandbox would wipe each other's HOME, and the first to
  end would kill the others. opencode makes it sooner: each session runs `opencode --version` through the same
  path at its start (`gleipnir/opencode/opencode.go:526`). The parallel fanout of the UI design avoids this with one
  sandbox per session (`odin/internal/run/sandbox.go`, `ScratchRunner`). This change does the same for reviewers.

## The round

1. **Who is asked.** When an attempt's checks all pass, every reviewer that has not answered this attempt
   (`State.Looked[rv] != Attempt`) is asked, at the same time. The inputs of each are taken at the start of the
   round: its own open findings and the checks that passed. They are the inputs it gets today.
2. **Nothing is taken while they run.** The loop changes no state until every session of the round has ended. Then
   it takes the answers one by one, **in the graph's reviewer order**, whatever order they ended in. The book and the
   ledger's finding lines are therefore the same as today for the same reports.
3. **An answer that can't be used** is handled as today, one reviewer at a time, in the graph's order. Such an answer
   can't be read, says `blocked`, drops a finding, closes one without proof, or comes from a session that failed. Its
   count in a row goes up and is saved, and the reviewer is asked once more on its own. Two in a row escalate as
   `reviewer-unreadable` or `reviewer-blocked`. Both are approval points, as today.
4. **When one reviewer ends the round**, the answers of the others are still taken in the graph's order. That
   reviewer may stop for a budget cap or a used-up quota, or escalate. The other answers were paid for, and a person
   who decides sees every finding. A reviewer after the one that ended the round is not asked again: its answer is
   taken when it can be used, or counted as one that can't, and it is asked again after the person's decision or the
   resume. **The round's outcome is that of the first reviewer, in the graph's order, that ended it.** So a cap
   still stops the run at `budget-cap`, a quota still pauses it, and an escalation still waits for a person.
5. **Any other error** ends the round at once, as today: an error of Odin's own, a failure of the infrastructure, or
   a run that was interrupted. The answers in hand are not taken; a resume asks those reviewers again.
6. **The escalation names its reviewer.** Today Odin names the reviewer it asked last (`loopSteps.asked` in
   `odin/internal/engine/loop.go`), which is wrong once three are asked together. The loop's outcome names the
   reviewer instead (`jormungandr.Outcome.Reviewer`).

Resume is unchanged. A reviewer whose report was taken for this attempt is not asked again
(`TestAResumeInTheMiddleOfARoundAsksOnlyTheReviewersThatHaveNotAnswered` and the tests beside it keep their meaning).
A ygg that is killed in the middle of a round loses the answers that had come in but were not yet taken. A resume
asks those reviewers again: at most two sessions repeated.

## A sandbox for each reviewer

**What it holds.** A reviewer's sandbox is a gleipnir sandbox (`gungnir.SandboxSpec`) with:

- `Name: review/<leaf>/<reviewer id>`, `Run` the run's id: the labels that let Advance, a resume and `ygg doctor`
  find it, as for every sandbox;
- `Leaf` and `GitDir` the leaf's, `Parent` the leaf's umbrella: the same layout, so a reviewer sees the same paths;
- **read-only**: a new field, `ReadOnly`, makes the driver mount the leaf `ro` as it already mounts the git dir. Today
  a read-only role is held by its adapter's tools and Odin's check after the session (`readOnly`,
  `odin/internal/engine/engine.go:579`). Both stay; the mount adds a third layer. gleipnir's `Validate` MUST refuse
  a read-only spec whose leaf mount is not `ro`;
- **no stack and no service**: `Stack` empty starts it on the factory layer, which holds the agent CLIs and
  `ygg-submit`, as a scratch sandbox does. A reviewer reads files: no adapter lets a reviewer run a command
  (opencode denies `bash`, claude-code allows `Read`, `Grep` and `Glob`);
- `Egress` the run's model APIs and nothing else (`Setup.Sandbox.Hosts`), and `Models` the run's model server, as a
  scratch sandbox.

Every command in it still empties its own HOME first and kills what it started when it ends. Nothing in gleipnir's
driver changes but the `ro` mount.

**Labels.** The leaf's sandbox mounts the leaf with `:Z`, a private SELinux label. A second container that mounts the
same folder with `:Z` relabels it, and on a host where SELinux enforces, the containers before it lose access. This
host has no SELinux; there the label is a no-op. On such a host, the review sandbox MUST mount the leaf and its git
dir with no relabel option, and run at the SELinux level of the leaf's work container (Q2).

**Its life.**

- **Started** the first time a reviewer is asked in a call of Advance, by a new `Run.ReviewRunner(ctx, repo,
  reviewer)`, on the `ScratchRunner` pattern: recorded in `State.Sandboxes` under its name, then a `sandbox_up`
  ledger line, then run.json saved. `State.Sandboxes` is a map by name: run.json gains no field.
- **Reused** across the attempts and the tasks of its leaf in that call of Advance: the leaf mount always shows the
  leaf as it is, the attempt's commit.
- **Stopped** with every other sandbox when Advance returns: at a gate, a pause, a cap, a failure or the run's end
  (`DownSandboxes`, `odin/internal/engine/engine.go:48`). A ygg that was killed leaves it up. The next open stops it
  (`odin/internal/run/run.go:1442`), and so does `ygg doctor`, by the run's label.
- **Asked in order too.** Past the line of the budget (below), the reviewers are asked one after another, each still
  in its own sandbox. The place a reviewer works never depends on the budget.

**What it costs.** One start per reviewer and leaf per call of Advance, not per round. I did not measure a start on
this machine, because a start changes the engine's state while a paid run uses it. From the code, a start is:

- `devcontainer up` of a compose project with two containers (the firewall and the work container);
- the firewall's rules;
- the proof that the network is closed, which waits three seconds for a dropped connection
  (`gleipnir/sandbox/driver.go:242`).

That is about 10 to 20 seconds, bounded by a timeout of two minutes with one more try (`UpTimeout`). The three start
side by side: Odin lets go of its lock while a sandbox starts. A task loop's round lasts tens of minutes, so a round
that starts its sandboxes pays well under 1% more. The other rounds of that Advance pay nothing. At rest each sandbox
is two idle containers. A run whose web and API leaves both have loops keeps up to six.

## Odin's side

- **One lock** guards what the sessions of a round share: run.json, the ledger, the usage, the attempts and the input
  files. It is the lock of the parallel fanout (`odin/internal/engine/fanout_parallel.go`, `fanPool` and
  `released`). A session holds it for everything but the wait for its agent, a retry's backoff and a sandbox's
  start, so Odin's writes are one at a time. The ledger is hash-chained, and stays so.
- **An input folder per reviewer.** A large input is written to `.ygg-inputs/`, which is emptied when a session's
  prompt is built and removed after the session (`odin/internal/engine/prompt.go:160-181`). Its file names collide
  between reviewers (each gets its own `open_findings`). Each reviewer gets `.ygg-inputs/<reviewer id>/`, pictures
  included (`screens.go:113`), and a reviewer's session empties and removes only its own folder. The folder is
  chosen per session. The name of the file inside it stays whatever the prompt code gives it, so the change
  composes with PL-T10's renaming (Coordination, below).
- **The read-only check sees no other reviewer's inputs.** Odin compares `git status --porcelain --ignored -uall`
  of the leaf before and after a read-only session (`engine.go:567-596`). Another reviewer's input files would show
  as a change by this one, a false policy violation. The check MUST leave out exactly the paths Odin wrote or
  removed for the other reviewers of the round, and nothing else. A file a reviewer writes anywhere else, its own
  input folder included, still stops the run at `policy-violation`. With the `ro` mount, a reviewer can't write at
  all.

## The budget of a round

- **The meter is asked before every session, as today.** No session starts once a cap is reached
  (`jormungandr/retry.go`, `Retrier.Do`).
- **Side by side only below the line.** The loop asks Odin before each round whether the reviewers may run
  together. Odin says yes only while every cap that is set is under 80% used, the line of the `budget_warning`
  (`odin/internal/engine/session.go`, `nearCap`): run and day, tokens and turns, and dollars when a role pays an API.
  Past the line the round asks its reviewers one after another, and a cap is passed by at most one session, as today.
- **The turns are shared, strictly.** A session's turns are bounded by what the caps still allow (`turnsFor`). Side
  by side, each session of the round reserves its bound while it runs, and the next one is given the turns left
  minus what is reserved. A session that would get no turn waits until one ends. Together they can't pass a turn cap.
- **The risk below the line, plainly.** A session's dollars and tokens are known only when it ends; no adapter can
  bound them before. Below the line, three sessions start together. A round that starts just under 80% passes a
  dollar or token cap if its sessions together spend more than the fifth of the cap that is left.

  Example: with a run cap of $20, a round may start at $15.99. It passes the cap if its three reviewers together
  spend more than $4.01. In order, the third reviewer would not have started once the first two had spent that.

  The day's cap follows the same rule with the day's figure. Today a cap is passed by at most one session. Side by
  side, below the line, it is passed by at most one round. The parallel fanout took a looser rule: it may pass a cap
  by up to `parallel` sessions, wherever the spend stands
  ([ui-design-per-screen](../2026-12-06-ui-design-per-screen/proposal.md)).
- **A quota** that one reviewer meets pauses the run after the round, as above. The other sessions usually meet it
  too; their answers are taken when they can be used.

## What it shows

- The ledger's finding lines (`finding_raised`, `finding_closed`, ...) of a round come in the graph's reviewer order,
  as today. Each line's content is unchanged. The order of the sessions' own lines (`node_started`,
  `node_finished`) follows time, as in a parallel fanout.
- A `sandbox_up` line for each reviewer's sandbox, and a `sandbox_down` line when it stops.
- The gate file of a `reviewer-unreadable` or `reviewer-blocked` escalation names the reviewer that escalated.

## What does not change

- The checks, their order, and when the reviewers look: only after every check passed.
- What a report may do, what blocks, and the later look's bound (§4.6).
- The bound on attempts, and the extra attempt of a first look on the last one (B-310).
- The approval points: `reviewer-unreadable`, `reviewer-blocked` and `budget-cap` stop the run as today.
- The sandbox's guardrails: every command still starts with an empty HOME and leaves nothing running, the firewall
  still denies by default, and Odin still checks a read-only session after it ends.
- The graph: no new field in the loop node or the loop part (the process library's §3.3 and §3.5).

## Open questions

- **Q1 A switch to keep the reviewers in order.** Recommended: later, as the engine switch `reviewers-in-order` in
  `jormungandr.Switches()`, which the process library brings (PL-T14) (SB-T07). Until then the reviewers always run
  side by side below the line.
- **Q2 SELinux.** On a host where SELinux enforces, the review sandbox can't share a `:Z` mount with the leaf's
  sandbox. Recommended: no relabel on its mounts, and the work container's level taken from the leaf's work
  container (`podman inspect`), proved on such a host before the first paid run there. Rejected: `label=disable` and
  a shared `:z` label, which both loosen the leaf's sandbox.
- **Q3 The line.** Recommended: 80%, the warning's line, so an operator who sees the warning knows the reviewers are
  in order from there. A lower line narrows the risk above and asks in order sooner.

## Coordination with the process library

The process library (another session, its PL tasks) changes some of the same Odin files.

- **PL-T10** changes `odin/internal/engine/prompt.go`: the file of a large input (`.ygg-inputs/<name>.md`, and
  `inputs/<name>.md` in a scratch folder) takes the input's name instead of its id. SB-T05 puts each reviewer's
  inputs in a folder of its own and leaves the file name to that code.
- **PL-T12** changes `odin/internal/run/run.go` (Options, Start, open and resume) and `odin/internal/run/state.go`.
  run.json gains `process_sha256` and `fingerprint`, both omitempty. SB-T04 adds `ReviewRunner` in
  `odin/internal/run/sandbox.go` and adds nothing to `run.go` or `state.go`.
- **The rule:** whoever opens a pull request second stacks it on the first's branch, and tells the other before
  opening it.
- **PL-T14** brings `jormungandr.Switches()` as an empty list. `reviewers-in-order` is added only once both changes are
  on `main` (SB-T07).

## How it is proved

- The loop's tests with scripted steps, for free (SB-T03): the reports are taken in the graph's order whatever
  order the sessions end in; a resume in the middle of a round; an answer that can't be used, asked again in order;
  a cap, a quota and an escalation in the middle of a round, with the others' answers taken and the first in order
  deciding the outcome; the outcome names its reviewer; in order when Odin says so; all under `-race`.
- gleipnir's tests of the generated compose file for a read-only spec, and `Validate` refusing one that mounts the
  leaf read-write (SB-T02).
- Odin's engine tests with a fake sandbox and scripted agents (SB-T04, SB-T05):
  - a sandbox per reviewer, started once, reused and stopped;
  - one reviewer's input files are not seen by another's read-only check;
  - a write by a reviewer still stops the run;
  - the turns are shared, and the round goes in order past the line;
  - the ledger stays a valid chain;
  - all under `-race`.
- The next paid build measures a round's wall time and each sandbox's start. It needs its own yes and cap (SB-T06).

## Size

Six pull requests:

- this folder;
- `gungnir` (S);
- `gleipnir` (S);
- `jormungandr` (M);
- `odin` twice: the sandbox per reviewer (M), then side by side (M).

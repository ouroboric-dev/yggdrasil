---
title: "The run waits, and an answer is bound to what was seen tasks"
status: accepted
date: 2026-12-28
related: ["proposal.md", "../../../1-product/design/2026-12-28-who-decides-at-a-gate-design.md"]
---

**Goal:** an answer counts for one stop and for what it showed (part A), and a run asks for its credentials once
(part B).

**Spec:** [the proposal](proposal.md), R1 to R14. Each part is useful alone and merged alone: A first.

**How it is built:** outside the factory, after the founder approved both documents. A task with code writes its named
test first and sees it fail on the parent commit. The commands of a leaf are `go test ./...` and `go vet ./...`, also
with `GOWORK=off`; a script's test is the file named in its task.

## Constraints of every task

- Tokens in tests are made up by the test. No agent reads a real one, a credentials file or an environment variable's
  value, and no test reads the environment or the command line of a process that it did not start.
- A test that looks for the made-up token also plants it in one place and finds it there.
- No test uses an engine or a network but T011. A test that starts a process signals only that process and its
  children, waits for them, and fails when one is left.
- No test sleeps for the time of a wait. The clock is a value that the test sets.
- A task that says **guarded** touches a path that a `guardrails.yaml` guards. Its pull request says so in its first
  line. No task takes an entry off such a list.
- Every top-level test in Odin's `internal/cli`, `internal/run` and `internal/engine` starts with `t.Parallel()` or
  carries `// serial: <why>`.
- A behaviour change carries its lines of the leaf's architecture page in the same pull request.

## The tasks at a glance

| Task | What it gives | Depends on | Guarded | Pull request |
| --- | --- | --- | --- | --- |
| T001 | Gungnir: `seen` | nothing | yes | A1, Gungnir |
| T002 | a stop records what it showed, and an answer needs its code | T001 | yes | A2, Odin |
| T003 | the run page and the status give the code | T002 | no | A2, Odin |
| T004 | the company's scripts pass the code | T002 | no | A3, ouroboric |
| T005 | the umbrella takes A | T003, T004 | no | A4, yggdrasil; then the pin |
| T006 | Gungnir: `wait` | T001 | yes | B1, Gungnir |
| T007 | the holder can be sealed and asked | nothing | no | B2, Odin |
| T008 | the mailbox and the wait, in one process | T003, T006, T007 | yes | B2, Odin |
| T009 | the second process, the follower and the signals | T008 | yes | B2, Odin |
| T010 | who waits, `run stop`, and the status | T009 | no | B2, Odin |
| T011 | the check on a real terminal and tool call | T010 | no | **a person** |
| T012 | the umbrella and the company take B | T011 | no | B3 yggdrasil, B4 ouroboric |

**In parallel:** T004 beside T003; T006 and T007 beside part A. The rest is in the order of the table. A3 merges before
A4, and works with the old pin.

## Part A: the bound answer

### a-run-that-waits-T001: Gungnir names what was seen

- **Acceptance criteria:**
  - [x] A `gate_approved` and a `gate_rejected` may hold `seen`: a code of 8 hex digits, a list of kind, name and hash,
        and the hash of what was given. So may a `part_merged` and a `part_live`, which an answer at `part-done` writes. No
        other event may.
  - [x] The run view's `waiting` may hold `seen`. Old ledgers and views read as before.
- **Requirement:** R3, R4
- **Named test:** the schema's tests of events and of the run view, new cases
- **Files:** `event.go` (at the root), `schema/run_view.go`, `schema/ledger-event.schema.json`, `schema/run-view.schema.json`
- **Shown by:** `go test ./...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** S
- **Depends on:** nothing

### a-run-that-waits-T002: a stop records what it showed, and an answer needs its code

- **Acceptance criteria:**
  - [x] The five places that make a stop (two in `gates.go`, `escalation.go`, `contractdispute.go`, `parts_wait.go`)
        call one helper before they write their file. A test fails for a function that sets a run to stopped without it.
  - [x] A table test has each kind of stop. Each records the hashes and commits of R1, and every command that is
        printed for it has the code: the terminal, the gate file, the part file, `ygg run review` and its page.
  - [x] `approve` and `reject` with no code, a wrong code and the code of an earlier stop are refused, and `run.json`
        and the ledger are byte for byte as before. No source runs and nothing is sent, also with a tracker update kept.
        The message names `ygg view status` and not the current code.
  - [x] The same answer twice is refused the second time, also when the run stops again at the same node. At
        `part-done`, the same note twice: the second is refused and there is one `PartTry`.
  - [x] A changed gate file, output, published file and leaf commit each refuse the answer, and the message names it.
  - [x] A part file that `ygg` rewrote is taken.
  - [x] A publish node records path and SHA-256 of each file it writes.
  - [x] `resume` keeps the code. After a change it names the change and there is a new code; for a changed typed output,
        a moved leaf or a gate file that is gone it refuses and says to put it back. A stop of an older `ygg` takes no
        answer until a `resume` recorded it.
  - [x] Each line that an answer writes holds `seen`, with no name of a person, an account or a machine: `gate_approved`,
        `gate_rejected`, and at `part-done` each `part_merged` and `part_live`, also when the run stays there.
- **Requirement:** R1, R2, R3
- **Named test:** `internal/engine/seen_test.go`: `TestAStopRecordsWhatItShowed`, `TestEveryStopHasARecord`;
  `internal/cli/seen_test.go`: `TestAnAnswerNeedsTheStopsCode`, `TestAnAnswerSentTwice`, `TestAChangedDocument`,
  `TestARefusalRunsNoSource`
- **Files:** `internal/engine/seen.go` (new), `gates.go`, `escalation.go`, `contractdispute.go`, `parts_wait.go`,
  `parts_start.go`, `parts_answer.go`, `publish.go`, `internal/run/state.go`, `internal/cli/cli.go`,
  `internal/cli/review.go`, `internal/gate/uireview/page.js`
- **Shown by:** `go test ./internal/engine ./internal/cli ./internal/gate/uireview`
- **Layer:** engine/odin
- **Guarded:** `internal/engine/gates.go`, `internal/gate/**`
- **Size:** L
- **Depends on:** a-run-that-waits-T001

#### What the plan says

The code is made first, from values that no file holds; the gate file is written with it; the hashes are taken then, and
saved in the same `Save` as the stop. The helper takes the time of the stop itself and keeps it in the record. The
revision is a number in the record, raised by each answer that is taken, in the `Save` of its effect, and by a `resume`
that recorded a change. A command that waits to be printed (`Wait.Do`, `State.Command`) gets the code where
it is printed. The check before the run is opened reads `run.json` and the files and writes nothing. Tests that answer
today get the code from the output, as a person does.

### a-run-that-waits-T003: the run page and the status give the code

- **Acceptance criteria:**
  - [x] The view gives `waiting.seen`. The page's approve and reject send it, and the server passes it on.
  - [x] A page that was loaded at an earlier stop is refused with 409 and `earlier_stop`, as today.
  - [x] `ygg view status` prints the code with the stop.
  - [x] `--expect-stop` is gone from the command and from the architecture page.
- **Requirement:** R2, R4
- **Named test:** `internal/graphserve/write_test.go` and `internal/runview`, the cases of `--expect-stop` rewritten;
  `internal/cli/seen_test.go`: `TestStatusGivesTheCode`
- **Files:** `internal/graphserve/write.go`, `internal/graphserve/runpage`, `internal/runview/view.go`,
  `internal/cli/cli.go`, the status
- **Shown by:** `go test ./internal/graphserve ./internal/runview ./internal/cli`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** a-run-that-waits-T002

### a-run-that-waits-T004: the company's scripts pass the code

- **Acceptance criteria:**
  - [x] `ygg-gate-pack.py` prints the code of the stop it read. `ygg-gate-send.sh` passes that one, and not one that it
        reads when it sends. The skill `ygg-gates` says so.
  - [x] `ygg-proof-run.sh --approve` and `--reject` take `--seen` and pass it.
  - [x] `experiment-frozen-task.sh` takes the code from the source run's stop for its approval of the spec gate.
  - [x] Each passes `--seen` when the stop printed one, so it works with the old pin.
- **Requirement:** R2
- **Named test:** `scripts/tests/ygg-gate-send.test.sh`, `ygg-gate-pack.test.sh`, `ygg-proof-run.test.sh`,
  `experiment-frozen-task.test.sh`
- **Shown by:** the four tests
- **Layer:** ouroboric (`scripts/`, `.claude/skills/ygg-gates`)
- **Size:** S
- **Depends on:** a-run-that-waits-T002

### a-run-that-waits-T005: the umbrella takes A

- **Acceptance criteria:**
  - [x] The smoke scripts that answer, and `scripts/lib/smoke-change-parts.sh` (its two `part-done` approvals), take
        the code from the printed command, and their tests with a fake engine pass.
  - [x] The v0 spec §7.2 reads as R13, and the how-to says what `--seen` is.
  - [x] The pointers of Gungnir and Odin move, and the lint of the repository passes.
  - [x] After the merge, an agent opens the pull request that moves ouroboric's pin. The founder merges it.
- **Requirement:** R13
- **Named test:** the smoke scripts' tests
- **Files:** `scripts/ygg-smoke-*.sh`, `scripts/lib/smoke-change-parts.sh`, the v0 spec, `docs/3-using`
- **Shown by:** the pull request
- **Layer:** the yggdrasil umbrella
- **Size:** M
- **Depends on:** a-run-that-waits-T003, a-run-that-waits-T004

## Part B: the run that waits

### a-run-that-waits-T006: Gungnir names how long to wait

- **Acceptance criteria:**
  - [ ] A factory config may hold `wait:`, a duration or `0`. A negative one and a word are refused.
  - [ ] The run view's `waiting` may hold `until`. Old configs and views read as before.
- **Requirement:** R10, R12
- **Named test:** the schema's tests of the factory config and the run view, new cases
- **Files:** `schema/factory.go`, `schema/run_view.go`, `schema/factory.schema.json`, `schema/run-view.schema.json`
- **Shown by:** `go test ./...`
- **Layer:** engine/gungnir
- **Guarded:** `schema/**`
- **Size:** S
- **Depends on:** a-run-that-waits-T001

### a-run-that-waits-T007: the holder can be sealed and asked

- **Acceptance criteria:**
  - [ ] After `Seal`, a credential whose command has answered is given as before, and no command starts.
  - [ ] `CanGive(config, roles, trackers)` says whether everything that is needed can be given with no command run: each
        source is the one the holder was made from, and has answered or is a variable that is set. An added role and an
        added tracker each give "no".
- **Requirement:** R6, R9
- **Named test:** `internal/credentials/holder_test.go`: `TestASealedHolderRunsNothing`, `TestCanGive`
- **Files:** `internal/credentials/holder.go`
- **Shown by:** `go test ./internal/credentials`
- **Layer:** engine/odin
- **Size:** S
- **Depends on:** nothing

### a-run-that-waits-T008: the mailbox and the wait

- **Guarded:** `internal/lock/**`, one function added
- **Acceptance criteria:**
  - [ ] Three approval points, answered with no terminal: one source run in all.
  - [ ] Each rule of R8 has a case: a link, a folder, one too large, a second answer, a
        leftover. `--config`, `--mode` and the `part-done` flags arrive.
  - [ ] A refused answer returns 2, and the process still waits.
  - [ ] The end of the time and an answer, run against each other 1,000 times: each time the answer has a result or the
        sender is told that it was not taken. None is run twice.
  - [ ] A raised cap in the config lets a `budget-cap` stop go on.
  - [ ] An added role, an added tracker and another build give the run back. A sender that cannot get the credentials
        says so, and the process still waits.
  - [ ] A sender that is given the run back, `resume` and `retry` use one handover: credentials with no mailbox lock
        held, then the lock and the check, then the end of the process. A `resume` whose source fails leaves the process
        waiting. A second waiting process does not start.
  - [ ] A handover while an answer is pending, and one while the process is about to take an answer: no deadlock, and the
        answer has a result or its sender is told that it was not taken.
  - [ ] It ends: at the time by a clock that jumps, when the stop or the folder is gone, when the run is done, failed or
        paused.
  - [ ] While it waits, `ygg run push`, `rm`, `clean`, the save of `ygg run review` and a second run find no lock held.
  - [ ] No file of the run's folder holds the made-up token.
- **Requirement:** R5, R8, R9, R10, R11
- **Named test:** `internal/waiter/waiter_test.go`: `TestTheMailbox`, `TestAnAnswerAndTheEnd`, `TestItEnds`;
  `internal/cli/waiter_test.go`, which has a real run: `TestOneSourceRun`, `TestItGivesTheRunBack`,
  `TestWhatWorksWhileARunWaits`
- **Files:** `internal/waiter` (new), `internal/cli/cli.go`, `holder.go`, `runitem.go` (the waiting process sends the
  kept update of a tracker, so an answer asks for no token)
- **Shown by:** `go test ./internal/waiter ./internal/cli`
- **Layer:** engine/odin
- **Size:** L
- **Depends on:** a-run-that-waits-T003, a-run-that-waits-T006, a-run-that-waits-T007

#### What the plan says

The waiting process keeps the holder and drops the rest of the command: each answer is run by a new `command` with that
holder and no config learned, so every config is read anew. It uses `internal/lock` for `waiter.lock` and the mailbox
lock. That package gains one function, which takes a lock file only when it is there, so that a sender makes nothing in
a folder that is being removed; nothing else in it changes. The sender makes paths absolute.

### a-run-that-waits-T009: the second process, the follower and the signals

- **Guarded:** `internal/lock/**`, what a process that is not dumpable does when it lets a lock go
- **Acceptance criteria:**
  - [ ] With `--wait`, the command returns 3 after the run is closed: an `approve` straight after finds no lock held.
        The process lives in a session of its own, and a caller that reads the output to its end returns.
  - [ ] A source that reads from the terminal is asked before the process leaves it. A refusal before that has the
        words and exit code of today.
  - [ ] The output files are opened when the run's folder is made, and closed while it waits.
  - [ ] SIGINT and SIGTERM to the follower and to a sender stop a working run. SIGHUP and SIGKILL leave it working.
        None ends a waiting one.
  - [ ] `kill -9` of the waiting process before it takes an answer: the sender withdraws its file, says it was not taken
        and returns 1. After it logged `gate_approved` and before it saved, and later in the run: the sender says that
        it may have been taken, to look first, and returns 1. It never sends again by itself. With the same command
        given again, the effects are counted: at most once, though the ledger can hold the event twice.
  - [ ] Both processes have a soft core limit of 0 and are not dumpable: the first before it makes the pipe, the second before
        the values are passed. The second start's environment holds one variable, which marks it, and `TZ` when it is
        set: the whole environment goes over the pipe. A made-up token is planted in a fixed variable and in one that a config
        names. It is in no argument and no file.
  - [ ] The second process closes the pipe before any source runs, and a source's command does not inherit it.
  - [ ] Either side ended before the values are passed: the other ends with a plain error, no value and no hang.
  - [ ] On a system where a process cannot be marked, no run waits, and `ygg` says so.
- **Requirement:** R6, R7, R8, R11
- **Named test:** `internal/cli/detach_test.go`: `TestTheRunIsNobodysChild`, `TestSignals`, `TestKilled`,
  `TestNotDumpable`, `TestThePipe`, each with the test binary started as `ygg`
- **Files:** `cmd/ygg/main.go`, `internal/cli/detach.go` (new), `internal/run/run.go` (a hook after `newDir`),
  `internal/credentials/holder.go` (the values come from the pipe), `internal/waiter`
- **Shown by:** `go test ./internal/cli -run 'Nobody|Signals|Killed|Dumpable|Pipe'`
- **Layer:** engine/odin
- **Size:** L
- **Depends on:** a-run-that-waits-T008

#### What the plan says

Go cannot fork, so a second start is the one way to run the sources on the terminal and to leave it afterwards with the
answers still in memory. Only `cmd/ygg` turns it on, as with `Unsetenv`, so `ygg bridge` and the tests of one process
start nothing.

No other program can see which files a process that is not dumpable holds open. So such a process empties its entry in a
lock file before it lets the lock go. Else a reader could not tell whether it still holds the lock. For every other
process `internal/lock` does what it did.

### a-run-that-waits-T010: who waits, `run stop`, and the status

- **Acceptance criteria:**
  - [x] A table test has each caller: a terminal, `--wait`, `--no-wait` on a terminal, no terminal, `ygg bridge` and a
        process of the dashboard. Only the first two start a process.
  - [x] Started with `--wait` and answered three times with no terminal and no flag: it still waits, and the source ran
        once. An answer with `--no-wait` ends the wait.
  - [x] `wait: 0` starts nothing. `wait: 1h` ends after an hour of the test's clock.
  - [x] `ygg run stop` ends a wait and stops a working run within seconds. For a run with no such process it says so,
        and names the process that holds the run's lock if one does.
  - [x] `ygg view status` and the run page say that a process waits and until when.
  - [x] The help, the usage text and the architecture page say the flags, the command and the time.
- **Requirement:** R5, R7, R10, R12
- **Named test:** `internal/cli/waiter_test.go`: `TestWhoWaits`, `TestItKeepsWaiting`, `TestRunStop`,
  `TestStatusOfAWaitingRun`
- **Files:** `internal/cli/cli.go`, `internal/runview`, `internal/graphserve/runpage`, `docs/architecture.md`
- **Shown by:** `go test ./internal/cli ./internal/runview`
- **Layer:** engine/odin
- **Size:** M
- **Depends on:** a-run-that-waits-T009

#### What the plan says

A command says that it waits, and only once an answer can find its process, so nothing is said of a wait that could not
begin:

`ygg waits for the answer until <time>, and keeps the run's credentials until then. To end the wait: ygg run stop <run>`

The printed command names the project when the command was given one. An answer that leads to a new stop, where the process stays, says it again
with the new time. An answer that leaves the run at its stop, or that ends the wait, does not.

### a-run-that-waits-T011: the check on a real terminal and tool call, by a person

- **Acceptance criteria:**
  - [x] On a build beside the installed one, a run with a scripted agent and a made-up source that asks in the
        terminal: it asks once, over two approval points.
  - [x] The run still waits after the terminal is closed.
  - [ ] The run still waits after the SSH session ends.
  - [x] The same started by a tool call of Claude Code with `--wait`: whether the process lives after the call ends is
        written down, with the system's `KillUserProcesses`.
  - [ ] Whether that process lives after the session ends is written down.
- **Requirement:** R5, R7
- **Named test:** none; it is a run
- **Shown by:** a note in the proposal
- **Layer:** the yggdrasil umbrella
- **Size:** S
- **Depends on:** a-run-that-waits-T010

### a-run-that-waits-T012: the umbrella and the company take B

- **Acceptance criteria:**
  - [ ] A script that starts a run passes `--no-wait`. A script that answers passes neither flag and gives `/dev/null` as
        standard input, so it starts no process and ends none. This holds for the smoke scripts too.
  - [x] The v0 spec §7.2 reads as R14. The how-to says how a run waits, how to follow and stop it, and the credential
        gateway design names this exception to "nothing is kept running".
  - [ ] Where `ygg-backlog-run.sh` and `ygg-proof-run.sh` start a run, they take `--wait` and pass `--no-wait` without
        it. The starts of `experiment-frozen-task.sh`, `experiment_engine.py`, `experiment-retro.py` and
        `ygg-smoke-pi.sh` pass `--no-wait`.
  - [x] `ygg-gate-send.sh`, `ygg-proof-run.sh --continue` and the approval of `experiment-frozen-task.sh` give
        `/dev/null`. The gate-send test and the proof-run test check that no `--no-wait` is among the arguments.
  - [x] The pointers move. An agent opens the pull request that moves ouroboric's pin together with these flags, which
        the old `ygg` does not know. The founder merges it.
- **Requirement:** R5, R14
- **Named test:** the tests of the scripts named
- **Files:** as named, the v0 spec, `docs/3-using`, the designs
- **Shown by:** the two pull requests
- **Layer:** the yggdrasil umbrella, ouroboric
- **Size:** M
- **Depends on:** a-run-that-waits-T011

#### Built so far

The scripts give `/dev/null` as standard input to every `ygg` that they start a run with or answer with, and pass no
`--no-wait`: the installed `ygg` of before T010 did not know it, and with no terminal and no `--wait` no run waits.

The first and third boxes stay open. Their `--no-wait` sentences are solved another way, and wait for the founder's
word. The rest of them:

- The first box: every script that starts or answers a run gives `/dev/null`, the smoke scripts too.
- The third box: `ygg-backlog-run.sh` is retired. `ygg-proof-run.sh` never gave its run the terminal, and it takes no
  `--wait`. Whether it shall is the founder's to say.

The pointers moved: yggdrasil pins an Odin that holds T010, and ouroboric pins a yggdrasil that holds the scripts. No
flags moved with the pin: the scripts give `/dev/null` instead.

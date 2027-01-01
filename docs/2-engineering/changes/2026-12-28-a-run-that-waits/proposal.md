---
title: "The run waits, and an answer is bound to what was seen proposal"
status: accepted
date: 2026-12-28
related: ["tasks.md", "../../../1-product/design/2026-12-28-who-decides-at-a-gate-design.md", "../2026-12-25-credential-gateway-claude-code/proposal.md", "../../specs/2026-10-11-yggdrasil-v0-spec.md"]
---

> **Changed by [model-endpoints](../2026-12-29-model-endpoints/delta.md) (2026-12-29), from the switch to endpoints on.** The credentials that a waiting run holds are those of the places that the run recorded, one for each endpoint that its steps use. When the address, the kind or the source of the credential of such an endpoint is another one in the config, the process that waits gives the answer back, and the command that answers asks for the credentials itself.

## Why

This is step I1 of the design [who decides at an approval point](../../../1-product/design/2026-12-28-who-decides-at-a-gate-design.md). It does two things. The credentials of a run are given once, at its start. An answer at an approval point counts for one stop, and for what that stop showed.

This change is a `guardrail-change`: it changes how an approval point stops, and what an answer needs (§7 of the v0 spec).

What is there today, read in Odin at `a8f5d5b`:

- **`ygg` ends at a stop** with exit code 3. The next `ygg run approve` is a new process, which asks every source again.
- **Only the run page binds an answer to its stop** (`--expect-stop`). An answer from the terminal has no check. On the first real run one rejection was sent twice, and the second threw away a new proposal. No door binds an answer to the documents.
- **At `part-done` an approval can leave the run at the same stop** (`engine/parts_answer.go`), so the same command counts twice.
- **A stop already lets go of almost everything.** `Advance` stops the sandboxes. `Run.Close` ends the gateway and releases the run's lock and `runs.lock`. The holder of the credentials belongs to the command (`ownsHolder` is false), so `Run.Close` leaves it. Nothing of `Run.Close` needs to be split.
- **A kept update of a tracker is sent before the run is opened** (`cli.go`, `checkThenSendPending`), so a refusal later in `decide` has already asked for a token and sent.
- **No list of the published files is kept** (`engine/publish.go`), and making the list again on a later day can give another one.

## What changes

The change has two parts. Each is useful alone and merges alone. **A** binds the answer. **B** lets the run wait.

**A. An answer is bound.** At each stop `ygg` makes a short code and records what it shows. The gate file and the terminal print the whole command with the code:

```text
ygg run approve 20261228-101500-a1b2c3 design --seen 4f0c9a2e
```

`approve` and `reject` need `--seen`. A second send meets another code. A changed document is refused. What `ygg` can say is what it **showed**, not what a person read. The code is no proof of who answers: any program that reads the gate file has it. That is I2.

**B. The run waits.** A run that is started in a terminal, or with `--wait`, leaves a process behind at each stop. It holds the credentials and its own lock, and no sandbox, container or lock of the run. An answer wakes it, from any caller: the operator may answer through an agent that has no terminal and no token. It ends after 12 hours by the clock on the wall from the stop, or the time that the config names, or with `ygg run stop`.

## Delta

Words used below. The **waiting process** is the `ygg` that stays for a run. The **follower** is the command that started it, while it copies its output. The **sender** is a command that hands it an answer. The **code** is the value of `--seen`.

### A. The answer

- **R1** (added), in Odin `docs/architecture.md` §Approval points
  - Will read: the code is the first 8 hex digits of the SHA-256 of the run id, the node, the approval point, the time of the stop and the stop's revision. It is made before the gate file is written, which holds it. The helper that makes it takes the time itself and the record keeps it; it is not the time of the `gate_pending` event, which is logged after the file is written.
  - Will read: the stop records, in the same `Save` as the stop, the code and the SHA-256 of the gate file, of each typed output of the nodes since the last gate and of each file that they published, and the commit of each leaf that the answer would land. A publish node records path and SHA-256 of each file in `run.json` when it writes it.
  - Will read: every command that `ygg` prints for a stop gets the code when it is printed. No saved line holds it.
- **R2** (added)
  - Will read: `approve` and `reject` need `--seen <code>`. The command checks the code and the recorded files as soon as it found the run, before it asks a source or sends anything, and again under the run's lock. It refuses, and changes nothing, on another code or a changed file or commit. The message names what changed and `ygg view status <run>`. It does not print the current code.
  - Will read: each answer that is taken raises the revision, so the stop has a new code, also when the run stays at it. The raised revision is saved in the same `Save` as the answer's effect. When `ygg` rewrites the part file of `part-done`, it records the file's hash anew; lines that `ygg` itself rewrote do not make the code invalid, since the approval looks again.
  - Will read: `ygg run resume` at a stop whose files changed says which, records them anew and raises the revision. It refuses, and says to put it back, when a typed output or a leaf's commit changed, or the gate file is gone: a later node refuses such an output, so a new record would promise an answer that the run cannot use. A stop that an older `ygg` made takes no answer until a `resume` recorded it.
  - Will read: `ygg view status` prints the code with the stop.
  - Reads now: an answer of the terminal is taken at whatever stop the run waits at.
- **R3** (added), in Gungnir, the ledger event
  - Will read: `gate_approved` and `gate_rejected` hold `seen`: the code, the recorded hashes and the SHA-256 of what the person gave. No name of a person, an account or a machine.
  - Will read: `part_merged` and `part_live` hold it too when an answer at `part-done` wrote them, since that answer can leave the run at its stop. An answer that records no merge and nothing as live writes no line, as today. The founder decided this on 2026-12-28, while T001 was built.
- **R4** (modified), the run page
  - Will read: the view gives the code with the stop, and the page sends it. `--expect-stop` is removed.

### B. The waiting process

- **R5** (added), in Odin `docs/architecture.md` §A run that waits
  - Will read: `start`, `resume`, `approve`, `reject` and `retry` leave a waiting process when they reach a stop and have a terminal as standard input, or have `--wait`. A caller with neither starts none where there was none. `ygg bridge` and the dashboard start none. The exit codes do not change for any caller.
  - Will read: whether a run waits belongs to the waiting process, not to who answers. Once it waits, it waits at each later stop, whoever answers, until the time, `ygg run stop` or an answer with `--no-wait`. A command that takes its place leaves a new one, unless it has `--no-wait`.
  - Will read: one waiting process for a run. It holds `waiter.lock`, which names it.
- **R6** (added)
  - Will read: the first process marks itself not dumpable and sets its soft core limit to 0 before it makes a pipe, and starts `ygg` a second time. The second one marks itself not dumpable, runs every source while it shares the terminal, opens its two output files in the run's folder when the folder is made, leaves the session (`setsid`) and closes the three standard streams. Its working directory is `/`.
  - Will read: its first environment holds one variable, which marks it as the second process, and `TZ` when that is set, since Go reads it at the start. The first process gives it the whole environment over the pipe, after the second one said that it is marked. So no config has to be read to know which variables hold a token. The second one closes the pipe before any source runs, and no child inherits it. If one side ends before the values are passed, the other ends with a plain error, with no value and no hang.
  - Will read: it runs no credential's command after it left the terminal. So a command written into a config while a run waits is never run by it.
  - Will read: so the follower is not dumpable either. Where a process cannot be marked so, as on macOS, no run waits, and `ygg` says so.
  - Will read: the two output files are closed while it waits. The follower copies them and returns the exit code, after the second process closed the run.
- **R7** (added), signals
  - Will read: SIGINT and SIGTERM to a follower or a sender stop a **working** run as they do today. SIGHUP ends the follower alone. No signal to them ends a run that waits.
  - Will read: `ygg run stop <run>` stops a working run of a waiting process as Ctrl-C does, and ends a wait. `ygg view status <run> --watch` follows a run again.
- **R8** (added), the mailbox
  - Will read: an answer is a file in the run's folder, mode 0600, with the verb, the node, the code, the text of the decisions, `--config`, `--mode`, the `part-done` flags, `--wait` or `--no-wait` and the sender's build. It holds no credential. The sender writes a temporary name and renames it under the mailbox lock. The waiting process takes only a regular file of the same owner, through no link, within a size limit. A second answer while one is pending is refused. Leftovers go when a wait begins.
  - Will read: the mailbox is no proof. Any program of the user can write it.
  - Will read: the waiting process takes an answer under the mailbox lock, which removes the file, runs it in the code of `approve` and `reject`, and writes its result, a refusal too.
  - Will read: while `waiter.lock` is held, the sender follows. When it is free and there is no result, the sender sends nothing again by itself and returns 1. If its file was still there, it withdraws it and says that the answer was not taken, send it again. If the file is gone, it says that the answer may have been taken, look first. Both name `ygg view status <run>` and `ygg run resume <run>`.
  - Will read: an answer takes effect at most once. After a kill the ledger can hold its event twice, since `Approve` logs before it saves.
- **R9** (added)
  - Will read: the waiting process asks one question of an answer: can it give everything that this config needs, with no command run, and is the sender the same build? If not, it gives the run back to the sender, which takes over.
  - Will read: there is one handover for every command that takes over: a sender that was given the run back, `resume` and `retry`. It gets the credentials with no mailbox lock held. Then it takes the lock and checks the code again, or that the run stands where it did. Only then it ends the waiting process and takes its place. A command that cannot get them says so, and the process goes on waiting. It asks for the end in a file of its own, which the waiting process sees without the mailbox lock. An answer that is still pending is then not taken, and its sender withdraws it.
  - Will read: a command that takes over starts its second process once it knows that it takes over, and before any source runs.
- **R10** (added)
  - Will read: the wait is measured by the wall clock and begins at each stop. It is 12 hours, or `wait:` of the config that the run used last. `wait: 0` leaves no process.
  - Will read: within a few seconds the process ends when the stop is gone for another reason than its own work, when the run's folder is gone, or when the run is done, failed or paused.
- **R11** (added)
  - Will read: no file, argument or message of this change holds a credential.
- **R12** (added)
  - Will read: `ygg view status` and the run page say that a process waits, and until when. The status stays `stopped`.

### The spec

- **R13** (modified, part A), v0 spec §7.2 "Decide"
  - Reads now: "**Decide:** `ygg approve <run> <gate> [--decisions FILE | --note TEXT]` continues the run. `ygg reject <run> <gate> (--decisions FILE | --reason TEXT)` sends the reason back into the previous node as its `rejection` input."
  - Will read: the same, with `--seen <code>` in both commands, and: "An answer counts only for the stop whose code it carries, and only while what that stop showed is unchanged."
- **R14** (modified, part B), v0 spec §7.2 "Stop"
  - Reads now: "**Stop:** Odin writes `gates/<name>.md` (what happened, diff, check results, cost so far). Then it logs `gate_pending`, saves state and exits. Approvals can wait for days."
  - Will read: "**Stop:** Odin writes `gates/<name>.md` (what happened, diff, check results, cost so far). Then it logs `gate_pending`, records what the stop showed, and saves state. The process exits, or stays and keeps the run's credentials in memory for a limited time (the change a-run-that-waits). Approvals can wait for days: when no process waits, the next command asks for the credentials again."

## What does not change

- The approval points, the three modes, which stops are hard, and what a gate file says apart from the commands.
- Who may answer. Any program of the operator's user still can. That is I2.
- A looser `--mode`, a config with looser `gates:` or higher caps, and `retry`. I2 guards them.
- Delegation, proofs, the confirmation page and the agent's connection (I2 to I4).
- The gateway: it ends at each stop, and a new one starts when the run goes on.

## Leaves

| Leaf | A | B |
| --- | --- | --- |
| Gungnir | the event's `seen`, the view's `waiting.seen` | the config's `wait`, the view's `waiting.until` |
| Odin | the record, the check, the run page | the waiting process, the mailbox, the follower, `run stop` |
| yggdrasil | spec §7.2 Decide, smoke scripts, how-to | spec §7.2 Stop, how-to, smoke scripts |
| ouroboric | the scripts that answer pass `--seen` | the scripts that start runs pass `--no-wait`, those that answer give `/dev/null`; the pin |

The pin of `products/yggdrasil` in ouroboric is moved by a pull request that an agent opens after each part's yggdrasil pull request merged, and the founder merges.

## Success criteria

A:

- The same answer sent twice is refused the second time, from the terminal and from the run page, also at `part-done`, and changes nothing.
- A wrong code runs no source and sends nothing.
- An answer after a shown file changed is refused, and the message names the file.
- Every kind of stop has a record.

B:

- A run that is started with `--wait` and answered three times with no terminal runs its source once.
- While a run waits, its page, the review of its screens, `ygg run push`, `ygg run rm`, `ygg run clean` and a second run in the project work, and no container of it is left.
- A caller with no terminal and no `--wait` gets exit code 3 and starts no process. `ygg bridge` starts none.
- Closing the terminal ends neither a run that works nor one that waits. SIGINT and SIGTERM to the follower stop a run that works, and end none that waits.
- After the time, after `ygg run stop`, after another command took the run up and after `rm`, no process of the run is left.
- No answer takes effect twice and none is lost without a word, also when the process is killed.
- A made-up token appears in no file of the run's folder, no argument and no output.

## Risks

- **The token is held longer, and in one more process.** The waiting process holds it for the work and for each wait, and the 12 hours count from each stop, so a run that is answered every day holds it for days. Where the source is a variable, the token is in the first environment of the follower while it follows, as of any `ygg` today, and not in that of the waiting process. What guards it: memory alone, both processes not dumpable, no core file, no socket, an end by the clock. What does not: root, and a swapped or hibernated page.
- **A moment after the second start is open.** `exec` makes a process dumpable again. Until the second process marks itself, another program of the user can attach to it or open its pipe. It holds no token yet, and a program that holds on from then can read it later. The core limit is set before the start.
- **SIGKILL ends only the follower.** A run that works and spends goes on. `ygg run stop` stops it.
- **Something may still kill the waiting process** with the session or the tool call that started it. The run is then as today.
- **The process runs the old `ygg`** after an update, and has the environment of the start. R9 hands the run back at the next answer.
- **A script that answers breaks** until it passes `--seen`. **A script in a terminal that starts runs now leaves a process** unless it passes `--no-wait`. A script that answers passes neither flag and gives `/dev/null` as standard input, so it starts no process and ends none.
- **An older `ygg` cannot read a run that a newer one stopped,** since `run.json` holds fields that it does not know. The ledger's `seen` is new to an older reader too.
- **Not dumpable changes what other commands see of the process.** The readers of a live run were made ready by T008 to T010 of the gateway change. An older `ygg` or copy of the company's two scripts could call a working run ended.

## Decisions

Decided by the founder, in the design: the credentials are given once; every door is bound; the wait ends, 12 hours by the wall clock or the config's time; a run that is started in a terminal or with a flag waits, and every other caller gets exit code 3; the run is nobody's child.

Decided by the founder on 2026-12-28, on this proposal:

- **The 12 hours begin at each stop.** From the start of the run, a long run would lose its credentials at its first stop. The cost is accepted: a run that is answered every day can hold the token for days.
- **The waiting process and its follower are not dumpable already in I1,** so no other program of the user can read the token from their memory. The founder updates `ygg` and the company's scripts together, since an older one could call a waiting run ended.

Settled by the author and the review, each open to the founder:

- **A file as the mailbox, not a socket.** No length limit in a deep folder, and nothing left by a killed process but a lock that the kernel releases.
- **The waiting process runs the answer,** so an answer is judged in one place.
- **One command, `ygg run stop`,** stops and ends.
- **SIGTERM still stops a working run,** so a tool call that is cut off ends it. This departs from the design's §5.1, which says that the end of a tool call does not end the run.

## Open questions

None.

## Notes

- **What "the end of a tool call does not end the run" means here.** It holds for a run that waits, and for one that works apart from the call, such as a run whose sender returned. A call that is cut off with SIGINT or SIGTERM stops a run that it follows, as it does today. `setsid` does not escape `KillUserProcesses` or a tool that kills its whole control group. T011 writes down what Claude Code does.
- **A changed source** cannot be asked by a process that has left the terminal. R9 gives the run back.
- A script that expects exit code 3 gets it: who has no terminal and passes no `--wait` sees no change in B.

**What T011 showed, on 2026-12-31.** One machine, Linux with systemd, `KillUserProcesses` `no`, a build of Odin
`2ab3bbb`, a scripted agent and a made-up source.

- **A closed terminal window.** The run still waited. An answer from a new window was taken, the run stopped at the
  second approval point and waited again, and the source had run once in all. The waiting process was started in the
  terminal window's own cgroup and lived after the window was closed.
- **A tool call of Claude Code, with `--wait`.** The call ended and the run still waited.
- **Not tested:** the end of an SSH session, since no SSH server ran on the machine.
- **Not judged yet:** the end of the Claude Code session.

---
title: Research: which change graph fits a small, a medium and a big task
status: draft
date: 2026-12-20
related: [research-task-triage-and-decomposition.md, research-reusable-skills-and-prompts.md]
style: research
---

# Research brief: the change graph at three task sizes

Prepared 2026-12-20. The question was whether one graph can run small, medium and big backlog items on their own, with a person only at the gates, and what shape each size wants. This note holds what the runs measured. It does not recommend routing: choosing the graph is the operator's.

## How to read the evidence labels

- **[MEASURED]**: a run of this factory, on the date and conditions given. A single run is one sample.
- **[READ]**: read from a file or a ledger, not run.
- **[ANALYSIS]**: reasoning from the above.

## Conditions

Every run below used Claude Sonnet on every role, in a scratch clone of the project, with nothing pushed. The leaf was `engine/odin`, with its own lint config and its realm's check ladder (static, unit, tdd, deps, security, docs, then accept at the move). The items came from the backlog and are one change each, or a bundle of related items written as one brief. No local model ran an implement loop in this series.

## What was measured

| Size | Graph | Item | Tasks | Wall time | Attempts | Diff |
| --- | --- | --- | --- | --- | --- | --- |
| Small | `change` | B-127 | 1 | 37 min | 2 | 8 files, +20/−15; 6 are lint fixes unrelated to the item |
| Small | `change-small` | B-127 | 1 | 15 min, twice | 1 | 2 files, +20/−4 and +40/−3 |
| Medium | `change` | B-076 | 4 | 73 min | 1 each | 11 files, +612/−32 |
| Big | `change` | B-151 to B-154 | 6 | 80 min | 7 in all | 14 files, +513/−19 |

[MEASURED] The first small run (37 min) lost about 15 minutes to a second attempt. The `static` check lints the whole leaf, ten findings already on Odin's `main` failed it, and the implementer fixed them in six files the item never named; the spec-compliance reviewer did not object. After those findings were cleared (odin#225, #226) the medium and big runs saw no `static` failure.

## Where the time goes

[MEASURED] Planning (proposal, spec, conformance, plan, reuse review) took 3 to 6 minutes on every size. With the spec stages dropped (`change-small`) it took under 1 minute.

[MEASURED] A task cost 13 to 23 minutes: about 4 to 12 minutes for the implementer, about 7 for the leaf's full unit suite, about 2 for the other checks and the three reviewers. The unit suite runs whole for a one-line change.

[ANALYSIS] The size of the change moves the number of tasks, not the cost of one. The cheapest saving left on a small change is the unit suite, and scoping it is a change to a check, which is a person's decision, not a tuning knob.

## What each size wants

- **Small:** a proposal and a plan written from it, then the task loop. [MEASURED] `change-small` did this in 15 minutes with the same per-task reviewers and checks. The plan step is `change-plan` with its `spec` input unbound; its prompt says what an empty spec means.
- **Medium and big:** the stock `change` graph worked: every task landed, the per-task review loop caught real faults (a test without the leaf's parallel flag; an acceptance criterion left unmet), and the guardrail stop fired when a task changed a guarded path. [MEASURED] The big run planned 6 tasks, each with four criteria or fewer.
- **A bundle that touches a guarded path** stops for a person at that task, by design. [MEASURED] A bundle that changed `internal/engine/gates.go` stopped at the task's `land` with the path and its reason in the gate file; nothing landed.

## What the plan reviews found

[MEASURED] `plan-check`, a reviewer step that checks each named file, function and test against a copy of the project (it reuses the reuse review's contract), ran on three real plans with the leaf at the commit the plan was written for.

- On a plan that had sunk a local-model pilot (B-367): two true findings, five acceptance criteria where the limit is four, and a false claim about how engine tests start a library run. 19 turns.
- On a good one-task plan (B-127): "the plan holds". 13 turns.
- On the big plan (B-151 to B-154), with a Claude reviewer: two true findings on one task, a discovery step the plan did not name and a conditional about a test that pins the refusal for another command. 10 turns. In the real run that task landed on attempt 1.

[MEASURED] The reuse review of the same big plan found different things (a task that contradicted itself, a needless test hook), so the two are complementary. A replay against a project that already holds the landed work is invalid: the checker correctly reports that everything exists. [MEASURED] Without a limit on looking, the checker became a second planner and ran out of turns on the bloated plan; a rule of two commands per claim, then report it as unverified, fixed that.

## A local model on the implement loop

[MEASURED] Muse Glimmer 30B (Q4_K_XL quant, a DFlash drafter, about 100 tokens a second on one RTX 4090), served by
llama.cpp and run through opencode, wrote the code of every task below. The reviewers stayed Claude Sonnet. The planning
stages were replayed from the recorded outputs of the Claude runs above, so each local run starts at the first task. The
engine was Odin's `main` of 2026-12-19 and the realm prompt was the one with the change below. One run per cell.

| Size | Graph | Item | Tasks | Wall time | Attempts | Implement time | Diff |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Small | `change-small` | B-127 | 1 | 18 min | 1 | 7 min | 2 files, +25/−5 |
| Medium | `change` | B-076 | 4 | 78 min | 5 sessions (task 3 twice) | about 25 min | 8 files, +733/−5 |
| Big | `change` | B-151 to B-154 | 6 | 110 min | 7 sessions (task 2 twice) | about 39 min | 16 files, +838/−53 |

[MEASURED] Every run ended `done`. A retry came from the loop doing its job: a major simplicity finding on a redundant
write path (medium, task 3), and the leaf's parallel-test rule on a new test (big, task 2). The model cleared each one
on the next attempt.

[MEASURED] The implementer is not where the time goes. Its sessions took 3 to 9 minutes each, which is what the Claude
sessions took. The rest of a task is the leaf's checks, with the full unit suite at 6 to 8 minutes per attempt, and the
reviewers. On the same items Claude alone took 73 minutes (medium, planning included) and 80 minutes (big).

### What had stopped the local model before

[MEASURED] Three attempts in a row on the medium task's first task ended with "no output for 5m0s: the session was ended
as stalled". A capture of the sandbox's process table during one of them showed no stall: opencode was waiting for a
`go test -race ./...` it had started, `go test` was working, and the model server was idle because it had nothing to
answer. Two things combined:

- The implementer prompt of the Go realm listed `go test -race ./...` among the commands to run. On this leaf that
  command takes over five minutes, and the model obeyed.
- opencode prints no event while a tool runs, and the adapter's silence guard counts printed events, so it ended the
  session at five minutes.

[ANALYSIS] The fix has two parts, and each is needed. The prompt now tells the session to run the packages it changed and
says the factory runs the whole suite after every attempt (nidavellir-go #7). The role can also set `inactivity` up to an
hour; the runs above used 30 minutes. With both, the medium task's first implement session took 5 minutes on attempt 1;
with only the longer limit it took 14. A shared session runner that holds the guard while a tool is in flight would end
the second cause for good; that is the agent adapters design.

[MEASURED] Not causes: the model server (no request was slow or refused), idle connections through the firewall and the
model gate (a probe after up to 310 seconds idle answered in under three seconds), opencode's permission prompts (the
adapter passes `--auto`), the size of the leaf (the largest request was 23k tokens of a 102k window).

## What was not shown

- The local-model runs below replay the plan and the spec of a Claude run, so a local model's own planning is not shown.
  The reviewers were Claude in every run. Earlier pilot runs on a local model stalled before writing code; the cause is
  in the section that follows.
- Auto-routing is not built. The graph is chosen by the operator.
- The `plan-check` step is not in any graph: its output would be labelled "Reuse review" by the engine, so it needs a contract or a view of its own.
- One run per cell. Variance between runs was not measured.
- EARS requirement wording for the spec stage was not tested. The spec lines these runs produced already name a trigger and an observable result, so the gain would be consistency, and only where a change has many requirements.

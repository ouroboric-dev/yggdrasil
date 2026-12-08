---
title: A task's review loop ends by itself
status: accepted
date: 2026-12-08
related: [delta.md, tasks.md, ../../backlog.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-08-given-up-tasks/proposal.md]
style: direction
---

# Change proposal: a task's review loop ends by itself

## Bottom line

On 2026-12-08 the build of an approved design landed 10 of 27 tasks in 7 hours 20 minutes and then reached its cap
of turns. It stopped for a person 17 times in those ten tasks. The product's code was not the reason for most of the
stops: the loop that reviews a task was. This proposal recommends ten steps for the backlog items B-262 to B-270.
They are in the order of what they save:

1. **Every reviewer looks at every attempt that passes its checks.** Today the round ends at the first reviewer
   with a blocking finding, so each reviewer's first findings cost an attempt of their own.
2. **A reviewer's later look is bounded.** A new finding outside what changed since its last look blocks only when
   it is a blocker.
3. **Dead code is a minor finding.** The simplicity reviewer's "should fix" is major today, whatever it is.
4. **A contract change that the task's own contract text gives passes its gate by itself.** The spec's table says
   so already; the code never did it.
5. **A check that cannot reach its services is run again, and does not cost the implementer an attempt.**
6. **A person's reason says when it was given.** In later attempts it does not read as if the last attempt had
   been sent back for it.
7. **The gate file of a loop that gave up says what each reviewer has seen.**
8. **A task's contract text wins over its words.** A task that contradicts itself is a note, not a finding.
9. **The implementer can prove its tests on the database before the reviewers ask for them.**
10. **A person's ruling can close the finding it answers.** Today only its reviewer can, and only as "fixed".

Eight questions for the founder are at the end, each with a recommendation. Steps 2 and 4 change how strict the
factory is, so each is its own question. No hard approval point, cap or sandbox rule changes.

**The founder accepted every recommendation of Q1 to Q8 on 2026-12-08**, with the approval of the pull request
that held this proposal. The delta is folded into the v0 spec (RL-T00).

## Why

The facts are from the ledger of run `20261208-072415-eecfb4` (key-points mode, an operator who decided each stop,
the implementer on a subscription and the reviewers billed) and from the code of `jormungandr`, `odin` and `voluspa`.

- **The size of it.** The ten tasks, and the start of the eleventh, took 51 implementer attempts and 90 reviews:
  five attempts a task, where the loop's bound is three. A task cost 42 minutes, 145 turns, $0.90 and 1.7 stops
  for a person on average. The 17 tasks left would have cost about 12 hours and $15 more.
- **The reviewers look one after another, and the round ends at the first that blocks** (`jormungandr` `loop.go`,
  `ladder`). In only 13 of the 42 attempts that reached a review did all three reviewers look. A reviewer that
  looks for the first time in the third attempt has no attempt left for what it finds. Four of the first seven
  tasks ran out of attempts that way (B-263).
- **A later look brings new findings.** The reviewers raised 62 findings. 41 of them were raised after that
  reviewer's first look at the task. Of the 30 that block (a blocker or a major), 14 came on a later look, and 8 of
  those were the simplicity reviewer's (it raised 11 majors in all). On one task its last major was a struct
  field that a repair had left written and not read: three lines, no change of behaviour, the seventh attempt
  (B-264).
- **A contract gate stopped 8 times, and the answer was yes 8 times.** A task of the API adds to `openapi.yaml` the
  operations that its own plan gave it as contract text. The web leaf reads that file, so the gate stops. Each
  time the operator compared the operations added with the task's contract text: the same, none removed. The
  spec's table says of this gate in key-points mode: "auto if the change was in the approved spec; stop if not"
  (§7.1). The engine has the fact for it (`ContractInSpec` in `internal/gate/decide.go`) and never sets it (B-266).
- **A check failed for the sandbox's own reason, and the implementer paid.** The `integration` check of one
  attempt could not look up its database ("lookup postgres ... i/o timeout", five tests). The five failures went
  to the implementer as findings to fix. It could not, the attempt was lost and the loop gave up (B-268).
- **A reason outlives the fault it names.** The operator sent a task back with a reason that named one line that
  did not compile. The next attempt repaired it. Two attempts later the implementer was still told "A person sent
  the last attempt back at an approval point, and this is why", found the line repaired, changed no code and left
  eight findings open (B-262).
- **The gate file of a loop that gave up lists what is repaired.** A finding closes when its reviewer looks again.
  A reviewer that did not look again keeps its findings open in the book: at one stop the file listed nine
  findings, and six were repaired (B-265). The same order means that an approval there lands work that some
  reviewers never saw: one task landed with no simplicity and no quality review, and the operator read the code
  to make up for it (B-270).
- **A task contradicted itself.** Its contract text gave two routes two different lists of fields; its words said
  "the same body". The implementer made one body with every field. The spec reviewer held for three attempts that
  it matched neither, as a finding the implementer could not close (B-269).
- **A ruling cannot close a finding.** The change of the same day brings a person's ruling to the reviewers
  (GU-T09). The book still holds the finding open: a reviewer must name each of its open findings in its report,
  may not lower one, and may close one only as "fixed", with a place in the code and a check that passed
  (`jormungandr` `review.go`). A reviewer that agrees with the ruling has no true answer to give. In the run the
  first task took seven implementer sessions and seven reviews over one such finding.
- **The reviewers asked four times for tests on the real database** that the plan names. The implementer's prompt
  says "You do not need a database for these" and gives no way to run such a test, so it wrote tests on fakes, and
  the ones it then wrote unseen failed later: one did not compile, one failed at the merge gate (B-267).

## What is proposed

### 1. Every reviewer looks at every attempt that passes its checks (B-263)

- In an attempt whose checks all pass, each reviewer of the loop looks, in the graph's order, whatever the
  reviewers before it found. The implementer's next attempt gets every finding at once.
- The loop passes as today: when no blocking finding is open after the last reviewer.
- **What it costs:** up to three reviews in each such attempt. In the run that would have been 126 reviews at most
  for the same 42 attempts, where 90 were paid, at about $0.10 a review. It pays for itself when a task needs one
  attempt fewer: an attempt is an implementer session, the checks and about two reviews.
- **What it also repairs:** when a loop gives up after an attempt that passed its checks, every reviewer has seen
  that attempt. The book is then true (B-265), and an approval skips no reviewer (B-270).
- The reviewers still run one after another. Reviewers at the same time are later work: a leaf has one sandbox.

### 2. A reviewer's later look is bounded (B-264)

- **What the reviewer is given.** On a later look its `change` input also shows what changed since the commit it
  last saw, under its own heading.
- **What it is told.** First decide each finding of its own that is open. Then read what changed since. A new
  finding belongs there, or is a blocker.
- **What Odin enforces.** A finding that a reviewer raises for the first time on a later look blocks only when it
  is a blocker, or when its location is in the lines that changed since that reviewer's last look. Otherwise it is
  kept as minor, and the ledger keeps the severity the reviewer gave. A minor finding reaches the implementer and
  does not hold the task, as today.
- **Why a rule and not only words:** the reviewers of a run are a model the operator chooses. A rule that Odin
  keeps gives two runs with two models the same loop.
- **What it gives up:** a major that a reviewer overlooked the first time, in code no one touched since, no longer
  holds the task. It is still in the ledger, in the run's report and in the implementer's list.

### 3. Dead code is a minor finding (B-264)

- The simplicity reviewer's prompt maps the skill's "should fix" to major. It gets one exception: code that is
  never run or never read, whose removal changes no behaviour, is minor.
- A bug or a risk with a concrete case stays a blocker. A new dependency for a few lines, an abstraction with one
  use and near-copies that must change together stay major.

### 4. A contract change that the task's contract text gives passes its gate (B-266)

- "The change was in the approved spec" (§7.1) gets a meaning that Odin can check. A move's contract change is in
  the approved spec when all of this holds:
  - the task that the move lands has contract text;
  - every operation (a path and a method) that the move adds to a contract file is in that text;
  - the move removes no operation, and `oasdiff` reports no breaking change.
- Then the gate passes by itself in key-points and unattended mode. Its gate file lists the operations it
  compared, so a person can audit it. Anything else stops as today.
- The folder rule stays as it is: a changed YAML or JSON file beside a contract, or a symlink, escalates in every
  mode, and no contract text opens it (§3.4).
- **What it does not check:** the fields of an operation. The spec reviewer compares the leaf's contract with the
  task's text ("matches it exactly", a blocker), and the `contract` check lints it and finds breaking changes.
- **This makes an approval point pass by itself more often.** It is what the table says and what the operator did
  by hand eight times. It is the founder's decision all the same (Q4).

### 5. A check that cannot reach its services (B-268)

- **A check says so.** A realm's check that needs services asks each of them before its tests, as the
  `integration` check asks Postgres today, and again when a test failed. A service that does not answer is a
  failure of a new kind, `service`, in the check's result.
- **Odin runs such a check once more** in the same attempt. A second failure of that kind stops the loop for a
  person with the reason `check-unavailable`. No attempt is used and no finding goes to the implementer.
  - A rejection runs the checks again on the same work, as for a reviewer that was blocked.
  - An approval is not offered: a check that did not run has passed nothing.
  - An unattended run blocks the task, as for the other reasons (§7.3).
- **The limit:** a lookup that fails in the middle of the tests and answers again a second later is not caught.
  Why the sandbox's resolver timed out is its own task (RL-T11), and what it finds goes to the backlog.

### 6. A person's reason says when it was given (B-262)

- The `rejection` input of a loop's sessions names the attempt before which the person gave it.
- In the first attempt after, it reads as today. In a later attempt it is headed as an earlier ruling, and says
  that the open findings are the attempt's work.
- The ruling stays until the loop passes, as today. A ruling such as "the realm's rule on the bucket wins" must
  hold in every attempt, and since the change of the same day it reaches the reviewers too
  ([given-up tasks](../2026-12-08-given-up-tasks/proposal.md), GU-T09).

### 7. The gate file of a loop that gave up says what each reviewer has seen (B-265, B-270)

- Each open finding is listed with the attempt in which its source last looked.
- Findings whose source has not looked at the last attempt go under their own heading, which says that the last
  attempt may have repaired them.
- The file names each reviewer that has not seen the last attempt, and says that an approval lands the work
  without it.
- No new decision is proposed ("the reviewers look once, then the work goes on"). With step 1 the case is left
  only when the last attempt failed a check, and there the operator decides on work that a check refuses.

### 8. A task's contract text wins over its words (B-269)

- **One order, for the implementer and the reviewer:** the leaf's `AGENTS.md`, then the task's contract text, then
  the task's words. The first two are in the accepted change of the same day.
- The implementer follows the contract text and names the disagreement in its answer. The spec reviewer judges by
  the contract text and writes the disagreement in `notes`. It is not a finding.
- **The plan's author prevents it.** A body that two operations share is written once in the contract text and
  referenced. A task's words do not repeat what its contract text gives.
- **The reuse review looks for it.** It compares each task's words with its contract text, and a contradiction is
  a finding of the plan, which the plan gate shows.

### 9. The implementer proves its tests on the database (B-267)

- The spec says a leaf's work container has the runtime realm's services beside it (§6.1). Whether an
  implementer's session reaches them is not known. The first task is a free scripted probe on the real engine.
- **If it does:** the Go realm's implementer prompt gives the command that runs the tests behind the `integration`
  tag, with the addresses the check uses, in "Check your work before you stop".
- **If it does not:** the prompt says to compile them (`go vet -tags integration ./...`) and that the factory's
  `integration` check is the first to run them. Giving the session the services is then its own proposal.
- In both cases the sentence "You do not need a database for these" goes: a task about data comes with a test
  behind the tag.

### 10. A person's ruling can close the finding it answers

- `ygg reject <run> <gate> --reason TEXT --overrule ID[,ID]` names the open findings of the loop that the reason
  overrules. It works at a gate inside a task and at a loop that gave up.
- Each named finding closes as `overruled`, the status that a dispute that holds gives today, with the reason as
  its proof and a `finding_overruled` line in the ledger that says a person did it.
- The rule for an overruled finding is the one that exists: the reviewer's repeat of the claim does not open it
  again, unless the report gives another location (§4.6).
- A finding of a check cannot be named: a check is not overruled by words. An id that is not an open finding of
  that loop refuses the command, and nothing changes.
- It counts in the metrics as a rejection does, and the run's report lists each finding a person overruled, with
  both sides.

## What does not change

- The bound of three attempts, the three reviewers, their order and their prompts' subjects.
- What blocks: a blocker or a major. What closes a finding: its source, with proof, or a dispute that holds.
- The modes, the hard approval points, the caps and the sandbox.
- B-223 (a reviewer session that reaches its cap of turns) is its own item.

## How it is proved

- Every task proves itself with scripted sessions, for free.
- Then the build is run again on a replay of the approved design, spec and plan (free up to the plan), with the
  same roles as the run of 2026-12-08. That build is paid: it needs the founder's yes and a cap when it is due,
  not now (RL-T13).
- It is compared with the run above on the same plan:

| Measure, for a task | Run of 2026-12-08 | Wanted |
| --- | --- | --- |
| Stops for a person | 1.7 | under 0.3 |
| Implementer attempts | 5.1 | under 3 |
| Reviews | 9 | under 7 |
| Billed | $0.90 | under $0.70 |
| Minutes | 42 | under 25 |

The "wanted" numbers are guesses. The run settles them, and what it shows goes to the backlog.

## Questions for the founder

The founder accepted the recommendation of each question on 2026-12-08.

- **Q1. Do all three reviewers look at each attempt that passes its checks?** Recommended: yes. Other ways: all
  three only at the first such attempt, and one after another later (the implementer then learns late whether a
  repair made new trouble for the next reviewer); or count the attempts for each reviewer (a task can then take
  nine attempts).
- **Q2. Does Odin bound a later look?** Recommended: yes, by the lines that changed, and a blocker always blocks.
  Other ways: only the words in the prompts, measured in the next build, and the rule only if the numbers stay
  high; or no bound.
- **Q3. Is dead code a minor finding?** Recommended: yes.
- **Q4. Does a contract change that the task's contract text gives pass the gate by itself?** Recommended: yes,
  compared by operation. The other way is the stop at each such task, as in the run: eight stops in ten tasks.
  The plan's text is a model's text that passed the plan gate by itself in this mode; the spec it comes from holds
  its interfaces as prose, which Odin cannot compare.
- **Q5. A check with no service: run again once, then stop for a person with no attempt used?** Recommended: yes.
- **Q6. Does a person's reason stay for the whole loop?** Recommended: yes, with the attempt it was given before.
  The other way is one attempt only, which loses a ruling that must hold.
- **Q7. Which wins when a task's contract text and its words disagree?** Recommended: the contract text, with a
  note. The other way is a stop for a person each time, as happened, at the price of three attempts.
- **Q8. May a person's rejection overrule a reviewer's finding by its id?** Recommended: yes, for a reviewer's
  finding and never for a check's. The other way leaves it to the reviewer to close the finding as "fixed" after
  it read the ruling, which is not what happened to the code, and which a reviewer may not do.

## Size

Twenty-two pull requests in eight repositories (`tasks.md`): sixteen small and six medium. Two of them are free
probes. Ten tasks can start at once after the fold. One paid run at the end, with its own yes and cap.

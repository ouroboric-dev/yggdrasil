---
title: Tasks for a task's review loop that ends by itself
status: accepted
date: 2026-12-08
related: [proposal.md, delta.md]
style: spec
---

# Tasks: a task's review loop that ends by itself

The founder accepted the proposal on 2026-12-08. Each task starts from its repository's `origin/main`,
writes its named test first and sees it fail, and ends with one pull request opened with
`ouroboric/scripts/pr-open.sh`. A repository bumps its `go.mod` only after its dependency merged. Test fixtures
name only "Example Studio". Sizes: S is under 100 changed lines, M is 100 to 400. Only RL-T13 needs a paid run.

```text
RL-T00 ─┬─ RL-T01 ── RL-T02 ─┬─ RL-T05 ── RL-T06 ──────┐
        │                    └─ RL-T07 ────────────────┤
        ├─ RL-T03, RL-T04 ─────────────────────────────┤
        ├─ RL-T08 ─────────────────────────────────────┤
        ├─ RL-T09 (probe) ── RL-T10 ───────────────────┼─ RL-T12 (free proof) ── RL-T13 (paid build)
        ├─ RL-T14a ── RL-T14b ── RL-T14c ── RL-T14d ───┤
        ├─ RL-T15a, RL-T15b ───────────────────────────┤
        ├─ RL-T16a ── RL-T16b ─────────────────────────┤
        └─ RL-T11 (probe) ─────────────────────────────┘
```

Can start at once after RL-T00: RL-T01, RL-T03, RL-T04, RL-T08, RL-T09, RL-T11, RL-T14a, RL-T15a, RL-T15b and
RL-T16a.
RL-T04 also waits for GU-T09 of the [given-up tasks](../2026-12-08-given-up-tasks/tasks.md), which changes the
same input.

- [x] **RL-T00 Fold the delta.** Layer `yggdrasil`. Size S. Depends on: the founder's acceptance.
  - Accept: the v0 spec holds the delta (§3.4, §4.6, §7.1, §7.2, §7.3, §9.4, §9.5 and the decisions table), with
    the founder's answers to Q1 to Q8; the proposal, the delta and these tasks say `accepted`; B-262 to B-270 name
    this change and their tasks.
  - Test: the repository's pre-commit passes on the changed files (documents only).
  - Done: [yggdrasil#188](https://github.com/ouroboric-dev/yggdrasil/pull/188).
- [x] **RL-T01 Every reviewer looks.** Layer `jormungandr`. Size S. Depends on: RL-T00.
  - Accept: in an attempt whose checks all pass, the loop asks every reviewer in order, also after one of them
    raised a blocking finding; the loop passes only when none is open after the last; the state records, for each
    reviewer, the attempt it last looked at; a reviewer that is blocked or unreadable twice ends the round as today.
  - Test: the loop's tests with scripted steps: the first reviewer blocks, and the second and third are asked in
    the same attempt; the next implementer input holds the findings of all three.
  - Done: [jormungandr#14](https://github.com/ouroboric-dev/jormungandr/pull/14).
- [x] **RL-T02 Odin on the new loop.** Layer `odin`. Size S. Depends on: RL-T01 merged.
  - Accept: `go.mod` names the merged `jormungandr`; the engine's loop tests hold with three reviews in an attempt
    that the first reviewer blocks; a resume in the middle of such a round asks only the reviewers that have not
    answered in it.
  - Test: an engine test with a scripted loop of three reviewers, stopped after the second review and resumed.
  - Done: [odin#107](https://github.com/ouroboric-dev/odin/pull/107).
- [x] **RL-T03 The reviewer, plan and reuse-review prompts.** Layer `voluspa`. Size S. Depends on: RL-T00.
  - Accept: the three reviewer prompts hold the rule of the later look; the simplicity prompt holds the rule on
    dead code; the spec-compliance prompt holds the order of a task's texts (a note, not a finding); the plan
    prompt holds the two rules on contract text; the reuse review's prompt compares each task's words with its
    contract text.
  - Test: the prompt tests for each sentence; the test of a prompt's size, where the stage has one.
  - Done: [voluspa#21](https://github.com/ouroboric-dev/voluspa/pull/21).
- [x] **RL-T04 A reason says when it was given.** Layer `odin`. Size S. Depends on: RL-T00, and GU-T09 merged.
  - Accept: the state keeps, with a loop's reason, the attempt before which it was given; the `rejection` input of
    the implementer and of each reviewer reads as the delta says in the first attempt after it and in a later
    one; a run saved before this change, whose reason has no attempt, reads as the first attempt after it.
  - Test: an engine test with a scripted loop: a rejection at an escalation, then two attempts; the prompt of each
    session in each attempt holds the words of its case.
  - Done: [odin#106](https://github.com/ouroboric-dev/odin/pull/106).
- [x] **RL-T05 What changed since a reviewer's last look.** Layer `odin`. Size M. Depends on: RL-T02 merged.
  - Accept: Odin keeps the commit each reviewer last looked at; on a later look the reviewer's `change` input
    holds the change since that commit under its own heading, within the input's cap; a first look has no such
    part.
  - Test: an engine test with a scripted loop of two attempts: the reviewer's second prompt holds the lines of the
    second attempt under the heading, and its first prompt has no such heading.
  - Done: [odin#114](https://github.com/ouroboric-dev/odin/pull/114).
- [x] **RL-T06 A later look is bounded.** Layer `jormungandr`, then `odin` (two pull requests). Size M. Depends
  on: RL-T05 merged.
  - Accept: the rule of the delta (§4.6): a finding first raised on a later look keeps its severity when it is a
    blocker or lies within three lines of a changed line, and is kept as minor otherwise, with the given severity
    in the ledger event's note; findings of a first look and findings open before are untouched.
  - Test: the book's tests for the four cases (a blocker anywhere; a major on a changed line; a major three lines
    from one; a major elsewhere); an engine test in which the fourth case does not hold the task.
  - Done: [jormungandr#17](https://github.com/ouroboric-dev/jormungandr/pull/17) (the book's rule) and
    [odin#116](https://github.com/ouroboric-dev/odin/pull/116) (the lines that changed since the last look).
- [x] **RL-T07 The gate file of a loop that gave up.** Layer `odin`. Size S. Depends on: RL-T02 merged.
  - Accept: the file of the delta (§7.3): each finding with the attempt its source last looked at; the findings
    not looked at since under their own heading; the reviewers that have not seen the last attempt, and the
    sentence on an approval where one is offered.
  - Test: an engine test with a scripted loop whose last attempt fails a check: the file holds the heading, the
    reviewers' names and the sentence; one whose last attempt passed its checks has none of the three.
  - Done: [odin#113](https://github.com/ouroboric-dev/odin/pull/113).
- [x] **RL-T08 A contract change in the task's contract text.** Layer `odin`. Size M. Depends on: RL-T00.
  - Accept: the fact of the delta (§3.4): the gate passes by itself in key-points and unattended mode when the
    operations added are in the task's contract text, none is removed and `oasdiff` reports no breaking change;
    the gate file and the ledger event list the operations and the task; a task with no contract text, an
    operation outside it, a removed operation, a breaking change, an unreadable file and the folder rule each
    stop as today.
  - Test: the gate's tests for each of those cases, and an engine test on a scripted task of "Example Studio" that
    adds its two operations and passes, beside one that adds a third and stops.
  - Done: [odin#105](https://github.com/ouroboric-dev/odin/pull/105).
- [x] **RL-T09 Does the implementer's session reach the services?** Layer `ouroboric` (a script). Size S.
  Depends on: RL-T00.
  - Accept: a free scripted session on the real engine, in a leaf of the Go realm, tries the database's address
    and the store's from the implementer's session; the answer, with the transcript, is written into this change's
    folder.
  - Test: the script's own test on the fake engine.
  - Done: [ouroboric#103](https://github.com/ouroboric-dev/ouroboric/pull/103) (the script and its test) and
    [yggdrasil#190](https://github.com/ouroboric-dev/yggdrasil/pull/190) (the answer:
    [probe-services.md](probe-services.md)). The session reaches both services.
- [x] **RL-T10 The Go implementer proves its data tests.** Layer `helheim-go`. Size S. Depends on: RL-T09.
  - Accept: the implementer prompt holds the case that RL-T09 found (the command that runs the tests behind the
    tag, or the command that compiles them), says that a task about data comes with such a test, and no longer
    says that no database is needed.
  - Test: the realm's prompt test for the sentences.
  - Done: [helheim-go#21](https://github.com/ouroboric-dev/helheim-go/pull/21).
- [x] **RL-T11 Why the sandbox's resolver timed out.** Layer `yggdrasil` (a note in this change's folder). Size S.
  Depends on: RL-T00.
  - Accept: the log of the failed check and the sandbox's network settings are read; a free run on the real
    engine looks the service's name up in a loop for ten minutes; the cause, or what was ruled out, is a backlog
    item.
  - Test: the repository's pre-commit (documents only).
  - Done: [yggdrasil#190](https://github.com/ouroboric-dev/yggdrasil/pull/190) (the note
    [probe-resolver.md](probe-resolver.md) and backlog B-292), with the loop of
    [ouroboric#103](https://github.com/ouroboric-dev/ouroboric/pull/103). The cause is in the firewall's `dnsmasq`.
- [x] **RL-T12 The proof on the real engine.** Layer `ouroboric` (script). Size S. Depends on: RL-T04, RL-T06,
  RL-T07, RL-T08, RL-T10, RL-T14d, RL-T15a, RL-T15b and RL-T16b merged.
  - Accept: a free scripted run on the real engine, on the "Example Studio" fixture: a task whose three reviewers
    each raise a finding in the first attempt passes in the second; a task that adds the operations of its
    contract text passes its contract gate by itself; a check whose service is stopped is run twice and the loop
    stops with `check-unavailable`.
  - Test: the smoke script's own test on the fake engine.
  - Done: [ouroboric#106](https://github.com/ouroboric-dev/ouroboric/pull/106) (`scripts/ygg-smoke-review-loop.sh`
    and its test). Run `20261208-223932-3aeccd`, with a `ygg` and sandbox images built from each component's
    `main` (odin `78ca614`), passed all 19 checks on its first run. Each of the three reviewers of `studio-T001`
    raised a finding in attempt 1, and attempt 2 closed the three. The move of `studio-T002` added `GET /version`,
    the one operation of its contract text, and its contract gate passed by itself. With the database of the Go
    leaf's sandbox stopped, the `integration` check of `studio-T003` ran twice, the run stopped at
    `check-unavailable` (exit code 3) with no attempt used, the approval was refused (exit code 2), and the
    rejection ran the checks and the reviewers and no implementer (exit code 0). The contract gate needs `oasdiff`
    on the host, which the machine did not have: backlog B-297, with B-295 and B-296.
- [x] **RL-T13 The build, again.** Layer: none (a run). Depends on: RL-T12, and the founder's yes with a cap.
  - Accept: the approved design, spec and plan of run `20261208-072415-eecfb4` are replayed for free, and the build
    runs with the roles of that run; the measures of the proposal's table are written beside that run's, for the
    tasks both built; what the run shows goes to the backlog.
  - Test: none. It is a paid run.
  - Done: run `20261209-014714-8f75c8` (2026-12-09 01:47 to 2026-12-10 13:04 UTC) finished all 27 tasks, none
    given up, for $20.44 billed (the founder raised the cap from $20 to $30 during the run). The tasks both runs
    built are T001 to T010, all reviewed by the same model as the run of 2026-12-08:

    | Measure, for a task | Run of 2026-12-08 | Wanted | This run, T001 to T010 | This run, all 27 |
    | --- | --- | --- | --- | --- |
    | Stops for a person | 1.7 | under 0.3 | 0.40 | 0.74 |
    | Implementer attempts | 5.1 | under 3 | 2.8 | 3.6 |
    | Reviews | 9 | under 7 | 5.1 | 7.3 |
    | Billed | $0.90 | under $0.70 | $0.47 | $0.64 |
    | Minutes | 42 | under 25 | 25 | 45 |

    Stops count the approval points that waited for a person; the run also stopped 5 times outside them (a lost mount, a
    model with no price, a bug of Odin, a pause of mine, the provider key's limit), 25 stops in all. Minutes are the task's working time, with waits for a person cut to 15 minutes. The
    later tasks are the web app's, where most stops came from a web leaf that could not see the API's contract
    (fixed since by the contract-input change) and from the reviewers' provider. What the run showed is in the
    backlog, B-319 to B-335.
- [x] **RL-T14a The failure kind `service`.** Layer `gungnir`. Size S. Depends on: RL-T00.
  - Accept: `ygg.check/v1` takes the kind `service`; the reason `check-unavailable` is a known escalation reason
    where `gungnir` lists them.
  - Test: the schema's tests for a result with that kind.
  - Done: [gungnir#57](https://github.com/ouroboric-dev/gungnir/pull/57).
- [x] **RL-T14b The loop and a check with no service.** Layer `jormungandr`. Size S. Depends on: RL-T14a merged.
  - Accept: a check outcome says that its service did not answer; the loop asks for that check once more in the
    same attempt, raises no finding, uses no attempt, and escalates with `check-unavailable` on the second.
  - Test: the loop's tests with scripted steps: unavailable then passed (the round goes on); unavailable twice
    (escalated, the attempt's number unchanged).
  - Done: [jormungandr#16](https://github.com/ouroboric-dev/jormungandr/pull/16).
- [x] **RL-T14c Odin and a check with no service.** Layer `odin`. Size M. Depends on: RL-T14b merged.
  - Accept: a failed check whose failures are all of the kind `service` is the loop's unavailable outcome; the
    gate file and the two decisions of the delta (§7.3): a rejection runs the checks and the reviewers again and
    not the implementer, an approval is refused; an unattended run blocks the task; the metrics count no attempt.
  - Test: an engine test with a scripted check: once unavailable (no stop); twice (stopped, exit 3, an approval
    refused, a rejection that runs the check again and passes).
  - Done: [odin#111](https://github.com/ouroboric-dev/odin/pull/111).
- [x] **RL-T14d The Go realm's checks ask their services.** Layer `helheim-go`. Size S. Depends on: RL-T14a merged.
  - Accept: the `integration` check asks the database and the store before its tests and again after a failed
    test; a service that does not answer gives one failure of the kind `service` that names it, and no test
    failure.
  - Test: the realm's check tests on a fixture with no database: before the tests, and after a failed test.
  - Done: [helheim-go#20](https://github.com/ouroboric-dev/helheim-go/pull/20), with
    [gleipnir#51](https://github.com/ouroboric-dev/gleipnir/pull/51), which this list did not foresee: the realm's
    checks write their result with `ygg-check-result`, which had to take the kind `service` first.
- [x] **RL-T15a The Go implementer and a task's texts.** Layer `helheim-go`. Size S. Depends on: RL-T00.
  - Accept: the implementer prompt says: where the task's contract text and its words disagree, follow the
    contract text and name the disagreement in the answer.
  - Test: the realm's prompt test for that sentence.
  - Done: [helheim-go#19](https://github.com/ouroboric-dev/helheim-go/pull/19).
- [x] **RL-T15b The web implementer and a task's texts.** Layer `midgard-react`. Size S. Depends on: RL-T00.
  - Accept and test: as RL-T15a, for the web realm.
  - Done: [midgard-react#52](https://github.com/ouroboric-dev/midgard-react/pull/52).
- [x] **RL-T16a The book takes a person's overruling.** Layer `jormungandr`. Size S. Depends on: RL-T00.
  - Accept: the book closes an open finding of a reviewer as `overruled` with a person's reason as proof; it
    refuses a finding of a check and a finding that is not open; the reviewer's repeat of the claim at the same
    location does not reopen it, and at another location does; the change says that a person overruled it.
  - Test: the book's tests for those five cases.
  - Done: [jormungandr#15](https://github.com/ouroboric-dev/jormungandr/pull/15).
- [x] **RL-T16b `ygg reject --overrule`.** Layer `odin`. Size M. Depends on: RL-T16a merged, and GU-T09 merged.
  - Accept: the flag of the delta (§4.6), at a gate inside a task and at a loop that gave up; the two refusals,
    each changing nothing; the `finding_overruled` ledger event with its note; the finding is not in the
    implementer's `open_findings`; the run's report and `ygg status` list it apart from a check's overruling.
  - Test: an engine test with a scripted loop: a reviewer holds one finding for three attempts, the rejection
    overrules it, the reviewer repeats it and the loop passes; a CLI test for each refusal.
  - Done: [odin#110](https://github.com/ouroboric-dev/odin/pull/110).

---
title: "Dashboard checks the engine before Approve or Reject proposal"
status: draft
date: 2026-12-21
related: []
---

## Why

The dashboard starts `ygg approve` or `ygg reject` with the environment it was started in. When that environment lacks the container engine, the approval is accepted and the person sees it work. The run then fails at the next step, the pointer move, with 'the sandbox didn't start' and no cause. Two runs failed this way on 2026-12-20. The person should learn the cause at the button, before anything is approved that cannot run.

## What changes

- Before the dashboard starts an approve or a reject that will start a sandbox, it checks that the container engine named in the run's project configuration answers.
- When the engine does not answer, the dashboard refuses the button. The message names the cause: which engine, and that it did not answer. The gate stays pending and no process starts.
- When the engine answers, Approve and Reject work as they do now.

## What does not change

- The refusals the answer routes already make, and their order: same origin, unknown run, bad body, missing gate or reason, run not waiting, run being answered, run locked by another process.
- An answer that needs no sandbox is never refused for the engine's state.
- The command run for an approve or reject, its arguments, its detached start, and the answer log the run view reads.
- The guardrail stops, approval points and sandbox hardening checks. The dashboard check adds a refusal and removes none.
- The text of 'ygg doctor' engine reports.
- The files of the other leaves (engine/gleipnir, engine/gungnir, engine/jormungandr).

## Leaves

The leaves the change expects to touch:

- engine/odin

## Success criteria

- With an engine that does not answer, a POST of approve for a run waiting at a gate that starts a sandbox is refused, and the refusal text names the engine and says it did not answer.
- After such a refusal the run is still pending at the same gate and no ygg process was started.
- With an engine that answers, the same POST starts the process and gets the accepted answer as before.
- The same holds for reject.
- A new test for the unreachable engine fails on the current code because the approve is accepted, and passes after the change.
- The existing graphserve tests still pass.

## Risks

- The dashboard's check may disagree with the environment of the spawned ygg process if the two differ. The check must use the same environment the process will get.
- The engine check costs time on each button press. A slow engine could slow the click.
- Tests of the answer routes use a fake starter and have no engine. They may pin the old behaviour and need a way to say the engine answers.
- Which gates start a sandbox is not stated in the request. A wrong list would refuse too much or too little.
- The second half of the item, the empty tail of the sandbox error, cannot be done in odin alone (see notes and q1).

## Decisions

- **Decided 2026-12-21:** Check the engine in the dashboard before starting the process, and refuse the button on failure.
  The request asks for this: nothing should be approved that cannot run.
- **Decided 2026-12-21:** Limit the change to the leaf engine/odin.
  The request's rules allow one leaf only.

## Open questions

- **q1:** The item also asks that the sandbox-failure error carry the tool's own last lines. In the copy, the empty tail comes from the sandbox driver in engine/gleipnir, which keeps only the tool's error stream (the devcontainer tool, run with JSON logging, may write its failure to the output stream). Odin never sees the output. This half cannot be done in odin alone, and the rules forbid editing gleipnir. Should this half be dropped from B-498, or split into a separate item for gleipnir?
  (Who can answer: The backlog owner)
- **q2:** The item names the pointer move's error text in the pointer package. That package is guarded by odin's guardrails.yaml, so any change there stops the run for a person. Odin's code only wraps the error it gets, so the text there is not the cause of the empty tail. Should the pointer package stay out of this change?
  (Who can answer: The backlog owner or the guardrail approver)
- **q3:** Which gates count as 'will start a sandbox'? The request does not list them. Should the check run on every approve and reject, or only at the gates after which the run starts a sandbox?
  (Who can answer: The backlog owner)
- **q4:** Should the check also refuse a rootful engine, as 'ygg doctor' does, or only an engine that does not answer?
  (Who can answer: The backlog owner)

## Notes

- Where the text 'the sandbox didn't start' is made: in the odin engine package, which wraps the error of the sandbox driver. The text 'devcontainer up ... exit status 1:' with an empty tail is made in the gleipnir sandbox driver, which appends only the tool's error stream. I read both in the copy but did not run them.
- The pointer package's error text only formats the error it receives (`pointer move refused (WHY): ERROR`). I found no sandbox text there.
- odin's guardrails.yaml guards the pointer package, so a change to it would stop the run for a person. This proposal does not plan around that.
- 'ygg doctor' already checks that the configured engine answers and is rootless. The dashboard check can reuse that idea. I did not find the dashboard calling it now.
- I did not find in the copy how the dashboard learns the engine named by the run's project configuration. The later steps must check that.

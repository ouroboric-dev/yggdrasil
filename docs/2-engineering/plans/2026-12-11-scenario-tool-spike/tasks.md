---
title: Spike tasks, the tool for behaviour scenarios
status: accepted
date: 2026-12-11
related: [plan.md, prompt.md]
style: procedure
---

# Tasks: the tool for behaviour scenarios

- [x] **ST-T01: run the spike.** Done 2026-12-11: both tools passed every must-have and every scenario;
  playwright-bdd recommended. One agent session, with [prompt.md](prompt.md).
  - **Acceptance criteria:**
    1. The three scenarios of [plan.md](plan.md) run in Karate and in playwright-bdd against a copy of the built
       client gallery, and pass on it.
    2. Each scenario is shown to fail when the product breaks it (for scenario 1, the `/api` prefix stripped again,
       as before B-193's fix).
    3. `REPORT.md` holds the comparison table of plan.md's must-haves and measures, both tools' feature files side by
       side, and a recommendation with its reasons.
    4. No repo, no pull request and no running copy of the founder is changed.
  - **Named test:** the spike has no product code. Its proof is criterion 2: each scenario fails on a broken product
    and passes on a working one.
  - **Layer:** none (outside the repos, `~/ygg-it/spike-scenario-tool-<time>/`).
  - **Size:** S (a time box of about 3 hours of agent work).
  - **Depends on:** nothing. The founder's yes to start it.
- [x] **ST-T02: record the decision.** Done 2026-12-11: the founder chose playwright-bdd; B-336 records it. The founder picks the tool from the report. B-336 records it, and the change
  proposal for B-336 is written on it.
  - **Acceptance criteria:** B-336 names the tool and the reason, with a link to nothing outside the repos.
  - **Named test:** none (docs).
  - **Layer:** `docs/2-engineering/backlog.md`.
  - **Size:** S.
  - **Depends on:** ST-T01.

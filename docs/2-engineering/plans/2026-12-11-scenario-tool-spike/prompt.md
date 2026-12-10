---
title: Spike prompt, the tool for behaviour scenarios
status: draft
date: 2026-12-11
related: [plan.md, tasks.md]
style: procedure
---

# The prompt for ST-T01

Give the text below, whole, to one agent session working on the operator's machine. Fill in `<time>`.

---

You are running a time-boxed spike, about 3 hours, to choose the tool for behaviour scenarios in the factory. Read
`docs/2-engineering/plans/2026-12-11-scenario-tool-spike/plan.md` in the Yggdrasil umbrella first: it gives the
candidates, the three scenarios and what to compare. Backlog item B-336 gives the reason.

**Where you work.** Make a new folder `~/ygg-it/spike-scenario-tool-<time>/` and work only there. Change no repo,
open no pull request, push nothing. Never start or stop the container engine. Never read secrets or env files.

**The product.** Copy the built client gallery from `~/ygg-it/ui-rebuild-20261209-014602-project/` (`start.sh` and
`repos/`) into your folder. In your copy's `repos/web/serve.mjs`, make the web server forward `/api/...` to the API
unchanged (the fix of B-193; the line that forwards `url.slice("/api".length)` forwards `url` instead). Start it with
its own `start.sh`, on ports no other copy uses: set `YGG_PG_PORT`, `YGG_S3_PORT`, `YGG_MASTER_PORT`, `YGG_API_PORT`
and `YGG_WEB_PORT`, and leave port 3000 alone, which another person may be using. `start.sh` fixes two more ports,
SeaweedFS's volume (8081) and filer (8888): change them in your copy's `start.sh`, since another copy may hold them.
Postgres and SeaweedFS (`weed`) are on the machine. The product's brief is `~/ygg-it/ui-rebuild-20261209-014602-run/brief.md`, and its contract is
`repos/api/openapi.yaml` in your copy.

**The work.**

1. Write the three scenarios of plan.md in Gherkin, once per tool: Karate, and playwright-bdd. Find elements by their
   visible label or role, as the brief names them ("Email", "Password", "Download PIN"), not by CSS. A scenario's
   setup may use the API where the brief's screens are not the point. For the upload in scenario 2, make a small JPEG
   in the folder.
2. Run each scenario on the working product until it passes. Then show each one fails when the product breaks its
   rule: for scenario 1, undo the `/api` fix and restart; for scenarios 2 and 3, choose a break and say what it was.
   Put the product back afterwards.
3. Run the three scenarios 5 times with each tool, and record run time and any flaky result.
4. Fill in the comparison of plan.md for each tool: the must-haves (pass or fail, with the evidence), glue code in
   lines, the install size, how a failure reads (paste one), how a set of scenarios is chosen by tag, the result
   file it writes.
5. If both tools fail a must-have, try Robot Framework with the Browser library on scenario 1 only, and add it to
   the table.

**The report.** Write `REPORT.md` in your folder: first a one-screen summary with your recommendation and its
reasons, then the table, then the feature files of both tools side by side for each scenario, so a person who is not
an engineer can compare them, then the failure output you pasted, then anything that surprised you. Plain English,
short sentences, no company names.

**When you finish,** stop the product (send its `start.sh` a TERM), and reply with the summary and the path of
`REPORT.md`.

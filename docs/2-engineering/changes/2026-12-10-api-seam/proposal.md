---
title: One path for each API route, and a probe of the seam in the acceptance run
status: accepted
date: 2026-12-10
related: [delta.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md, ../2026-12-09-contract-input/proposal.md]
style: direction
---

# Change proposal: one path for each API route, and a probe of the seam

## Bottom line

The rebuild of 2026-12-09 finished its 27 tasks with every check passing, and its product could not sign anyone up:
every call from the browser reached the API at a path the API did not serve. Proof run 1 failed the same way
(backlog B-193). This change makes one rule for the path and adds a check that no leaf can stand in for:

1. **One path for each route.** Every path of the API's contract starts with `/api/`. The browser asks for that path,
   the web server and the dev and preview servers forward it unchanged, and the API serves the route at it. The
   health route is `/api/healthz`. The templates, the realm prompts and spec §9.3 say so.
2. **The contract probe.** In the acceptance run of a pointer move, after the API and the web server are up and
   before the leaf's Playwright specs, a factory script calls every operation of the API's contract through the web
   server's port. An operation fails when its answer is one the contract does not declare, or the very answer of a
   path with no route. Each failure is a finding that names the method and the path.

**The founder chose this on 2026-12-10 after grading the rebuild by hand.** It costs no model tokens: the probe is
deterministic, and took under half a second for the 33 operations of the rebuild's contract.

## Why

The facts are from the rebuild `20261209-014714-8f75c8`, its product as built, and the code of `midgard-react` and
`helheim-go` at their `main` of 2026-12-10.

- **The web server took `/api` off.** `serve.mjs` (the template's and the copy the checks bake in) forwarded
  `/api/auth/signup` to the API as `/auth/signup`. The dev and preview servers did the same (`vite.config.ts`,
  `rewrite`). Spec §9.3 said so.
- **The API served its routes with `/api`.** The plan's contract named every path under `/api`, and the API leaf
  registered `POST /api/auth/signup`. The Go realm's prompt and template said nothing about the prefix; its template
  served `/healthz` at the root.
- **Sign-up failed in the browser.** Proved by hand on 2026-12-10 on a copy of the product (`start.sh`):
  `POST /api/auth/signup` through port 3000 answered `404 {"error":"not found"}`; the same request to the API's own
  port answered `201`. A one-line change to `serve.mjs` that keeps the path made sign-up work.
- **No check could see it.** The acceptance run starts the real API behind the baked web server, then runs the web
  leaf's Playwright specs. All 8 of the leaf's spec files that touch the API answer every API call with a stand-in
  (`page.route(...)`), so the run never sent one request to the real API. Each leaf's checks look at one leaf.
- **The web leaf had drifted from its template.** The template's client took `/api` as its base and contract paths
  without it; the leaf's code called `api.GET("/api/galleries", { baseUrl: window.location.origin })`, to follow a
  contract whose paths had `/api`. Two rules lived side by side, and each leaf kept one.
- **Side finding: the screens check's stand-in answers never matched.** `lib/screens.mjs` matched an answer's path
  against the request's path with `/api` taken off. The plan's three answers had `/api` in their paths, so none
  applied, and those views were photographed with the success answer. The same rule fixes it.

## The design

### The rule

- The API's contract names every path under `/api/`. The template's contract has `/api/healthz`.
- The web leaf's client takes the page's origin as its base and the contract's paths as they are
  (`api.GET("/api/healthz")`).
- `serve.mjs`, and the dev and preview proxies of `vite.config.ts`, forward `/api/...` with the path unchanged.
  The baked copies the checks use are the same files.
- The Go template registers `GET /api/healthz` and no root `/healthz`. Its catch-all still answers 404.
- The screens check matches a stand-in answer's path against the whole request path.
- The realm prompts and the templates' `AGENTS.md` say it: "Every path of `openapi.yaml` starts with `/api/`".

### The probe

`midgard-react` `devcontainer/checks/lib/probe.mjs`, run by `accept-e2e.sh` when the project has an API leaf:

- It reads `repos/api/openapi.yaml` with the YAML parser already baked beside the checks (`/opt/ygg/a11y`). No new
  package.
- First a control: `GET /api/ygg-probe-no-route` through the web server must answer 404. Any other answer (the
  bundle's `index.html` from a server that forwards nothing, a 401 from a gate before the routes) leaves the probe
  unable to tell a route from none, and fails the run.
- Then each operation: a path outside `/api/` fails without a request. Otherwise one request, with no cookie and no
  credential, `ygg-probe` for each path variable, `{}` as the body of an operation that takes JSON, and no redirect
  followed. It fails when the answer has the control's status and body byte for byte (no route, or a web server that
  changes the path), when the status is not declared for the operation (`default` and `4XX` ranges count), or when
  there is no answer.
- **Noise.** Undeclared 400, 401, 403, 413, 415, 422 and 429 do not fail: the probe's own request explains them (no
  session, a placeholder, an empty body, many calls). The probe checks the seam, not that the contract is complete.
  A route the API lacks is still caught whatever its status, by the control.
- One line per failing operation; `ygg_lines test` makes each line a failure of kind `test` in the typed result.

### Where it runs

In the acceptance run of each pointer move, after the API and the web server are up and before Playwright: a seam
that is broken fails fast, before the specs. It does not run in a task's loop, where the web leaf runs against a
mock of its own copy of the contract, nor for a product with no API leaf.

## What does not change

No approval point, sandbox rule, policy or write access changes. The leaf's own specs keep their stand-ins: this
change adds a check beside them; it does not judge them. A product built before this change is not migrated.

## How it is proved

- **The run's product, as built** (its API and web leaves, its contract, its own Postgres and SeaweedFS), with the
  probe from this change:
  - behind the baked `serve.mjs` of `main`: 33 of 33 operations fail, each "answered 404, the same answer as a path
    with no route";
  - behind the baked `serve.mjs` of this change: the 32 operations under `/api` pass, with no excused answer needed;
    the one that fails is the old template's `GET /healthz`, outside `/api`, which this change moves.
- **Tests, each seen failing first:** `midgard-react` `TestTheContractProbe` (7 cases against a Go API and a web
  server made in the test: a stripping server, a route never registered, a path outside `/api`, an undeclared 500,
  excused answers, a server that forwards nothing, an unreadable contract), the acceptance run's order and typed
  failures (`TestAcceptanceChecksTheAPIKeepsWhatTheWebCopyPromisesThenRunsBothAgainstEachOther`), `TestServeForwards`,
  `TestTheDevAndPreviewServersForwardTheAPIPathUnchanged`, `TestTheTemplatesContractNamesEveryPathUnderTheAPIPrefix`;
  `helheim-go` the template's server tests, `TestPromptNamesThePathRule`,
  `TestTheTemplatesContractNamesEveryPathUnderTheAPIPrefix`.
- The smoke scripts' fixtures move their routes under `/api` (`/api/healthz`, `/api/version`), and their tests pass.
  The smoke runs themselves need the container engine and were not run.

## Questions for the founder

Each was decided as written above; say if you want another answer.

1. **The root `/healthz` goes.** Nothing outside the templates calls it, and one route with two paths is the kind of
   double rule this change removes. The other way: keep both.
2. **The excused answers.** A contract that leaves out a 401 is not failed by the probe. The other way: a strict
   probe, which would also check that the contract declares every answer, and fail more moves for that.
3. **Only at the pointer move.** The probe needs the real API, which only the acceptance run has. A cheaper rung that
   would catch a wrong path one task earlier is left as a follow-up: the Go realm's contract check could refuse a path
   outside `/api/` (AS-T05).
4. **The planner is not told.** The planner's prompt is the process library's file. The rule reaches the plan
   through the templates' contract and the realm prompts, and the probe catches what slips. A line in the planner's
   prompt is a follow-up, with the library session (AS-T06).

## Size

M: about 450 changed lines of code and tests in `midgard-react` (the probe and its tests are 300 of them), 90 in
`helheim-go`, 70 lines of fixtures in `ouroboric`, and this document with the spec's §9.3.

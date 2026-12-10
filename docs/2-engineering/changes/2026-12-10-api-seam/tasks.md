---
title: Tasks for one path for each API route, and the contract probe
status: accepted
date: 2026-12-10
related: [proposal.md, delta.md]
style: spec
---

# Tasks: one path for each API route, and the contract probe

The founder chose the change on 2026-12-10. Each task starts from its repository's `origin/main`, writes its named
test first and sees it fail, and ends with one pull request opened with `ouroboric/scripts/pr-open.sh`. Sizes: S is
under 100 changed lines, M is 100 to 400. No task needs a paid run.

```text
built:  AS-T01 (yggdrasil), AS-T02 (helheim-go), AS-T03 (midgard-react), AS-T04 (ouroboric)
merge:  AS-T01 ── AS-T02 ── AS-T03 ── AS-T04
later:  AS-T05 (helheim-go), AS-T06 (library session)
```

Merge order: AS-T02 before AS-T03, so that a product made from the templates between the two merges never has a web
template that asks for `/api/healthz` while the Go template serves `/healthz`. AS-T04's fixtures follow the templates,
so it merges last.

- [ ] **AS-T01 The proposal and spec §9.3.** Layer `yggdrasil`. Size S. Depends on: the founder's choice.
  - Accept: this change's proposal and tasks; spec §9.3 says the web leaf forwards `/api/` with the path unchanged,
    that every contract path starts with `/api/` and is the API's route, and that the acceptance run probes it.
  - Done: [yggdrasil#226](https://github.com/ouroboric-dev/yggdrasil/pull/226).
- [ ] **AS-T02 The Go realm serves its routes under `/api`.** Layer `helheim-go`. Size S. Depends on: AS-T01.
  - Accept: the template registers `GET /api/healthz` and no root `/healthz`; its `openapi.yaml` names
    `/api/healthz`; the implementer prompt and the template's `AGENTS.md` say every path of `openapi.yaml` starts with
    `/api/` and is served at that path, which the web leaf forwards unchanged.
  - Test: the template's `TestTheHealthRouteIsUnderTheAPIPrefixOnly` and its moved health tests,
    `TestPromptNamesThePathRule`, `TestTheTemplatesContractNamesEveryPathUnderTheAPIPrefix`.
  - Done: [helheim-go#24](https://github.com/ouroboric-dev/helheim-go/pull/24).
- [ ] **AS-T03 The web realm forwards the path unchanged, and the probe.** Layer `midgard-react`. Size M. Depends on:
  AS-T01.
  - Accept: `serve.mjs` (template and baked copy) and both `vite.config.ts` forward `/api/...` unchanged; the
    template's client base is the page's origin and its contract names `/api/healthz`; the screens check matches an
    answer's whole path; `lib/probe.mjs` and its step in `accept-e2e.sh`, as the proposal says; the prompt and the
    template's `AGENTS.md` say the rule.
  - Test: `TestTheContractProbe`, `TestAcceptanceChecksTheAPIKeepsWhatTheWebCopyPromisesThenRunsBothAgainstEachOther`,
    `TestServeForwards`, `TestTheDevAndPreviewServersForwardTheAPIPathUnchanged`,
    `TestTheTemplatesContractNamesEveryPathUnderTheAPIPrefix`, the capture rung's test with `/api` paths.
  - Done: [midgard-react#57](https://github.com/ouroboric-dev/midgard-react/pull/57).
- [ ] **AS-T04 The smoke fixtures under `/api`.** Layer `ouroboric`. Size S. Depends on: AS-T02, AS-T03.
  - Accept: the scripted runs of `ygg-smoke-review-loop`, `ygg-probe-services`, `ygg-smoke-captures`,
    `ygg-smoke-giveup` and `ygg-smoke-screens` name `/api/healthz` and `/api/version`, in their contracts, routes,
    answers and checks.
  - Test: those scripts' tests under `scripts/tests/`. The smoke runs need the engine; the founder runs them.
  - Done: [ouroboric#109](https://github.com/ouroboric-dev/ouroboric/pull/109).
- [ ] **AS-T05 The Go realm's contract rung refuses a path outside `/api/`.** Layer `helheim-go`. Size S. Depends on:
  AS-T02. Not built: a follow-up, so a wrong path fails in the API's own loop, one task before the probe would see it.
- [x] **AS-T06 The planner writes contract paths under `/api/`.** Layer `voluspa` and `jormungandr` (the plan step's
  prompt and its mirror). Size S. Done: [voluspa#29](https://github.com/ouroboric-dev/voluspa/pull/29) and
  [jormungandr#25](https://github.com/ouroboric-dev/jormungandr/pull/25), byte-identical, with the library session's
  clearance.

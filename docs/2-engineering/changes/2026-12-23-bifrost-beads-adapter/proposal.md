---
title: "bifrost-beads: a tracker adapter for beads proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The accepted tracker adapters design promises three adapters: backlog.md, GitHub Issues and beads (§3, §5.6). Today Bifrost holds only one, bifrost-backlog, in trackers/backlog/. An operator who keeps work in beads cannot list, read, add, update or delete items through ygg. The design also wants more than one adapter soon, so that the shape of one tracker does not leak into the contract. Backlog item B-531 asks for the beads adapter.

## What changes

- Bifrost gains a new program, bifrost-beads, in trackers/beads/. It speaks the same tracker adapter protocol as bifrost-backlog: one JSON request on standard input, one JSON answer on standard output.
- bifrost-beads works on a beads database the operator has already set up, by running the operator's installed bd program. It hosts and installs nothing.
- An item's state is its bd status, unchanged. A change of state is made with bd update, add with bd create, delete with bd delete, and a comment is a bd comment (design §5.6).
- describe names the beads tracker type, the protocol version, the optional fields it fills and what it can do.
- The adapter's docs say that bd has one closed status, so a project that wants the dropped stage must set up a custom bd status for it and name it in its map.
- The adapter's docs name the bd versions it was tested with, because beads changes fast and one of its upgrades cannot be undone (design §5.6).
- Bifrost's architecture page gains a bifrost-beads section beside the bifrost-backlog one.
- The adapter's tests, including Gungnir's conformance suite, run against a fake bd, so they need no real beads install.

## What does not change

- bifrost-backlog, its behaviour, its tests and its program name stay as they are.
- The tracker adapter protocol, the item and the conformance suite stay as Gungnir defines them. Bifrost defines no interface of its own (AGENTS.md: interfaces live in gungnir).
- Bifrost's only module dependency stays github.com/ouroboric-dev/gungnir at the pinned version. No beads library is added.
- No other leaf changes: not Gungnir, not Odin, not the umbrella's config or backlog.
- The adapter speaks only in the tracker's own state words. ygg alone maps states to stages (design §5.4).
- The adapter never puts a credential in any output, and runs on the operator's machine, never in a sandbox.
- The paths guarded by bifrost's guardrails.yaml (.github/workflows/**) are not touched.
- Backlog item B-531 stays open after this change, until the adapter has been tried with a real bd.

## Leaves

The leaves the change expects to touch:

- integrations/bifrost

## Success criteria

- go test ./... in integrations/bifrost passes, with a test of bifrost-beads that runs Gungnir's conformance suite against the program and a fake bd.
- That conformance test failed before the adapter existed, because there was no bifrost-beads program to build.
- No case of the conformance suite is reported as failed for bifrost-beads; any case the fake bd cannot provoke is reported as skipped, not passed.
- go vet ./... in integrations/bifrost reports nothing.
- bifrost-beads answers describe with the beads tracker type and protocol version 1.
- The adapter's docs say that the dropped stage needs a custom bd status, and name the bd versions it was tested with.
- Bifrost's go.mod requires no module beyond those it requires today.
- No test runs a real bd program or needs beads installed.
- The existing bifrost-backlog tests still pass unchanged.

## Risks

- The fake bd may not behave as a real bd does: its output, its errors or its statuses. The tests can pass while a real bd fails. This is why B-531 stays open until a real trial.
- bd's command-line output is not a protocol Ouroboric controls. A bd upgrade can change it and break the adapter.
- Some conformance cases, such as a list over several pages, a rate limit or a refused transition, may be hard to make a fake bd provoke. They then show as skipped and stay untested.
- The pinned Gungnir has no mapped_states field in the request yet (design §5.4, B-574/B-575). If beads needs it, for example to tell a custom status from another word, the adapter cannot get it without a Gungnir change, which is outside this leaf.
- If the right protocol answer for beads needs a change to Gungnir's protocol or suite, the item cannot be done in this leaf alone and the run must stop.
- bd may need its database found from a folder; if the request's scope does not lead bd to it, the adapter may work on the wrong database.

## Decisions

- **Decided 2026-12-23:** bd has one closed status, so the dropped stage needs a custom bd status, and the adapter's docs say so.
  Decided in backlog item B-531: done and dropped must be told apart, and bd alone cannot.
- **Decided 2026-12-23:** The adapter's tests run against a fake bd, and B-531 stays open until the adapter has been tried with a real one.
  Decided in backlog item B-531: tests must not need beads installed, but a fake alone does not prove the adapter works.
- **Decided 2026-12-23:** The adapter is bifrost-beads in trackers/beads/ of Bifrost, and it uses bd update, bd create and bd delete and bd comments, with the bd status as the item's state.
  The accepted tracker adapters design, §5.3 and §5.6, which B-531 names as its fix.

## Open questions

- **q1:** What tracker type word does bifrost-beads give in describe, and that a project names in umbrella.yaml: beads, bd, or another?
  (Who can answer: The founder, as owner of the tracker adapters design.)
- **q2:** Should the docs propose a name for the custom bd status that holds dropped (for example dropped), or leave the name to each project's map?
  (Who can answer: The founder.)
- **q3:** Which bd versions should the adapter name as tested, given that its tests use a fake bd and the real trial comes later?
  (Who can answer: The founder, or whoever tries the adapter with a real bd.)
- **q4:** What does the request's scope mean for beads: the folder of the operator's working copy that holds the beads database, as design §5.4 suggests for a local database?
  (Who can answer: The founder.)
- **q5:** What does describe answer for whether the tracker is public: no, since a beads database is local, or unknown, since it may be committed to a public repository? Design §5.7 treats unknown as public.
  (Who can answer: The founder.)
- **q6:** Which optional item fields should the adapter fill from bd (url, parent, depends_on, priority, labels)? The design leaves this to each adapter.
  (Who can answer: The founder, or the plan step once the bd output is known.)

## Notes

- The copy has no beads code, no fake bd and no record of which bd commands or output formats to use; the design names only bd update, bd create and bd delete. The bd output format is not in the copy.
- B-529 (bifrost-backlog), which B-531 depends on, is marked done (bifrost #3) in the umbrella backlog.
- The pinned Gungnir TrackerRequest has no mapped_states field, though design §5.4 records it as decided on 2026-12-23. This change does not add it; it lives in Gungnir.

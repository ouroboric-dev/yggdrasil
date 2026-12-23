---
title: "bifrost-github: a tracker adapter for GitHub Issues proposal"
status: draft
date: 2026-12-23
related: []
---

## Why

The accepted tracker adapters design promises three adapters: backlog.md, GitHub Issues and beads (§5.3, §5.6). Today Bifrost holds two of them, bifrost-backlog in trackers/backlog/ and bifrost-beads in trackers/beads/. There is no GitHub adapter, so a team that keeps its work in GitHub Issues cannot list, read, add, update or delete items through ygg backlog, or start a run from an issue with ygg run --item. The design's success says the same commands must work on a GitHub repository by changing config only. Backlog item B-530 asks for bifrost-github.

## What changes

- Bifrost gains a new program, bifrost-github, in trackers/github/. It speaks the same tracker adapter protocol as bifrost-backlog and bifrost-beads: one JSON request on standard input, one JSON answer on standard output, then it exits.
- bifrost-github works on the issues of one GitHub repository. The request's scope names the repository (for example acme/shop) and its url names the GitHub API (for example `https://api.github.com`), as the operator's factory.yaml entry gives them (design §5.4).
- The adapter reads its token from YGG_TRACKER_TOKEN, the one credential ygg gives it, and sends it only to the url of the request.
- An issue's state follows design §5.4: an open issue's state is its one label that the request's mapped_states names, or open when it has none; a closed issue is closed:completed or closed:not_planned. An open issue with two mapped labels is invalid.
- The adapter takes which labels are states only from mapped_states, which ygg sends. It does not treat labels with a fixed prefix as states. A label not in mapped_states is never a state.
- get returns one issue by its key; an issue whose state is invalid is refused. list returns the issues in the states asked for, complete over every page, and says how many it left out.
- A change of state sets or removes the mapped label, or closes or reopens the issue (design §5.6). A comment is a GitHub comment on the issue. add opens a new issue. delete removes an issue when the token has admin rights, and otherwise answers unsupported.
- describe names the GitHub tracker type, protocol version 1, the optional fields it fills and what it can do.
- Bifrost's architecture page gains a bifrost-github section beside the bifrost-backlog and bifrost-beads ones.
- The adapter has tests, including Gungnir's conformance suite run against the program.

## What does not change

- bifrost-backlog and bifrost-beads, their behaviour, their tests and their program names stay as they are.
- The tracker adapter protocol, the item, the mapped_states field and the conformance suite stay as Gungnir defines them. Bifrost defines no interface of its own (AGENTS.md: interfaces live in gungnir).
- The adapter speaks only in the tracker's own state words. ygg alone applies the map from states to stages; mapped_states never tells the adapter which stage a word belongs to (design §5.4).
- A credential never appears in any output, log or error message. The adapter runs on the operator's machine, never in a sandbox.
- No other leaf changes: not Gungnir, not Odin (B-575 is its own item), not the umbrella's config or backlog.
- Bifrost's only direct module dependency stays github.com/ouroboric-dev/gungnir. No new module is added.
- The paths guarded by bifrost's guardrails.yaml (.github/workflows/**) are not touched.

## Leaves

The leaves the change expects to touch:

- integrations/bifrost

## Success criteria

- go test ./... in integrations/bifrost passes, with a test of bifrost-github that runs Gungnir's conformance suite against the program.
- That conformance test failed before the adapter existed, because there was no bifrost-github program to build.
- No case of the conformance suite is reported as failed for bifrost-github, and any case its setup cannot provoke is reported as skipped, not passed.
- The conformance case unmapped-label runs for bifrost-github and passes: a label that is not in mapped_states does not become the issue's state.
- A test shows that an open issue with no mapped label has the state open, and one with two mapped labels is refused by get as invalid.
- A test shows that the token is sent to no host other than the request's url and appears in no answer or log line.
- bifrost-github answers describe with the GitHub tracker type and protocol version 1.
- go vet ./... in integrations/bifrost reports nothing.
- Bifrost's go.mod requires no module that it does not require today.
- The existing bifrost-backlog and bifrost-beads tests still pass unchanged.
- Bifrost's architecture page has a bifrost-github section that says what a state is, what scope and url mean, and that delete needs admin rights.

## Risks

- Odin does not yet send mapped_states (B-575 is open; the copy of engine/odin has no mapped_states). Until it does, ygg backlog and ygg run would give the adapter no mapped labels, so every open issue would read as open. The adapter can be built and tested through the conformance suite, which does send mapped_states, but it is not usable from ygg before B-575 lands.
- The Gungnir version pinned in bifrost's go.mod may predate mapped_states, LabelSetup or the unmapped-label case (B-574, gungnir #138). If so, go.mod needs a newer Gungnir; that is a version bump of an existing dependency, not a new one, but it may change what the existing adapters' conformance tests check.
- Tests cannot use a real GitHub repository and token by default. A fake GitHub API in the tests may not behave like the real one: its pages, errors, rate limits and rights. The tests can pass while the real GitHub fails.
- GitHub's API is not a contract Ouroboric controls. A change to it can break the adapter.
- GitHub labels are shared with other uses. A person who adds a second mapped label by hand makes the issue invalid, and list then leaves it out.
- delete needs admin rights and cannot be undone. A token with admin rights lets the adapter delete issues; ygg never deletes on its own (design §5.5), but a person's ygg backlog delete would.
- A pull request is an issue in parts of GitHub's API. If the adapter does not leave pull requests out, they could show as items.
- If the right protocol answer for GitHub needs a change to Gungnir's protocol or suite, the item cannot be done in this leaf alone and the run must stop.

## Decisions

- **Decided 2026-12-23:** ygg tells the adapter which labels are states, in mapped_states. The adapter does not take only labels with a fixed prefix as states.
  Decided in backlog item B-530 (with B-574 and B-575) and in design §5.4: a label shares its space with other words, and the project's map, not a naming rule, says which are states.
- **Decided 2026-12-23:** The adapter is bifrost-github in trackers/github/ of Bifrost. An open issue's state is its one mapped label or open; a closed issue is closed:completed or closed:not_planned; a change of state sets the label or closes; delete needs admin rights, else unsupported.
  The accepted tracker adapters design, §5.3, §5.4 and §5.6, which B-530 names as its fix.

## Open questions

- **q1:** What does the adapter do with a request that carries no mapped_states, as every request from ygg will until B-575 lands: treat every open issue as open, or refuse with an error?
  (Who can answer: The founder, as owner of the tracker adapters design.)
- **q2:** What tracker type word does bifrost-github give in describe: github, as the umbrella.yaml example of design §5.4 shows, or another?
  (Who can answer: The founder.)
- **q3:** Do the adapter's tests, the conformance suite included, run only against a fake GitHub API, or also against a real scratch repository when a token is given? If a real one, which repository and which token, and does B-530 stay open until the adapter has been tried with real GitHub, as B-531 does for beads?
  (Who can answer: The founder.)
- **q4:** When the state asked for is a mapped label, does the adapter also reopen a closed issue? And when it closes an issue, does it remove the issue's mapped label?
  (Who can answer: The founder, or the plan step.)
- **q5:** What does describe answer for whether the tracker is public: ask GitHub whether the repository is public, or answer unknown? Design §5.7 treats unknown as public.
  (Who can answer: The founder.)
- **q6:** Which optional item fields does the adapter fill (url, parent, depends_on, priority, labels), and does add set the labels a request holds? The design leaves this to each adapter.
  (Who can answer: The founder, or the plan step.)
- **q7:** How does the adapter keep the ids of add and of a comment, so that the same id sent twice leaves one issue or one comment edited in place (design §5.2)? A hidden marker in the issue or comment body, as the other adapters use, is one choice.
  (Who can answer: The founder, or the plan step.)
- **q8:** What is the item's key and ref: key as owner/repo#12 (design §5.1), and ref as the issue's number or GitHub's permanent node id, which survives a transfer to another repository?
  (Who can answer: The founder.)
- **q9:** Does the adapter support GitHub Enterprise, that is any url the request names, or only `https://api.github.com?`
  (Who can answer: The founder.)

## Notes

- B-530 depends on B-529 and B-575. B-529 (bifrost-backlog) is done (bifrost #3). B-575 (Odin sends mapped_states) is open, and the copy of engine/odin has no mapped_states. B-574 (the field in Gungnir) is done (gungnir #138), and the copy of engine/gungnir has it.
- The copy has no GitHub code in Bifrost, no fake GitHub API and no record of which GitHub API to use.
- I could not tell from the copy whether the Gungnir version pinned in bifrost's go.mod (v0.0.0-20261223101921-18d844deef89) already holds mapped_states and LabelSetup. The beads proposal said the pinned version had no mapped_states then.
- Bifrost's architecture page names trackers/internal/ for code the trackers share, but that folder does not exist in the copy.

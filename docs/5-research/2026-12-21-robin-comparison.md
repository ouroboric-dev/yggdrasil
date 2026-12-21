---
title: "Research: Robin, LangChain's software factory, compared with ours"
status: draft
date: 2026-12-21
related: [2026-12-21-langchain-langgraph-fit.md, research-task-triage-and-decomposition.md, 2026-12-20-change-graph-shapes-by-task-size.md, 2026-12-20-local-and-claude-models-on-the-change-graph.md, ../1-product/charter.md, ../1-product/roadmap.md]
style: research
---

# Research brief: Robin and Yggdrasil

Prepared 2026-12-21. The questions were what Robin is, how it is built, what it does that Yggdrasil does not, and the
reverse. It continues [the LangChain and LangGraph brief](2026-12-21-langchain-langgraph-fit.md).

**Answer [ANALYSIS]:** the two solve different halves of the same problem. Robin is a coding agent that a whole team
talks to in Slack and GitHub, and it is strong at everything around the code: how work arrives, how a person steers it,
and what happens to a pull request after it opens. Yggdrasil is strong at what Robin leaves to the model and to CI:
an approved plan, checks that decide whether work is done, and a sandbox with no GitHub credentials.
Using or forking Robin does not fit the charter. Four of its ideas are worth taking, first of all **what happens after
the pull request opens**.

## How to read the evidence labels

- **[MEASURED]**: measured in our own runs, in the brief that is linked.
- **[READ]**: read in source code or a primary document. Robin's code was read at commit [`667a1c0`][src] of 2026-12-21.
  Ours was read at each repo's `main` of the same day.
- **[CLAIMED]**: LangChain's own figure about its own product, not reproduced.
- **[ANALYSIS]**: reasoning from the above.
- **[UNVERIFIED]**: not confirmed; do not rely on it.

Nothing of Robin was installed or run. Every statement about its behaviour comes from reading.

## 1. What Robin is

Robin answers a mention in Slack, on a GitHub issue or pull request, or in Linear, and also works from a web page and on
a schedule. It opens a cloud sandbox, reads the code, makes the change, opens a pull request and reports back in the same
conversation. A second agent reviews pull requests. Its README calls it "an open-source software factory". LangChain also
calls it "our internal general-purpose agent", because staff use it for research and reports too ([post][frontier]).

**Who it is for [READ].** One team that trusts each other. The [installation guide][install] says it is "not for users who
require repository-level isolation within one deployment".

**History [READ].**

| Date | What changed |
| --- | --- |
| 2025-08-06 | [Open SWE launches][intro]: a manager, a planner whose plan a person approves by default, and a programmer with a reviewer inside, on LangGraph |
| 2026-03-17 | [Relaunched][relaunch] as a framework on Deep Agents: one agent with tools, and a choice of four sandbox providers |
| 2026-09-01 | The README calls it a software factory (`6813f87547`) |
| 2026-09-22 | "Remove plan mode and approval gates" (`b2c4f85718`) |
| 2026-10-16 | Every run moves to Managed Deep Agents, LangSmith's managed runtime. "The backend refuses to start without MDA" (`4550c8c6f3`) |
| 2026-11-05 | Renamed Robin (`b471e03690`) |

**Maturity [READ].** About 5,100 commits, 13 to 52 a day in the last two weeks, 11,340 stars and 191 database migrations. The
README warns to "expect breaking changes and rough edges" and says "we're not accepting issues or external contributions".
Public commits carry the id of a commit in a private repo, so the public repo is a copy of it.
LangChain says Robin handles "thousands of requests a day" there **[CLAIMED]**.

### Open source, but not self-contained

The licence is MIT for Robin's own code. Four things stand between that and running it yourself **[READ]**:

1. **The runtime is a LangSmith product.** The model loop, checkpoints, sandbox and tool calls all run on Managed Deep
   Agents, now named [Managed Agents][mda]. It is in beta on LangSmith's cloud, in your own cloud account, or on
   self-hosted LangSmith 0.18 or later. Self-hosted LangSmith is an Enterprise add-on.
2. **The public repo cannot build it as committed.** [`pyproject.toml`][pyproject] takes the runtime's SDK from `../sdks/`, a
   folder of the private repo. The SDK is also on PyPI under MIT (0.11.6), so a fork could point there **[UNVERIFIED]**.
3. **The web interface is not in the repo.** [`ui/README.md`][ui] says it moved to LangSmith's own frontend. What is left
   is a redirect and a proxy of about 1,300 lines.
4. **It is configured for LangChain.** [`mda/channels/github.py`][ghchannel] lists `langchain-ai` as the only account it acts in.

**README against code.** They disagree in three places, and the code is right in each **[READ]**:

- **Sandbox providers.** The README calls other providers "configurable". [`openswe/sandboxes/providers/`][providers] holds LangSmith
  only, and its docstring says "Managed Deep Agents creates every thread's sandbox".
- **Approval of workflow changes.** The README says that approval prompts guard pushes to workflow files. The guard protects only the
  paths an administrator lists. [The list is empty by default][settings], and [with an empty list every push passes][guardoff].
- **Reviewers.** The README says they are "instructed" not to push. The code also gives them a read-only token (section 4).

## 2. How it is built

| Part | What it does | Where |
| --- | --- | --- |
| Backend | Python and FastAPI. Holds the credentials, settings, review state and merge logic; plans each run | `openswe/`, about 199,000 lines |
| Agent runtime | Python on Deep Agents 0.7.53. Runs the model loop and the file and shell tools | `mda/` |
| Contract between them | Typed endpoints, each call signed with a token for that run | `packages/runtime-api/` |
| State | PostgreSQL for threads, reviews and settings; the managed runtime for checkpoints and memory | `openswe/database/` |
| Clients | Command line, an experimental macOS app, a mobile app | `cli/`, `desktop/`, `mobile/` |

For scale, Odin is about 51,000 lines of Go without its tests, and needs no server or database.

### One task, from mention to merge **[READ]**

1. Someone writes `@robin-agent` on a GitHub issue. [`mda/channels/github.py`][ghchannel] receives the webhook and forwards it to
   the backend; `mda/rt/github_routes.py` decides that it starts a run.
2. The backend works out the run's tools, models and limits in `agent_catalog()` (`openswe/server.py`) and signs a token.
3. The runtime opens the thread's sandbox (`mda/rt/managed_sandbox.py`) and starts the loop (`mda/rt/loop.py`).
4. The agent explores, edits and runs commands. Its prompt tells it to run linters and "only the tests directly related",
   and "never run the full test suite", because CI does that ([`working-with-code.md`][wwc]).
5. It pushes a branch itself. If an administrator has listed protected paths, [`workflow_push_guard.py`][pushguard] reads the shell
   command first and holds a push that touches one until the thread's owner approves.
6. It opens the pull request with a tool (`openswe/tools/open_pull_request.py`) that credits the person who asked.
7. Where automatic review is on, a separate reviewer thread reads the diff, posts findings on GitHub and may give
   a risk score (`openswe/reviewer.py`, `openswe/tools/publish_review.py`).
8. With `/baby-sit`, the backend watches CI and wakes the agent on a failure ([`openswe/baby_sit.py`][babysit]).
9. A person approves on GitHub or from a Slack card. If the team asked for review through Robin, Robin then merges as its
   GitHub App, when checks are green and nothing blocks it ([`human_review/merging.py`][merging]).

### Agents, models and context **[READ]**

- **Three kinds of run:** the coding agent, the reviewer, and a scout that prepares a guided walk through a pull request.
  The agent can start background workers, which share its sandbox.
- **Planning is optional.** There is no planning step and no plan to approve since September.
- **Models are a fixed list** of Anthropic, OpenAI, Google, Fireworks and xAI models ([`model_catalog.py`][models]). Every call
  goes through LangSmith's gateway, and that cannot be switched off. **There is no local model.**
- **A classifier picks the model.** An open-ended request goes to a strong model, a well-specified one to a cheaper one.
- **Context:** `AGENTS.md` files, skills, integrations over MCP, and a memory in two layers, one per person and one shared by
  the company, which the agent edits itself.

## 3. Side by side

Our column says what works today. Planned work is marked as planned.

| | Robin | Yggdrasil |
| --- | --- | --- |
| **Shape** | A service for a team, always on | A command line on one operator's machine |
| **How work arrives** | Slack, GitHub, Linear, web, schedule, API | A brief, or a backlog item through `ygg-backlog-run.sh`. GitHub planned (spec §15.1, §15.2) |
| **Plan** | Whatever the model does. No gate | Proposal, spec and plan as files, each behind a gate; the operator's mode sets which gates stop |
| **Steering a run** | A new message interrupts the run and it continues with it | Only at a gate, with a note or decisions |
| **Who says it is done** | The model, before the pull request; CI and people after | The check ladder and three reviewers, before the change lands |
| **Tests first** | Not required | A rung of the ladder (`tdd`) |
| **Retry bounds** | 5,000 model calls a run; 3 flaky reruns per commit in the CI watch | Three attempts by default, then it escalates or gives the task up |
| **After the pull request** | Watches CI, fixes, answers comments, handles the merge queue | Nothing. The run has ended |
| **Merge** | A person, or Robin after an approval | Odin lands in a local clone; a person merges on GitHub, always |
| **Sandbox** | A LangSmith cloud machine per thread, kept between messages | Rootless Podman on the operator's machine, per leaf |
| **Network** | Robin sets no allow list; LangSmith's organisation policy decides | Default deny, with an allow list per realm |
| **GitHub access in the sandbox** | A proxy adds a token, normally for every repo of the installation | None. Odin commits from the host |
| **Models** | A fixed list of hosted models | Claude Code, OpenCode and pi, with hosted or local models |
| **Cost control** | A dollar cap on automatic re-reviews; the gateway's spend policy | Caps per run and per day on turns, tokens and dollars, checked before each session |
| **Record** | PostgreSQL and LangSmith traces; an opt-in audit log | A hash-chained ledger and files in git |
| **Several repos** | One thread may work across them | One leaf a run. Several is a draft design ([multi-leaf changes][multileaf]) |
| **Parallel work** | Many threads at once | Tasks one after another. Planned (spec §15.3) |
| **Licence** | MIT | AGPL-3.0 |

## 4. Security, compared more closely

**Robin is good at keeping secrets out of the sandbox [READ].** The sandbox's configuration holds no credential. LangSmith's
proxy asks the backend for a header at each GitHub call (`openswe/sandboxes/proxy_callback.py`). Threads started by events on
public repos get a token for that one repo.

**Reviewers are safer than the README says [READ].** Their sandbox gets a read-only token for one repo
([`sandbox_access.py`][access]).

**The weak point is what the coding agent's token can do [READ].** The guard on protected paths is off until someone lists a path. When
it is on, it works by parsing shell commands, and the README admits it covers "detected Git pushes, not every possible shell or
API write". It has already failed once: until version 0.2.8, a subagent could push a workflow change without approval ([GHSA-wpjg-64mw-3qj9][ghsa], medium, 2026-09-18).
Yggdrasil's agent has no GitHub credential, so there is no push to guard.

**A merge without a person is possible, by configuration [READ].** A repo can let Robin's reviewer submit real approvals. The rule
for merging a requested review needs one approval from anyone but the author, and does not exclude Robin's own
([`merge_wait`][mergewait], `_latest_reviews_by_user`). So after two hours, Robin's approval could be the only one. The default
mode is `dry_run`, which only comments, and GitHub's branch rules still apply. This was read and not tried.

**Network [READ].** No file in Robin sets an allow list. [LangSmith's sandboxes][egress] can reach every hostname by default,
but organisations below Enterprise get a managed allow list that includes GitHub and the package registries.

**Our own open hole [READ].** B-216: a service container on an internal network can still send data out in DNS queries. The
agent's own container is not affected.

## 5. Gaps we have next to Robin

Ordered by how much they matter to an operator. Sizes are rough: S is days, M is one change proposal, L is several.

| # | Gap | What Robin does | What we have | Size | Already planned? | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **After the pull request** | [`baby_sit.py`][babysit] watches CI with no tokens spent while nothing changes, sorts each failure (caused by the change, flaky, unclear, outside), and stops after 3 reruns per commit. Review comments start a follow-up in the same thread | `ygg-run-prs.sh` opens the pull request and the run is over. B-505 is a real case: the pull request can fail `lint` after the loop passed | M | B-511, added after this brief | **Build**, on the GitHub remote |
| 2 | **Work arrives where people are** | GitHub, Slack and Linear | A terminal and a script for backlog items | L | GitHub: yes, spec §15.1 and §15.2, roadmap step 3. Slack: no | **Already planned** for GitHub; Slack **deliberately not** for one operator |
| 3 | **The model fits the task** | One classifier call on the first message. LangChain reports 42% lower cost a thread, $1.94 to $1.13, with no meaningful drop in completion **[CLAIMED]** | Fixed models per role, and a person picks `change` or `change-small`. That choice was 37 against 15 minutes on one small item **[MEASURED]** ([shapes brief][shapes]) | M | Researched ([triage brief][triage]); B-512, added after this brief | **Borrow the design**; start with the graph, not the model |
| 4 | **Steering a run** | A message interrupts the run, which goes on from its checkpoint (`openswe/dispatch.py`) | Notes and decisions at a gate only. The [run dashboard design][dash] leaves out stopping and resuming from the page | M | B-513, added after this brief | **Borrow the design**: a note read at the next attempt, recorded in the ledger |
| 5 | **Independent tasks side by side** | Each thread has its own machine | One task at a time; `ui-design` draws one screen at a time | M | Yes: spec §15.3, roadmap step 8, B-253 | **Already planned** |
| 6 | **Planning that sees the product** | The agent reads the repo before anything else | True of `change`. In `software`, design, spec and plan do not see what exists | M | Yes: B-225 | **Already planned** |
| 7 | **Work across repos** | One thread, several repos | One leaf a run | L | Yes: a draft design of 2026-12-21 | **Already planned** |
| 8 | **Quick approval of tiny changes** | A Slack card with the diff, at most 25 changed lines. Code enforces the limit ([`eligibility.py`][elig]); tests do not count, and a review can hide the parts its rules cover | The same gates for a small change, unless the operator sets the mode | S | No item found | **Borrow the design** once GitHub is in: size and paths decide, not the model |
| 9 | **Outcome scores on every run** | Each thread is scored for completion and for how often a person had to correct it | `ygg metrics` counts interventions, first pass and escalations, but says nothing after the merge | S | Partly: roadmap step 7 (Mimir) | **Borrow** one number: changes to a pull request after it opened |
| 10 | **Shared memory** | The agent edits a company memory that later runs load | The retrospective, skills and the journal, all in git and reviewed | – | – | **Deliberately not**: state lives in files and git, and a memory an agent edits alone is an unreviewed prompt |
| 11 | **Polished web, desktop and mobile clients** | Yes, though the web client is not open | Local pages for runs, graphs and the UI gate | – | – | **Deliberately not** now. It returns if founders must use the factory unassisted |

**Where Robin is plainly better [ANALYSIS].** It is easier to ask, easier to correct and faster to a first pull request. It
stays with the work until it merges. It has been used by a whole company every day, while our evidence is a handful of
measured runs by one operator.

## 6. Gaps Robin has next to us

| # | Gap | Evidence | Does it matter to Robin's users? |
| --- | --- | --- | --- |
| 1 | **Nothing but the model checks the work before the pull request.** Tests, linters and self-review are prompt instructions | [`task-execution.md`][taskexec], [`working-with-code.md`][wwc]. The code enforces the shape of pushes and pull requests, not test results | Less than it seems: a team with strong CI and reviewers catches much of it, later and at a person's cost |
| 2 | **It cannot run without LangSmith.** Runtime, sandbox and model gateway | [`AGENTS.md`][agents], [`registry.py`][providers], [customization guide][custom] | It rules Robin out for anyone who wants their own stack |
| 3 | **No agreed plan before code.** It had one and removed it | `b2c4f85718` | On a large or vague task, the first thing a person can judge is the finished pull request |
| 4 | **Wide GitHub access in the sandbox**, guarded by parsing commands | Section 4 | Yes, for repos that take content from strangers |
| 5 | **No cap on a run's cost in Robin itself.** The limit is 5,000 model calls | `mda/rt/graph.py`; `openswe/review/spend_cap.py` covers re-reviews only | Partly covered by the gateway's spend policy |
| 6 | **No local models**, and no model outside the list | [`model_catalog.py`][models] | Only for private or low-cost work |
| 7 | **No record that shows tampering, and no exact replay** | State is in PostgreSQL and the runtime's checkpoints. The [audit log][audit] is opt-in and leaves out shell commands | Mostly for regulated work |
| 8 | **No hidden acceptance test of the product built** | Its evals measure Robin: Terminal-Bench, 50 pull requests for the reviewer, and nightly replays of slow runs. No results are in the repo | It cannot say how often accepted work was wrong |
| 9 | **A fork is on its own** | No outside contributions; 13 to 52 commits a day | Yes, for anyone but LangChain |

### What our strictness costs us

- **Time.** A task took 13 to 23 minutes, of which about 7 was the leaf's whole unit suite, run even for a one-line change
  **[MEASURED]** ([shapes brief][shapes]). B-508 to B-510 plan scoped checks.
- **False stops.** The first small run lost about 15 minutes because `static` failed on ten lint findings that were already on
  `main` **[MEASURED]**. A check that fails for the sandbox's own reason has also cost an attempt (B-268).
- **Reach.** The factory cannot do a change that needs two leaves in one run, so work that Robin does in one thread becomes two
  runs and two merges.
- **Attention.** Every run needs an operator who knows the gates, the config and the terminal.

**[ANALYSIS]** These are costs of how the checks run, not of having them. Robin shows the other choice: hand the change
over sooner, and let CI and reviewers find the faults.

## 7. Use Robin, or fork it, instead of building ours?

### The case for

- It is real, MIT, and used every day. Its GitHub and Slack integrations hold more than a year of edge cases we have not met.
- Iteration 2 builds a small part of what Robin has already.
- Our check ladder could, in principle, become a tool or a middleware in Robin's loop.
- Managed Agents can be self-hosted, so "hosted only" would be an unfair objection.

### The case against

- **It breaks "No lock-in"**, the charter's first principle: one vendor for runtime, sandbox and gateway, one of them in beta.
- **It breaks "State lives in files and git".** Robin's state is a database and a managed runtime.
- **What we would add is the core.** Gates, a ladder that decides, a ledger and a sandbox without credentials would replace the
  middle of Robin and not extend it.
- **The fork would be large and alone:** four times Odin's size, in another language, with no web interface, against an upstream
  that takes no contributions.
- The last version without the managed runtime is from before 2026-10-16. A fork from there is independent, and also
  frozen before two months of fast work.

**[ANALYSIS] Verdict: do not use or fork it as our factory.** A team that already pays for LangSmith, has strong CI and wants an
agent in Slack this month should use Robin and not Yggdrasil. That is not who the [charter][charter] serves first. The answer
would change if we chose to serve teams through a hosted service.

## 8. What to take, in order

The founder answered on 2026-12-21: 1 and 2 are in the backlog as B-511 and B-512, for discovery, 3 is B-513, and 4 is
not taken for now.

1. **Stay with the pull request until it merges.** Take four rules from `baby_sit.py` and its skill: spend nothing while nothing
   changes, sort the failure before acting, bound the reruns, and treat CI logs as untrusted text. A failure caused by the
   change re-enters the task loop, so the ladder still decides. Record this now, so the GitHub remote is designed with room for it.
2. **Let a cheap step pick the size of the process.** Robin's question, "does the agent have to find out what to do, or was it
   told?", is a better test than task size alone. Try it by hand first: label finished backlog runs with it, and see whether it
   predicts when `change-small` was enough.
3. **Accept a note during a run**, read at the start of the next attempt and written to the ledger.
4. **Let size and paths unlock a quick approval.** Two of Robin's rules make this safe: code outside the model enforces the limits,
   and the policy is read from the default branch, so a change cannot rewrite the rules it is judged by
   (`openswe/review/approvals.py`). Odin already reads `guardrails.yaml` this way, at a commit it chooses.

Do not take the shared memory, the installation-wide token, the shell-parsing guard, or merging by the agent's own app.

## 9. What was not verified

- Robin was not run. Its speed, its quality and how it behaves under prompt injection are unknown to us.
- LangChain's figures: thousands of requests a day, and 42% lower cost. The same post says its evals do not measure the
  quality of the code in a pull request.
- That the public repo builds with the SDK from PyPI, or that Robin works on self-hosted LangSmith.
- The price of a deployment. It depends on LangSmith's plan, sandbox hours and model use.
- The path in section 4 by which Robin's approval alone leads to a merge. It was read in the code and not tried.
- Whether an administrator can add a network allow list through Robin's proxy settings.
- How LangSmith isolates its sandboxes from each other.
- "No item found" in section 5 means that a search of the backlog found none. An item under other words may exist.

[src]: https://github.com/langchain-ai/open-swe/tree/667a1c0af82db145d2bdb87fb0b4a3c242a8c884
[install]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/docs/INSTALLATION.md#repository-trust-model
[custom]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/docs/CUSTOMIZATION.md
[agents]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/AGENTS.md
[pyproject]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/pyproject.toml
[ui]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/ui/README.md
[ghchannel]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/mda/channels/github.py
[providers]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/sandboxes/providers/registry.py
[wwc]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/resources/prompts/system/working-with-code.md
[taskexec]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/resources/prompts/system/task-execution.md
[pushguard]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/middleware/workflow_push_guard.py
[settings]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/dashboard/settings.py#L438
[guardoff]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/middleware/workflow_push_guard.py#L869-L870
[babysit]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/baby_sit.py
[merging]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/human_review/merging.py
[mergewait]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/human_review/standard.py#L1099
[models]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/packages/runtime-api/src/runtime_api/model_catalog.py
[access]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/github/sandbox_access.py
[elig]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/openswe/expedited_review/eligibility.py
[audit]: https://github.com/langchain-ai/open-swe/blob/667a1c0af82db145d2bdb87fb0b4a3c242a8c884/docs/AUDIT_LOGS.md
[ghsa]: https://github.com/langchain-ai/open-swe/security/advisories/GHSA-wpjg-64mw-3qj9
[intro]: https://www.langchain.com/blog/introducing-open-swe-an-open-source-asynchronous-coding-agent
[relaunch]: https://www.langchain.com/blog/open-swe-an-open-source-framework-for-internal-coding-agents
[frontier]: https://www.langchain.com/blog/second-frontier-of-intelligence
[mda]: https://docs.langchain.com/langsmith/python/managed-agents-overview
[egress]: https://docs.langchain.com/langsmith/sandbox-auth-proxy
[multileaf]: ../1-product/design/2026-12-21-multi-leaf-changes-design.md
[dash]: ../1-product/design/2026-12-20-run-dashboard-design.md
[shapes]: 2026-12-20-change-graph-shapes-by-task-size.md
[triage]: research-task-triage-and-decomposition.md
[charter]: ../1-product/charter.md

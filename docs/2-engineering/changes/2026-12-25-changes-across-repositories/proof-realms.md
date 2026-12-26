---
title: "One request changes several repositories: the change graph on an API and on a website"
status: accepted
date: 2026-12-26
related: ["proposal.md", "delta.md", "tasks.md"]
---

# The proof of the change graph on an API and on a website

This page is the result of cross-repo-T001. The projects in it are made up, and every agent was a scripted one, so no
model was asked and nothing was paid. "Seen" is what a run showed. "Read" is what the code says and no run showed.

## Result

| Question | Answer |
| --- | --- |
| Does `voluspa/change` change an API? | **Yes** (seen) |
| Does it change a website that consumes the API? | **Yes, when the run is started with `--design`**; without it the task is given up (both seen) |
| Does it change a website that consumes nothing, at `repos/web`? | **Yes**, with `--design` (seen) |
| And at another path, `apps/site`? | **Yes**, since T024, also beside an API and the website that consumes it (seen); see [two websites](#two-websites-in-one-project) |
| Does one run change two websites that have different designs? | **No** (read); see [the design input](#the-design-input) |
| Does it compare a changed screen with a picture? | **No** (read); see [the screens](#the-screens) |
| Does the sandbox take a leaf of an umbrella inside a run's copy? | **Yes**, with Gungnir's `SandboxSpec.Validate` unchanged (seen) |
| Can a Go leaf take another module at a commit in its sandbox? | **Yes**, a public one (seen) |
| Does a planner's copy of the tree fit under the cap? | **Yes**: this company's whole tree is at three quarters of it (counted) |

What T001 asks for needed no fix in the realms, and none in the graph but `serves`.

## The smokes

`scripts/ygg-smoke-change.sh --leaf <kind>`, with a Voluspa whose `change` serves the three build realms. The
first three ended in `smoke-change: PASS`: one task landed in the leaf in its first attempt, the umbrella's pointer
moved, and the acceptance check of every realm of the project passed.

| Kind | Project | Checks that passed on the task |
| --- | --- | --- |
| `api` | `repos/api`, and `repos/web`, which consumes it | static, unit, tdd, contract, deps, security, authz, integration |
| `web` | the same | tokens, boundaries, static, unit, tdd, contract, deps, security, e2e, a11y, screens-build, screens |
| `standalone` | one website at `repos/web` | the same, and pages |

The fourth, `standalone --at apps/site`, ended in `smoke-change: FAIL`. Every check of the task passed, as at
`repos/web`. Then the acceptance check of `midgard-react` refused the pointer move, and the task was given up:

```text
== no API leaf and no contract: the web app calls no API
== build the web app
_: line 1: cd: repos/web: No such file or directory
```

The check takes the folder of the website from `YGG_WEB_DIR`, else `repos/web`, and Odin does not set that variable
(read). The delta says so, and T024 sets it. Without T024 the acceptance check passes only a website at `repos/web`.

Versions: Podman 6.2.1 (rootless), Linux; odin `2408313dbf93`, jormungandr `11668bcad7f0`, helheim-go `b326c2585adf`,
midgard-react `857f8327eb38`, niflheim-local `abcedc3dccc4`.

## Two websites in one project

`--leaf standalone --at apps/site` was run again with both parts of T024, and ended in `smoke-change: PASS` (seen). Its
project now has `repos/api`, `repos/web`, which consumes it, and `apps/site`, which consumes nothing. The task landed in
`apps/site`. At the move, the acceptance check ran for the API's realm, then for each website in a snapshot of its own:

| Website | What its check did |
| --- | --- |
| `apps/site` | no API: built and served the website, compared its style guide, ran its browser tests |
| `repos/web` | compared its contract with the API's, built and started the API, then the same steps, and called every operation of the contract |

The sandbox of the first website had stopped before that of the second started.

What it does not show: `apps/site` has no copy of a contract, so the run started no mock. The contract of `repos/api` had
one operation, `GET /api/healthz`.

**This run had limits that a usual run does not have:** every container had 1 CPU and 1 GB, set from outside by a wrapper
of the engine's client, since the factory has no such setting. No container ran out of memory; one reached the 1 GB. So
the run says nothing of how long a usual one takes.

Versions: odin `8a79d53a59d3`, midgard-react `611b8a5db70b`, gleipnir `a53cbea165c8`, voluspa `90bd226308f9`, the others
as above.

## The design input

The first check of a website, `tokens`, compares its folder `design/` with the design input of the run. A run that was
started without `--design` has none, so the check failed in the first attempt (seen):

```text
design:1: design-copy: the run gave no hash of a design input (YGG_DESIGN_SHA256), so design/ cannot be compared
with it; a run with a leaf that has a user interface is started with --design
```

It fails in every attempt, since the run has no hash to give (read). The scripted agent had no answer for a second and a
third attempt, so in this run those failed for that reason, and the task was given up.

The graph takes no design input, so nothing says so at the start. A person starts the run with
`--design <the website's folder>/design`.

A run has one design input, and every website is compared with it. So one request that changes two websites passes only
when their `design/` folders are the same.

## The screens

`change` has no UI design. The plan's Definition of Ready sends back a task that lists a screen which is not in the UI
design, so no task of `change` lists one. The checks `screens-build` and `screens` then have nothing to do, and say so.
A changed website is judged by its own tests, the browser tests, the accessibility check and the reviewers, and by no
picture.

## By hand: a leaf in a copy with an umbrella inside

The layout is that of R17: `products/shop` is an umbrella inside the copy, with a git folder of its own.

```text
<copy>/.git                                          a folder
<copy>/products/shop/.git                            a folder
<copy>/products/shop/.git/modules/repos/api          the leaf's git folder
<copy>/products/shop/repos/api                       the leaf, its .git a file that names the folder above
```

A small program called `Validate` and Gleipnir's driver with the leaf's **own umbrella** as `Parent`. `Validate`
accepted it. With the top of the copy as `Parent` it refused, because the git folder is not inside `<copy>/.git/modules`.
The sandbox started. `podman inspect` showed two mounts of the work container, and none is a git folder of an umbrella:

| Mount | |
| --- | --- |
| `<copy>/products/shop/repos/api` at `/u/repos/api` | read and write |
| `<copy>/products/shop/.git/modules/repos/api` at `/u/.git/modules/repos/api` | read only |

`git status` and `git log` worked inside. No landing was tried: Odin cannot land there before T006.

## By hand: a module at a commit

In the same sandbox, of the realm `helheim-go` with the hosts that its `pack.yaml` names:

- `go get github.com/ouroboric-dev/gungnir@c82aa6b` gave `v0.0.0-20261225235855-c82aa6bd716f`, through the module proxy.
- `go get github.com/google/uuid@<commit>` gave `v1.6.0`, the version that has that commit.
- `go mod tidy` ended well.

The proxy serves public modules only. A private module, or a commit that is not on the forge, cannot be fetched there.

## By hand: the size of a planner's copy

The committed files at `main` and at the pins, counted from git. The cap is 64 MiB and 10,000 files.

| Tree | Size | Files |
| --- | --- | --- |
| this company's, with every product and its leaves | 48.5 MiB | 5,107 |
| Yggdrasil alone, with its leaves | 35.3 MiB | 4,523 |

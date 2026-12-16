---
title: Realm standards
status: accepted
date: 2026-12-11
related: [README.md, ../docs/1-product/design/2026-10-18-ginnungagap-design.md, ../docs/1-product/design/2026-12-11-tree-and-standards-design.md]
style: spec
---

# Realm standards

These rules bind every realm repo. Ginnungagap follows them when it creates a realm. `YG-RE-01` is the first rule
of the realm standard. `RR-01` to `RR-27` are the realm readiness rules. They come from the
[Ginnungagap design](../docs/1-product/design/2026-10-18-ginnungagap-design.md#6-the-realm-readiness-checklist) and
the [realm readiness checklist](../docs/2-engineering/realm-readiness.md), which says how to check each one.

## YG-RE-01 (MUST) A check names its result after the check the pack names

Tightens: none

The typed result of a check carries the name that `pack.yaml` gives the check. That name is `YGG_CHECK_NAME` when it
is set, and otherwise the script's name without the realm's prefix. Every realm has a test that reads the checks of
its `pack.yaml` and fails when a script would give another name. Without it, the runner refuses the result as
contradicting its name, and a failing check reads as a fault of the realm instead of the task (B-319).

## The realm readiness rules

Each rule has a scope and a check. The scope is `all`, `build`, `document` or `runtime`: a rule applies to a realm of that kind. The check is `auto` (a script decides), `human` (a person judges) or `auto + human`. An assessment gives
each rule `met`, `partial`, `missing` or `n/a` (with a reason), and evidence for each: a link, a command and its
output, or a person's judgement. Every readiness rule is a MUST.

## RR-01 (MUST) The repo passes `check-repos.sh` (settings, security, ruleset), with `lint` required, and `test` where `ci.yml` exists

Scope: all. Checked: auto.

## RR-02 (MUST) `reuse lint` passes, with MIT on everything copied into products

Scope: all. Checked: auto.

## RR-03 (MUST) `lint.yml` exists and passes on `main`

Scope: all. Checked: auto.

## RR-04 (MUST) `ci.yml` runs the realm's own tests (pack, template, checks, Containerfile) in a job named `test`, and passes on `main`

Scope: all. Checked: auto.

## RR-05 (MUST) `AGENTS.md` carries the umbrella's invariants

Scope: all. Checked: auto.

## RR-06 (MUST) Gitleaks is in the pre-commit config

Scope: all. Checked: auto.

## RR-07 (MUST) `README.md`, `AGENTS.md` and `docs/architecture.md` follow the docs standard

Scope: all. Checked: auto.

## RR-08 (MUST) `pack.yaml` loads and validates against Gungnir at the version it declares

Scope: all. Checked: auto.

## RR-09 (MUST) Every shared piece matches its source

Scope: all. Checked: auto.

## RR-10 (MUST) The realm is a submodule of the `yggdrasil` umbrella under `realms/`, in `go.work` if it is Go, and in `check-repos.sh`'s lists

Scope: all. Checked: auto.

## RR-11 (MUST) The name follows `<realm>-<flavor>`, and was screened

Scope: all. Checked: human.

## RR-12 (MUST) The pack names the standard roles: the implementer prompt, the leaf template and the leaf checks, and holds no graph

Scope: build. Checked: auto.

## RR-13 (MUST) Every base image and service is pinned by digest and at least two weeks old

Scope: build. Checked: auto (the age is not read yet: B-413).

Two weeks give the world time to find the problems of a new release before we build on it. A known vulnerability is
another matter: one in the version we pin is worse than a possible unknown one in a newer release. When a newer
release fixes an advisory that affects a pinned version, every repo that builds on the affected version moves to it at
once, not only the repo that found it. An exception (`urd/exceptions.yaml`) names the advisory, lists every repo that
moved, and expires when the new image is two weeks old.

## RR-14 (MUST) The packages in the stack are pinned (B-044)

Scope: build. Checked: auto.

## RR-15 (MUST) The check scripts and their lint and build configs are baked into `/opt/ygg/checks`, owned by root, and passed explicitly (B-049), and every rung refuses a task's change to the protected files

Scope: build. Checked: auto + human.

## RR-16 (MUST) The pack names rungs 1 to 5, and each script exists in the stack

Scope: build. Checked: auto.

## RR-17 (MUST) The template passes its own ladder on its first commit, when it is built in a copy

Scope: build. Checked: auto.

## RR-18 (MUST) The template gives the product `.github/workflows/ci.yml` with a job `test`, and the MIT licence with the "Built with Ouroboric" notice, and that CI passes on the product's first commit

Scope: build. Checked: auto.

## RR-19 (MUST) The egress list is the smallest that works, with a reason for each host

Scope: build. Checked: human.

## RR-20 (MUST) A person has reviewed the implementer prompt

Scope: build. Checked: human.

## RR-21 (MUST) `ygg-smoke-realms.sh` includes the realm, and it passes

Scope: build. Checked: auto.

## RR-22 (MUST) The pack declares no stack, and its checks are document checks

Scope: document. Checked: auto.

## RR-23 (MUST) The template ships an executable `run.sh` that starts the leaf on `PORT`, and a test starts it from a copy of the template and waits for the port

Scope: build. Checked: auto.

## RR-24 (MUST) The template ships an executable `release.sh`, and a test builds the release from a copy of the template and starts `OUT/run.sh` with no build tool on the `PATH`

Scope: build. Checked: auto.

## RR-25 (MUST) The product start script starts the services and the leaves of a product made from the templates, and serves port 3000 on all interfaces

Scope: runtime. Checked: auto.

## RR-26 (MUST) The pack provides every need of the build realms, with each service pinned by digest, and every task image that bakes in services holds the same versions

Scope: runtime. Checked: auto.

## RR-27 (MUST) The pack declares its needs, and names no service of its own

Scope: build. Checked: auto.

**Auto rules that need GitHub** (RR-01, and the "passes on `main`" parts of RR-03 and RR-04) read repo settings
through the GitHub API. A factory sandbox has no GitHub token. Until `check-standards` exists, the founder runs them by hand. Ginnungagap step 3
decides how the runner gets them (Ginnungagap design §8.3).

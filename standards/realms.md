---
title: Realm standards
status: accepted
date: 2026-12-11
related: [README.md, ../docs/1-product/design/2026-10-18-ginnungagap-design.md, ../docs/1-product/design/2026-12-11-tree-and-standards-design.md]
style: spec
---

# Realm standards

These rules bind every realm repo. Ginnungagap follows them when it creates a realm. `YG-RE-01` is the first rule
of the realm standard. `RR-01` to `RR-22` are the realm readiness rules, moved here from the
[Ginnungagap design](../docs/1-product/design/2026-10-18-ginnungagap-design.md#6-the-realm-readiness-checklist).

## YG-RE-01 (MUST) A check names its result after the check the pack names

Tightens: none

A check script reports its result under the check name that the realm's `pack.yaml` gives it, not under a name of
its own. The runner then matches each result to the check it asked for (B-319).

## The realm readiness rules

Each rule has a scope and a check. The scope is `all`, `build` or `document`: a rule applies to a realm of that
kind. The check is `auto` (a script decides), `human` (a person judges) or `auto + human`. An assessment gives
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

## RR-10 (MUST) The realm is a submodule of the `yggdrasil` umbrella, in `go.work` if it is Go, and in `check-repos.sh`'s lists

Scope: all. Checked: auto.

## RR-11 (MUST) The name follows `<realm>-<flavor>`, and was screened

Scope: all. Checked: human.

## RR-12 (MUST) The pack names the standard roles: the implementer prompt, the leaf template and the leaf checks

Scope: build. Checked: auto.

## RR-13 (MUST) Every base image and service is pinned by digest and at least two weeks old

Scope: build. Checked: auto.

## RR-14 (MUST) The packages in the stack are pinned (B-044)

Scope: build. Checked: auto.

## RR-15 (MUST) The check scripts and their lint and build configs are baked into `/opt/ygg/checks`, owned by root, and passed explicitly (B-049)

Scope: build. Checked: auto + human.

## RR-16 (MUST) The pack names rungs 1 to 5, and each script exists in the stack

Scope: build. Checked: auto.

## RR-17 (MUST) The template passes its own ladder on its first commit, when it is built in a copy

Scope: build. Checked: auto.

## RR-18 (MUST) The template gives the product `lint.yml`, `ci.yml` (`test`), a pre-commit config with gitleaks, and the MIT licence with the "Built with Ouroboric" notice, and that CI passes on the product's first commit

Scope: build. Checked: auto.

## RR-19 (MUST) The egress list is the smallest that works, with a reason for each host

Scope: build. Checked: human.

## RR-20 (MUST) A person has reviewed the implementer prompt

Scope: build. Checked: human.

## RR-21 (MUST) `ygg-smoke-realms.sh` includes the realm, and it passes

Scope: build. Checked: auto.

## RR-22 (MUST) The pack declares no stack, and its checks are document checks

Scope: document. Checked: auto.
**Auto rules that need GitHub** (RR-01, and the "passes on `main`" parts of RR-03 and RR-04) read repo settings
through the GitHub API. A factory sandbox has no GitHub token. In step 1 the founder runs them by hand. Step 3
decides how the runner gets them (Ginnungagap design §8.3).

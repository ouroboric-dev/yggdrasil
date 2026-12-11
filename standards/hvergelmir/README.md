---
title: Yggdrasil's guardrails
status: accepted
date: 2026-12-11
related: [../README.md, baseline.yaml, https://github.com/ouroboric-dev/ouroboric/blob/main/standards/hvergelmir/README.md]
style: spec
---

# Hvergelmir in Yggdrasil

Yggdrasil adds to the [company's guardrails](https://github.com/ouroboric-dev/ouroboric/blob/main/standards/hvergelmir/README.md).
[`baseline.yaml`](baseline.yaml) holds every entry of Ouroboric's baseline, and adds the paths below.

## YG-HV-01 (MUST) Every realm guards devcontainer/checks/**

Tightens: OU-HV-02

Every repo guards its CI (`OU-HV-02`). Every realm repo also guards `devcontainer/checks/**`, the check scripts that
decide whether a run passes. The baseline holds this entry, so every repo below Yggdrasil inherits it. A change to
a check then stops at `guardrail-change`, and a person decides.

The baseline also sets `images: { min_age_days: 14 }`. It is the image age of `RR-13`: a base image or service is
at least two weeks old.

---
title: Yggdrasil's records
status: accepted
date: 2026-12-11
related: [../README.md, https://github.com/ouroboric-dev/ouroboric/blob/main/standards/urd/README.md]
style: spec
---

# Urd in Yggdrasil

Yggdrasil keeps its records in these places. The [company's Urd page](https://github.com/ouroboric-dev/ouroboric/blob/main/standards/urd/README.md)
says how a record is kept.

| Place | What |
| --- | --- |
| `docs/2-engineering/changes/` | each change's proposal, delta and tasks |
| `.factory/runs/<id>/` | each run's ledger (`ledger.jsonl`) and gates |
| `standards/urd/exceptions.yaml` | exceptions to Yggdrasil's rules (added when the first one is recorded) |

An exception to a Yggdrasil rule lives in `exceptions.yaml` here, with an owner and an end (`OU-UR-01`). An exception
here can't excuse a rule from Ouroboric.

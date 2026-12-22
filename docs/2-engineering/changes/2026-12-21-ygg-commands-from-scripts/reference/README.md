---
title: Reference copies of the scripts that become commands
status: accepted
date: 2026-12-22
related: [../proposal.md]
style: reference
---

# Reference copies of the scripts that become commands

Copies of the Ouroboric umbrella's scripts that [the proposal](../proposal.md) ports into `ygg`, taken from the
umbrella's `main` on 2026-12-22. They exist so that a run on this project can read the behaviour it must keep. They are
not run, linted or maintained here; a file ends in `.txt` so that no check takes it for a script.

| Folder | Holds |
| --- | --- |
| `scripts/` | `ygg-engine.sh`, `ygg-gpu.sh`, `ygg-models.sh`, `ygg-evidence.sh`, `sync-submodules.sh`, `guardrails-map.sh`, `ygg-clean.sh` |
| `lib/` | the three libraries they source: `ygg-home.sh`, `clipboard.sh`, `ygg-leaf.sh` |
| `tests/` | each script's test, and `hermetic.sh`, which the tests run under |

How to use them:

- A script's header says what it does, and its test says what it must keep doing. A port keeps the behaviour that a
  test pins, or the change says why not.
- The tests need the umbrella's fixtures (`scripts/testdata/`), which are not copied. Port the assertions, not the
  harness.
- Delete this folder, and set the proposal's status to `implemented`, in a pull request after the run lands.

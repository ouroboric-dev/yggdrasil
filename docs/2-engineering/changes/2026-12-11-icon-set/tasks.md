---
title: Tasks for the icon set
status: accepted
date: 2026-12-11
related: [proposal.md, delta.md]
style: spec
---

# Tasks: the icon set

Each task starts from its repository's `origin/main`, writes its failing test first, and ends with a pull request
opened with `ouroboric/scripts/pr-open.sh`. Nothing in Asgard names a company; test fixtures use "Example Studio".

```text
IS-T00 ── IS-T01 ──┬── IS-T02 ──┐
                   └── IS-T03 ──┴── IS-T04 ── IS-T05
```

## Yggdrasil

- [x] **IS-T00 Fold the delta.** Once approved: amend the Asgard v0 design (§6.1, §8) and the brand tools spec (§3.2,
      §4.1, §5.5, §5.7, §5.10, §9) with the delta. Docs only. Size S.
- [ ] **IS-T05 The factory's side, named.** Backlog B-388 records the contract this change fixes: the minimum list's
      names, `design/icons/<name>.svg`, `currentColor`, and `tokens.json`'s `icons`. Docs only. Size S. After IS-T04.

## Asgard

- [ ] **IS-T01 The catalogue.** `icon-sets-source.json` with the ten sets of the proposal (each with its release URL,
      licence, styles, style group and the names it uses for the minimum list), `pin_icon_sets.py` writing
      `icon-sets.json` with each release archive's SHA-256 and the facts read from the archive, and a review table.
      Test first: a set whose archive does not match its hash is refused; a set whose licence text is not the one it
      claims is refused; a set missing a name of the minimum list is refused. Size M.
- [ ] **IS-T02 The icon check.** `brand.py`'s icon check, as delta §5.10, with its `accepted` and `licence_review`
      paths. Test first: one fixture per rule (a missing name, a fixed colour, a limiting licence, a CC-BY set without
      `NOTICE`, a paid licence with and without a review, an own set, a style the set lacks). Size M. After IS-T01 for
      the licence texts.
- [ ] **IS-T03 The pages and the fetch.** `brand.sh icons-page` (taste, depth) on `choicepage.py`, `icons-fetch` and
      `icons-add`. Test first: the taste page has one card per group and the same twelve icons in every set; every
      option changes the page (`check-page`); `icons-fetch` refuses an archive whose hash does not match and copies
      only the minimum list with the licence. Size M. After IS-T01.
- [ ] **IS-T04 The template, the playground, the board and the guide.** The company template's `tokens.json` gains
      `icons` (null until 6f) and `identity/icons/README.md`; the playground and the board show the icons on their
      components; readiness RB-26 and RL-06 as the delta; the kickstart guide's 6f and the renumbering. Test first: a
      new company's checks report RB-26 open until 6f is done; the playground's fingerprint changes with the icon
      style. Size M. After IS-T02 and IS-T03.

## Amendment, 2026-12-11: the brand readiness command

- [ ] **IS-T06 `brand.py readiness`.** As the amendment: the command, `--json`, the guide's step 9 and the renamed
      `run.sh` step. Test first: a new company reports RB-21 to RB-24 and RB-26 missing and RB-25 `n/a`, and exits 1; a
      complete fixture company reports every company item met and exits 0; a company with no icon set chosen passes
      `brand.py check` and reports RB-26 missing; a flagged licence without a review leaves its item missing. Size M.
      Asgard, after IS-T04 (stacked on its pull request).
- [ ] **IS-T07 Fold the amendment.** The brand tools spec §3.1 and §5.11, design §8 and the guide's step 9 as the
      amendment's delta. Docs only. Size S. After IS-T06.

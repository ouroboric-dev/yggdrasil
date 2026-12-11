---
title: "Tasks: products draw the company's icons"
status: accepted
date: 2026-12-11
related: [proposal.md, delta.md]
style: spec
---

# Tasks: products draw the company's icons

Each task starts from its repository's `origin/main`, writes its failing test first, and ends with a pull request
opened with `ouroboric/scripts/pr-open.sh`. Fixtures use "Example Studio". A pin moves in its own task's pull request.

```text
PI-T00 ── PI-T01 ──┬── PI-T02 ──┐
                   └── PI-T03 ──┼── PI-T05
           PI-T04 ──────────────┘
```

## Yggdrasil

- [x] **PI-T00 Fold the delta.** Once approved: the brand tools spec §5.5, §5.10 and the v0 spec §4.2, §9.5 and
      §9.6. Docs only. Size S. Done: [yggdrasil#240](https://github.com/ouroboric-dev/yggdrasil/pull/240).
- [x] **PI-T05 Proof and the backlog.** The realms' content smoke on the real engine with a design input that has
      icons: a screen names an icon, its prototype draws the company's, the built page draws it by name, the fidelity
      check passes. B-388 keeps the rest of its parts and points at this change. Size S. After PI-T02 to PI-T04. Done: the content smoke of 2026-12-11 (below), and B-388.

## Gungnir

- [x] **PI-T01 The list and the prototype rule.** `schema.IconNames`; the prototype check's `svg[data-icon]` (empty, a
      name of the list, one the design input has, refused with `icons` null). Test first: one case per rule, and a
      test that the list matches the brand tools spec's. Size S. Done: [gungnir#75](https://github.com/ouroboric-dev/gungnir/pull/75).

## Odin

- [x] **PI-T02 The design input and the render.** `design.Load` refuses a set that lacks an icon of the list or a
      `viewBox`; the prototype render puts the company's icon in place of each `<svg data-icon>`; Gungnir's pin moves.
      Test first: a design input with a missing icon is refused; a rendered prototype holds the icon's shapes in
      `currentColor` and keeps its label. Size M. After PI-T01. Done: [odin#156](https://github.com/ouroboric-dev/odin/pull/156).

## midgard-react

- [x] **PI-T03 The template's `Icon` and the checks.** `Icon name` reads `design/icons/` (eager, raw), draws in
      `currentColor`, takes no children; the styleguide shows the company's icons; the fidelity check compares icon
      names per section; the dependency check refuses an icon library; the implementer's `AGENTS.md` says to use
      `Icon` and ask for a missing icon. Test first: a page with `<Icon name="check"/>` draws the design input's
      shapes; a prototype icon missing from the built page fails fidelity; `lucide-react` in `package.json` fails.
      Size M. After PI-T01. Done: [midgard-react#58](https://github.com/ouroboric-dev/midgard-react/pull/58).

## Voluspa

- [x] **PI-T04 The design steps.** The prompts of the screen and shell steps list the company's icons (from the design
      input) and where a product uses them: status, the theme switch, a password's reveal, actions beside a value; and
      say that a company with no set has none. Test first: the prompt tests see the list and the rule. Size S. Done:
      [voluspa#30](https://github.com/ouroboric-dev/voluspa/pull/30) with [jormungandr#26](https://github.com/ouroboric-dev/jormungandr/pull/26).

## Proof

The content smoke (`ygg-smoke-content.sh`) of 2026-12-11 on the real engine, with every repo at its `main` after the
change merged, passed: `--graph software` and `--graph voluspa/software` each ended done and their ledgers were the
same (71 lines of events). It ran with two local changes that were not committed. Its design input was a real
company's identity folder, which has a set of the 27 icons and a reference page that shows them by name. Its kit's
home screen named an icon: the prototype has `<svg data-icon="check"></svg>` on the health line, and the built view
has `<Icon name="check" />`. Odin's render of the prototype holds the company's own path for `check`, in
`currentColor`; the built page draws it by name. The screens check found 0 differences, and the fidelity check made
1002 comparisons with no difference. A first try, with the web realm's fixture plus the set, failed at the
acceptance check, because that fixture's reference page still shows the drawn star of a company with no set: backlog
B-399.

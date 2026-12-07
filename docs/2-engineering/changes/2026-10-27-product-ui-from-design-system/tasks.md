---
title: Tasks for a product's UI from its company's design system
status: accepted
date: 2026-10-27
related: [proposal.md, delta.md, ../2026-12-05-reviewer-screenshots/tasks.md]
style: spec
---


# Tasks: a product's UI from its company's design system

Each task starts from its repository's `origin/main`, writes its failing test first, and ends with a pull request
opened with `ouroboric/scripts/pr-open.sh`. This change depends on change 2026-10-27-asgard-design-system for the
token contract (brand tools spec §5.5), the choice-page rules (§5.7) and the reference (§5.8): UI-T01 to UI-T03 can
start from a fixture design input written to the contract before Asgard's tools exist. It closes backlog B-195 and
B-217 when the last task lands.

```text
UI-T00 ── UI-T01 ──┬─ UI-T02 ── UI-T03 ──┬─ UI-T04
                   │                     ├─ UI-T05
                   │                     └─ UI-T09
                   └─ UI-T06 ── UI-T07 ── UI-T08 ── UI-T10
```

## Yggdrasil

- [x] **UI-T00 Fold the delta and a fixture.** Once approved: amend the v0 spec (§4.1, §4.2, §7.1, §9.4, §9.5) with
      the delta. Add a fixture design input under `odin/internal/run/testdata/` (or the realm's `testdata/`): a full
      `tokens.json` to the token contract with two palettes, five type roles, foundations and component variants,
      a free font with its licence, a logo, and a `reference/` with `components.css`. Every later test reads it.
      The fixtures are `midgard-react/testdata/design-input/` and `design-input-alt/`
      ([midgard-react#24](https://github.com/ouroboric-dev/midgard-react/pull/24)), generated with the brand tools;
      another repo's tests take a copy of what they read.

## Odin

- [x] **UI-T01 The design input.** `odin/internal/cli` (the run flag), `odin/internal/run` (start): `ygg run` takes
      `--design DIR`; Odin validates it against the token contract (required keys, hex colours, a font file and licence
      per role, `tokens.css`, `fonts.css`, the reference present), copies it into the project at `.factory/design/`,
      writes its hash to the ledger, and commits the copy in each leaf of a UI realm at `design/`. A graph pack that
      declares it needs a design input is refused at start without one. First a `gungnir` pull request: the pack
      schema's two declarations (the graph pack's need, a recipe's `leaf.ui`), set in `voluspa/software` and
      `midgard-react`. Tests: a valid input is copied and hashed; a missing key, a missing font file and a missing
      input are each refused with a message naming what is missing.
      Done: [gungnir#37](https://github.com/ouroboric-dev/gungnir/pull/37),
      [odin#53](https://github.com/ouroboric-dev/odin/pull/53),
      [midgard-react#33](https://github.com/ouroboric-dev/midgard-react/pull/33) and
      [voluspa#12](https://github.com/ouroboric-dev/voluspa/pull/12).

## `midgard-react`

- [x] **UI-T02 The theme.** `templates/web/src/index.css`, `components.json`, the scaffold (`init.sh`): generate a
      `theme.css` from the leaf's `design/` that maps the contract's properties to Tailwind v4 `@theme` variables and the
      shadcn/ui CSS variables (`--background`, `--foreground`, `--primary`, `--primary-foreground`, `--card`,
      `--border`, `--ring`, `--radius`, …) in light and dark (`prefers-color-scheme` and `data-theme`), and
      `@font-face` for each role from the input's font files, served by the product. `baseColor: neutral` goes.
      Tests (`template_test.go`): a product scaffolded with the fixture shows the fixture's background, accent and
      fonts in both modes; a second fixture palette changes them.
      Done: [midgard-react#26](https://github.com/ouroboric-dev/midgard-react/pull/26).
- [x] **UI-T03 The base components and the styleguide.** `templates/web/src/components/ui/`: button (filled,
      outlined, soft; default, hover, active, focus, disabled), link (underlined, colour only), field (default,
      focus, error), card (bordered, surface, raised), message (tint, bar; ok, warn, crit), navigation (logo left,
      centred), image (borderless, rounded, framed), icon (outline, filled), each reading the variant from the design
      input; and `src/routes/styleguide.tsx` rendering every component, variant and state in light and dark. Tests:
      every variant renders differently (computed-style fingerprint per variant, as the rehearsal's playground test).
      Done: [midgard-react#27](https://github.com/ouroboric-dev/midgard-react/pull/27).
- [x] **UI-T04 The token-use check.** `devcontainer/checks/web-static.sh` or a new `web-tokens.sh` on the per-task
      rung: a literal colour (`#…`, `rgb(`, `hsl(`, named colours), font family, font size in px, radius, shadow or
      duration in `src/` outside `theme.css` is a finding with file and line; Tailwind arbitrary values (`[#…]`,
      `[13px]`) count. The same rung refuses a `design/` that differs from the ledger's hash. Tests: one fixture source
      per kind of literal, and a changed `design/`.
      Done: [midgard-react#29](https://github.com/ouroboric-dev/midgard-react/pull/29) and
      [odin#55](https://github.com/ouroboric-dev/odin/pull/55).
- [x] **UI-T05 The fidelity check.** A new `devcontainer/checks/web-fidelity.sh` on the merge-gate rung: a pinned
      headless browser (the one the e2e checks already use) opens the product's `/styleguide` and the design input's
      `reference/playground.html` component sheet, in light and dark at 390, 820 and 1280 px, reads the computed
      styles of each component and state (colour, background, border, radius, shadow, font family, size, weight, line
      height, padding, gap, outline, min-height, transition and animation durations), and reports each difference as
      a finding: component, state, mode, width, property, expected, found. Components carry matching
      `data-component` and `data-state` attributes in both pages. Tests: one deliberate drift per property family.
      Done: [midgard-react#30](https://github.com/ouroboric-dev/midgard-react/pull/30).
- [x] **UI-T08 The implementer and the reviewers.** `prompts/implementer.md`: read `ui.md`, the screen's prototype,
      the reference screenshots and `components.css`; build only from theme tokens and the base components. A task
      can need a screen with no prototype, or a component that no base component and no recipe of `ui.md` gives: the
      implementer MUST NOT make it, and MUST NOT change the UI design; it MUST answer `blocked` and name what is
      missing and why, and the loop escalates as `implementer-blocked` (the
      [reviewer screenshots change](../2026-12-05-reviewer-screenshots/delta.md#94-pack-layout)). Reviewer prompts in
      `voluspa/software/prompts/reviewer-*.md`: each screen's screenshots (both modes) beside its prototype; a visible
      difference is a finding with the screen and the region. Tests: `prompts_test.go` asserts the context is named.
      Done: [midgard-react#32](https://github.com/ouroboric-dev/midgard-react/pull/32),
      [odin#58](https://github.com/ouroboric-dev/odin/pull/58) and
      [voluspa#11](https://github.com/ouroboric-dev/voluspa/pull/11). The screenshots of each built screen beside its
      prototype are not part of this tick: screen capture is the
      [reviewer screenshots change](../2026-12-05-reviewer-screenshots/tasks.md), not built yet. As merged, the
      spec-compliance and quality reviewers read the code beside the prototype, and their prompts say that they get no
      picture of a built screen.
- [x] **UI-T09 Accessibility.** A `web-a11y.sh` check per task: axe-core through the e2e browser on every route in
      both modes; a violation is a finding with the rule and the element. Tests: a fixture page with a low-contrast
      text and a missing label.
      Done: [midgard-react#31](https://github.com/ouroboric-dev/midgard-react/pull/31).

## `voluspa/software` and Odin

- [ ] **UI-T06 The UI design stage.** `voluspa/software/graph.yaml`: a `ui-design` node after `spec-gate` for realms
      that declare a UI, and `prompts/ui-design.md`: from the spec and the design input, write `ui.md` (screens; the
      flows between them; for each screen its layout, sections and the base components used; the product's own
      components as recipes from the tokens) and one static prototype page per screen in `ui/`, built only from
      `reference/components.css` and the new recipes, with sample content and no client data. Test: a dry run on the
      client gallery's spec writes one prototype per screen and a `ui.md` whose recipes use only contract tokens.
      Merged: [gungnir#38](https://github.com/ouroboric-dev/gungnir/pull/38),
      [gleipnir#34](https://github.com/ouroboric-dev/gleipnir/pull/34),
      [odin#56](https://github.com/ouroboric-dev/odin/pull/56) and
      [voluspa#9](https://github.com/ouroboric-dev/voluspa/pull/9). The merged tests run the stage with a scripted
      answer. Open until the dry run with a real agent, which this task's test names.
      Still open on 2026-12-07: run `20261207-000919-168588` reached the UI gate with one prototype for each of its 9
      screens, and its recipes passed the token check of the join. It wrote no `ui.md` and no prototype page in `ui/`:
      `ui-docs` publishes them after the UI gate, and that run stays stopped at the gate. Missing: a dry run that
      passes the UI gate and publishes them.
- [x] **UI-T07 The UI gate.** `odin/internal/gate` and the graph: an approval point after `ui-design`; its review
      page shows every prototype in both modes at three widths, under the choice-page rules (choices and reasons
      saved where the agent reads them, every option visible, reopening on the saved choice). A `ygg` command serves
      the page on `127.0.0.1` and saves a decisions file in the run's gate folder; the saved choices go back into
      `ui.md` before `plan`. Tests: the gate blocks until approved; a saved choice changes `ui.md`.
      Done: [gungnir#39](https://github.com/ouroboric-dev/gungnir/pull/39),
      [odin#57](https://github.com/ouroboric-dev/odin/pull/57) and
      [voluspa#10](https://github.com/ouroboric-dev/voluspa/pull/10). The command is `ygg review`.
- [ ] **UI-T10 A proof run.** The client gallery built for a company with a set design system (a fixture company, or
      a real one with its founder's consent); the founder compares the product with its prototypes, and the fidelity
      check passes. The run's report records the fidelity and accessibility findings. Depends also on SM-T09 of the
      [screen model change](../2026-12-05-screen-model/tasks.md): every task of that change finishes before this run.
      Depends also on RS-T13, RS-T16 and RS-T17 of the
      [reviewer screenshots change](../2026-12-05-reviewer-screenshots/tasks.md): every task of that change finishes
      before this run.
      Depends also on UI-D10 of the
      [per-screen change](../2026-12-06-ui-design-per-screen/tasks.md): the run uses the per-screen UI design stage.
      Blocked only on the founder's decisions and the paid dry run (2026-12-06): the other tasks of both changes are
      done, except RS-T17's three open questions.
      Depends also on UI-Q11 of the
      [change of 2026-12-07](../2026-12-07-ui-design-quality/tasks.md) (the founder, 2026-12-07): UI-D10 ran, and
      its design was not worth a review screen by screen. This run waits for a paid dry run that reaches the UI gate
      with screens that the founder says are worth reviewing one by one.

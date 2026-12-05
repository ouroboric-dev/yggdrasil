---
title: Delta to the brand tools spec for hover, press and two recipe values
status: accepted
date: 2026-12-05
related: [proposal.md, tasks.md, ../../specs/2026-10-26-brand-tools.md]
style: spec
---

# Delta: the brand tools spec

Edits to `docs/2-engineering/specs/2026-10-26-brand-tools.md`. The founder chose them on 2026-12-05; they are applied.

## Modified

- **§5.5, states.** After "States for every pressable part." add: "The pressable parts are a button (every variant,
  and a link drawn as a button), a link and each link of a navigation, the current page's too. A field's control is not
  one: it is typed in or chosen from, and takes focus-visible and disabled only; cards, messages, images and icons are
  not pressed."
- **§5.5, navigation.** The links' weight is `--weight-ui`, in place of 500.
- **§5.5, image.** The framed image's shadow mixes `--color-text` 25% into transparent, in place of 18%.
- **§9.** The decision of 2026-12-05.

## Added

- **§10.** One open question: how a link inside a line of text answers a press.

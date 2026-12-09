---
title: Roadmap
status: accepted
date: 2026-10-12
related: [design/2026-10-11-yggdrasil-v0-design.md]
style: direction
---

# Roadmap

This roadmap sets the order of work, not dates. Each step has its own design doc or change proposal.

0. **Kickstart (tier 0):** charter, shape, brand seed, roadmap. Done retroactively on 2026-10-11.
1. **v0:** core (Odin, Gleipnir, Jormungandr, Gungnir), the web realms (`midgard-react`, `helheim-go`)
   and the runtime realm (`niflheim-local`), metrics; builds client gallery
   lite and shows at least one measured self-improvement. Built by hand following the spec-driven
   development (SDD) process (self-hosting stage 0). Before the Phase 5c plan: the realm readiness
   checklist, with the existing realms assessed and their gaps fixed, and the Voluspa change proposal
   (one software graph, out of `midgard-react`) accepted. See
   `design/2026-10-18-ginnungagap-design.md` §8.1 and §8.2. Both are done: the checklist on 2026-10-19,
   and Voluspa built (not only proposed) on 2026-10-20.
2. **Asgard v0:** the Asgard realm's kickstart journey, company template, kickstart skills (in
   Havamal) and scripts, used by hand; a photographer's company and her three products as the
   acceptance test. Its design doc is `design/2026-10-17-asgard-v0-design.md`. Its readiness script
   is `ygg readiness`, built once for Asgard and Ginnungagap (Ginnungagap design §8.3).
3. **Iteration 2:** GitHub remote, bot identities and tracker. Then candidates, chosen by what v0's
   runs measure: OpenTelemetry export; a Next.js comparison flavor of Midgard (`midgard-next`); Spec Kit planning
   strategy; Ponytail cleanup job.
4. **Self-hosting stage 1:** Yggdrasil builds one of its own features. It requires the change graph,
   the Go flavor of Helheim (`helheim-go`) and the `guardrail-change` hard approval point, built first: the factory must not
   change its own code before any change to its guardrails stops for a human. Before all of these comes the
   **process library** (decided 2026-12-09): skills, steps, loops and graphs as parts with declared parameters, in
   pinned libraries, resolved before a run. Its design doc is `design/2026-12-09-process-library-design.md`. The
   change graph is built from its parts.
5. **Ginnungagap:** the realm that creates realms through `ygg run`. It needs iteration 2's GitHub
   remote and the `guardrail-change` approval point (Ginnungagap design §8.4).
6. **Games realm (Jotunheim):** its own design doc and spec.
7. **Benchmark kit (Mimir):** its own design doc and spec; then self-hosting stage 2.
8. **Later:** the `kickstart` graph on Odin (Asgard automation), parallel agents, deployment,
   the mobile realm (Muspelheim), promotion (Bragi).

Beside this order, in parallel: the **graph editor** (`ygg graph`), a page that draws a graph pack and lets an
operator change it. It is a tool and changes no contract, so no step above waits for it. It replaces the terminal
UI that iteration 2 named as a candidate. Its design doc is `design/2026-12-08-graph-editor-design.md`.

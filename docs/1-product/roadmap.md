---
title: Roadmap
status: accepted
date: 2026-10-12
related: [design/2026-10-11-yggdrasil-v0-design.md, design/2026-12-23-layers-design.md, design/2026-12-23-project-shapes-design.md, design/2026-12-23-standards-labels-judges-design.md, design/2026-12-23-environment-and-process-design.md, design/2026-12-24-credential-gateway-design.md, design/2026-12-28-who-decides-at-a-gate-design.md, design/2026-12-29-model-endpoints-design.md, design/2026-12-21-multi-leaf-changes-design.md, ../5-research/2026-12-23-operator-journey-audit.md]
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

## The operator journey initiative

Decided 2026-12-24, from the [operator journey audit](../5-research/2026-12-23-operator-journey-audit.md). It
comes before steps 5 to 8 above, and it changes them: steps 5 and 6 name realms, which this initiative retires,
and they are to be stated again when it ends.

Seven designs carry it, and each lists its own steps. This is their one order. A step is named by its design and
its number there: **G** the [credential gateway](design/2026-12-24-credential-gateway-design.md), **L** the
[layers](design/2026-12-23-layers-design.md), **P** the
[project shapes](design/2026-12-23-project-shapes-design.md), **J** the
[standards, labels and judges](design/2026-12-23-standards-labels-judges-design.md), **E** the
[environment, process and the end of realms](design/2026-12-23-environment-and-process-design.md), **I** the
[design of who decides at an approval point](design/2026-12-28-who-decides-at-a-gate-design.md), **M** the
[model endpoints](design/2026-12-29-model-endpoints-design.md).

| Order | Steps | Needs | After it |
| --- | --- | --- | --- |
| 1 | G1: a credential comes from a command | nothing | the operator runs the factory with no credentials file |
| 2 | G2: the gateway for Claude Code | G1 | no Claude Code session holds a real credential |
| 3 | L1, L2: `ygg` resolves, shows and checks the layers | nothing | one command shows what binds a repository; the checker script is retired |
| 3a | M1 to M6 in place of G3, then G4: every model through the gateway | G2, and I1 done | no session holds a real credential, and a cloud and a local model are used in the same way |
| 4 | P1, then P3 and P4, then P2: a run works in its own copy; runs across repositories; the single repository | nothing | a run starts from a project's folder and ends in a branch; one change spans several projects of a company; one repository is a whole project |
| 5 | L3, L4, L5: the floor, the layers in a run, the defaults | L1, L2 | a company's floor binds every run below it |
| 6 | J1, J2, J6: labels, checks that name rules, packs | L1, L2 | a run records which judge covered each rule |
| 7 | E3, E4: checks from the layers, the environment from the repository | J2, J6 | a repository in a language no realm served completes a run |
| 8 | J3, J4, J5, J7, E5: rules as text, the gap report, the floor on the panel, subjects other than code | 7 | a rule on a spec or on the process is enforced |
| 9 | E6, E7, E8: services, libraries by address, templates | 7 | a run creates a repository from a spec that chose its stack |
| 10 | E9: the realm leaves the engine | 7 to 9 | the factory lands a change to its own engine with no realm |

L6 and L7 (Asgard's template, the move of `guardrails.yaml`) fit anywhere after order 3.

- **Orders 1 to 6 break no project that works today.** They add, or they change how a run is started. Order 3a changes the
  operator's own config once.
- **Order 7 is the first that may break a project which pins a realm,** because the designs keep no period in
  which both models work. It starts when the founder says that no work in hand needs the factory as it is.
- **The initiative is built from outside the factory,** by agent sessions with pull requests that a person
  approves, test first. The factory builds itself again at order 10.
- **Each step gets its change proposal and its plan when its turn comes,** and no sooner: a later step is
  planned with what the earlier ones taught.
- **P3 and P4 were moved up to order 4 on 2026-12-25:** the founder's changes span several projects of a company, and
  some depend on each other. Their design is [changes across repositories](design/2026-12-21-multi-leaf-changes-design.md).
- **P3 and P4 come in two steps, decided 2026-12-26:** first a company whose repositories are direct leaves, and straight
  after it products with repositories of their own. The pin move, the pointers up the tree and dropping a part come later
  ([the change](../2-engineering/changes/2026-12-25-changes-across-repositories/proposal.md)).
- **I1 to I4 were added on 2026-12-28,** after the first real run through the gateway. I1, a run that waits at its
  approval points and asks for its credentials once, is built at once, beside order 3. I2 to I4, the operator's proof, the
  connection of an agent and delegation, follow after order 3.
- **M1 to M6 were added on 2026-12-29,** after a new engine for a local model turned out to need a change in Gleipnir. They
  take the place of G3, the gateway for OpenRouter, and make the gateway the way to every model. They are planned now, and
  built as order 3a unless the founder moves them.
- **Orders 1 and 2 stand alone.** They may run beside orders 3 to 6.

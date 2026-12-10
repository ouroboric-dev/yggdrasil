---
title: Spike, the tool for behaviour scenarios (B-336)
status: draft
date: 2026-12-11
related: [tasks.md, prompt.md, ../../backlog.md]
style: procedure
---

# Spike: the tool for behaviour scenarios

**Goal:** choose the tool that runs B-336's Given/When/Then scenarios, by trying the candidates on three scenarios of
a real product, before the change proposal is written.

**Why a spike:** the founder chose an existing, standard tool that does not depend on the product's language
(2026-12-11). The scenarios drive the running product from outside, through a browser and HTTP, so any of the
candidates works for a product in any language. They differ in what a person reads and in how much code the factory
would own. That is best judged on real scenarios, side by side.

## The candidates

| Tool | What it is | What the factory would own |
| --- | --- | --- |
| [Karate](https://github.com/karatelabs/karate) | Gherkin keywords with HTTP and browser steps built in; a Java runtime | nothing but the feature files and a runner config |
| [playwright-bdd](https://github.com/vitalets/playwright-bdd) | Cucumber's Gherkin run by Playwright, which the web realm already uses | a small library of generic steps ("I fill X with Y") |
| [Robot Framework](https://robotframework.org/) with the Browser library | keyword-driven tests with Given/When/Then prefixes; a Python runtime | nothing but the test files; optional |

Karate and playwright-bdd are tried. Robot Framework is tried only if both of them fail a must-have.

## The three scenarios

From the brief of the client gallery (`client-gallery-lite`), one of each kind:

1. **Browser, one actor.** Given a photographer account exists with an email, when someone signs up with the same
   email, then the page says "Email already in use", and the form keeps the email. And the API's answer to
   `POST /api/auth/signup` with that email is 409.
2. **Browser, two actors, with setup.** Given a photographer has a gallery with one photo, a download PIN and downloads
   on, when a client opens the client link and enters a wrong PIN 5 times, then "too many attempts" shows, and a sixth
   try with the right PIN is still refused.
3. **API and browser, a rule.** Given a gallery with downloads off, when a client opens it, then no download control
   shows, and the API refuses to serve an original.

## What is compared

Must-haves (a tool that fails one is out):

- A person who is not an engineer can read a scenario and say what it checks.
- It runs against a product it does not know the code of, through a browser and HTTP.
- It writes a machine-readable result per scenario (JUnit XML or JSON), so the factory can make typed findings.
- It can run a chosen set of scenarios by id or tag (B-336 runs only the scenarios whose tasks are done).
- It installs into a sandbox image once and runs with no network.
- An open licence.

Measured, for the report:

- How much glue code was written, in lines, and who would maintain it.
- Run time for the three scenarios, and flakiness over 5 runs.
- How a failure reads: does it say which step, what it expected and what it got?
- The image size it adds.
- Whether steps find elements by their visible label or role (as the design names them), not by CSS.
- How setup is done (scenario 2 needs a photographer, a gallery, a photo and settings before the client acts):
  through the API, through the browser, or both.

## How it runs

One agent session runs the spike, with the prompt in [prompt.md](prompt.md). It works outside the repos, in
`~/ygg-it/spike-scenario-tool-<time>/`, on its own copy of the built product, with the `/api` fix of B-193. It
changes no repo and opens no pull request. It costs no model money beyond its own session. The founder judges the
readability from the feature files side by side; the agent reports the rest.

## Result

A report, `REPORT.md`, in the spike's folder, with a recommendation, the comparison table and the feature files of
each tool. The decision goes into B-336, and then into the change proposal.

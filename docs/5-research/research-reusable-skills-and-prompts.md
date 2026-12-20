---
title: Research: reusable skills, prompts and checklists for a gated software factory
status: draft
date: 2026-12-20
related: [research-task-triage-and-decomposition]
style: research
---

# Research brief: existing skills and prompts we could adopt for the plan-to-review stages

Prepared 2026-12-20 for the Yggdrasil factory. The need: the plan stage of a pilot produced one bloated task that told the implementer how to build it from an unchecked claim, and no stage checks whether a plan is feasible. Before writing prompts of our own, this note reads what others publish. The agents are small local models (35B MoE, 3B active, 100k context, quantised), so length and chattiness matter as much as content.

## How to read the evidence labels

- **[PROVEN]**: primary source such as the repository's own files or official docs. It proves what the text says, not that it works.
- **[CREDIBLE]**: primary but self-reported by the author.
- **[EARLY / HYPE]**: secondary source, or a summary I could not check against the files.
- **[ANALYSIS]**: my own judgement.

Method and limits. I read the prompt and template files directly from the repositories' default branches (state as of 2026-12-20) and counted lines and words with `wc` on the raw files. "Lines/words" below are those counts. For docs sites I used a summarising fetcher, so those entries say what the page states, not its full text. **No candidate I found publishes a measured result that its prompt improves outcomes**: where the table says "no evidence", I searched the README and docs and found none. Not read at all: Kiro's in-product prompts (not published), Devin's and Factory's internal prompts (not published), the OpenHands code-review guide, and the SWE-agent configs beyond the file list.

---

## 0. TL;DR

1. **Nothing covers all of A to G for a small model; the best pieces are spread over four repos.** Each source below is MIT or Apache-2.0 unless marked, so copying short passages into an Apache-2.0 or MIT repo is allowed with the licence notice. See section 3 for the table and section 4 for the picks. **[ANALYSIS]**
2. **The closest match to our pilot failure is a 237-word "claims check" in BMAD's unattended build skill.** It tells a reviewer to treat the plan as "testimony, not evidence", extract each checkable claim and try to falsify it against the code. <https://raw.githubusercontent.com/bmad-code-org/BMAD-METHOD/main/skills/method/bmad-build-auto/references/claims-check.md> **[PROVEN]** that it exists and what it says; no evidence of effect.
3. **The only published feasibility gate that checks paths against the repo is cc10x's `plan-review-gate`** (139 lines, 1,538 words, MIT). It requires every referenced path to exist (Glob), checks dependency order, and demands each important claim be tagged `proven_by_code`, `inferred` or `needs_user_confirmation`. It is fail-closed with a three-round cap. <https://raw.githubusercontent.com/romiluz13/cc10x/main/plugins/cc10x/skills/plan-review-gate/SKILL.md> **[PROVEN]** text; **[CREDIBLE]** claims. It is too wide for a 3B-active model as written; the feasibility table is the part to lift. **[ANALYSIS]**
4. **The best task-sizing wording is in two small places:** OpenSpec's `tasks` instruction ("small enough to complete in one session", each task states how to verify, tests land in the group that needs them), and superpowers' `writing-plans` "Task Right-Sizing" and "A plan longer than the code it describes has written the code instead". <https://raw.githubusercontent.com/Fission-AI/OpenSpec/main/schemas/spec-driven/schema.yaml>, <https://raw.githubusercontent.com/obra/superpowers/main/skills/writing-plans/SKILL.md> **[PROVEN]**
5. **The shortest good clarify prompt is 30 lines (306 words):** the `grilling` skill. Its rule "finding facts is your job, never the user's" fits a factory stage. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/productivity/grilling/SKILL.md> **[PROVEN]** It is written for a live human, so an unattended stage needs a different exit (section 4, A). **[ANALYSIS]**
6. **Several "how to prescribe less" rules exist and cut against our failure:** the agent-brief guide says describe behaviour, not procedure, and do not cite paths or line numbers; OpenSpec says a spec "is a behavior contract, not an implementation plan". But superpowers' `writing-plans` and Aider's architect prompt push the other way (exact signatures, "unambiguous and complete" instructions). The two schools conflict, and we need to choose per field. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/triage/AGENT-BRIEF.md>, <https://raw.githubusercontent.com/Aider-AI/aider/main/aider/coders/architect_prompts.py> **[PROVEN]** texts; the choice is **[ANALYSIS]**.
7. **Most chat-oriented skills are too long or too interactive for a 3B-active model.** Spec Kit's commands are 170 to 379 lines, a third of which is hook boilerplate; superpowers' `brainstorming` is 355 lines. The usable parts are checklists inside them. Section 3 gives sizes. **[ANALYSIS]**
8. **Gaps with no good candidate:** a task-size triage prompt (E), a plan-feasibility check written for a small model (D, only partly), and anything with measured results. Taskmaster's complexity prompt is the only published sizing prompt and it scores 1 to 10 from the task text alone. Section 4.

---

## 1. Candidates read in full or in part

### 1.1 GitHub Spec Kit (`github/spec-kit`)

- **What it is.** Slash commands (Markdown with YAML front matter and a `scripts:` block) that an agent runs in order: constitution, specify, clarify, plan, tasks, analyze, checklist, implement, plus a `converge` command that appends unbuilt work to `tasks.md`. <https://github.com/github/spec-kit/tree/main/templates/commands> **[PROVEN]**
- **Licence.** MIT (`LICENSE` begins "MIT License"). Copyable into Apache-2.0/MIT with the notice. <https://raw.githubusercontent.com/github/spec-kit/main/LICENSE>
- **Length (lines/words, my count).** specify 349/2,545; clarify 291/2,729; plan 170/1,120; tasks 224/1,816; analyze 275/2,012; checklist 379/2,994; implement 222/1,703; converge 279/1,870. Roughly 35 lines of each command are `.specify/extensions.yml` hook handling, which a factory would delete. <https://raw.githubusercontent.com/github/spec-kit/main/templates/commands/tasks.md>
- **A and B.**
  - `clarify` scans the spec against a fixed taxonomy (functional scope, data model, UX, non-functional, integrations, edge cases, constraints, terminology, completion signals, placeholders), marks each Clear/Partial/Missing, and asks at most 5 questions, skipping any "specifically about implementation method, tech-stack comparison, or task breakdown". <https://raw.githubusercontent.com/github/spec-kit/main/templates/commands/clarify.md>
  - `specify` is built for unattended runs in one respect: "Make informed guesses", record them in an Assumptions section, and use at most 3 `[NEEDS CLARIFICATION]` markers, prioritised scope > security/privacy > UX > technical. Success criteria must be "technology-agnostic". <https://raw.githubusercontent.com/github/spec-kit/main/templates/commands/specify.md>
- **C.** `tasks` forces a checklist line `- [ ] T005 [P] [US1] description with file path`, one phase per user story, "each phase an independently testable increment", and ends with "specific enough that an LLM can complete it without context beyond the feature's design documents". Tests are optional unless the spec asks. There is no size limit. <https://raw.githubusercontent.com/github/spec-kit/main/templates/commands/tasks.md>
- **D.** `analyze` is a read-only cross-artifact check of spec, plan and tasks: duplication, ambiguity (vague adjectives, TODOs), underspecification ("tasks referencing files or components not defined in spec/plan"), constitution conflicts, coverage gaps (requirements with no task, tasks with no requirement), inconsistency (terminology drift, ordering contradictions). It caps at 50 findings and grades CRITICAL/HIGH/MEDIUM/LOW. It checks coverage and consistency, not whether a named file exists. <https://raw.githubusercontent.com/github/spec-kit/main/templates/commands/analyze.md>
- **D (spec quality).** `checklist` frames its output as "unit tests for English": questions such as "Is 'prominent display' quantified?" Not "does the code work". <https://raw.githubusercontent.com/github/spec-kit/main/templates/commands/checklist.md>
- **E.** The community-style `assess` extension is an idea-to-verdict funnel (intake, research, define, shape, decide with go / needs-clarification / kill) that runs in "automated / non-interactive mode". It triages ideas by worth, not tasks by size. Its `intake` command is 11 KB. <https://raw.githubusercontent.com/github/spec-kit/main/extensions/assess/README.md>
- **Short variant.** A `lean` preset ships four commands of about 20 lines each (tasks: 605 bytes). That is the right size for us, but it drops all the checks. <https://github.com/github/spec-kit/tree/main/presets/lean>
- **F and G.** `implement` runs tasks in order and marks them done; it is not test-first unless the tasks say so. No reviewer prompt. Not designed around separate reviewers.
- **Gated or unattended.** Gated by design (a human runs each command); `analyze` says the user "must explicitly approve" before follow-up edits. No unattended guarantee beyond the `assess` extension.
- **Evidence.** None found in the repo.

### 1.2 OpenSpec (`Fission-AI/OpenSpec`)

- **What it is.** A CLI plus a schema file. `schemas/spec-driven/schema.yaml` (16 KB) holds the instruction text for four artifacts (proposal, specs, design, tasks) and the apply rule; four small templates sit beside it (proposal 1,468 bytes, spec 374, design 417, tasks 218). The workflow skills that call them are TypeScript strings under `src/core/templates/workflows/` (`propose.ts` 29 KB, `explore.ts` 34 KB, `verify-change.ts` 36 KB: too long to adopt). <https://raw.githubusercontent.com/Fission-AI/OpenSpec/main/schemas/spec-driven/schema.yaml> **[PROVEN]**
- **Licence.** MIT. <https://raw.githubusercontent.com/Fission-AI/OpenSpec/main/LICENSE>
- **B.** The proposal instruction is a good short model: Why (1-2 sentences), What Changes (mark breaking), Capabilities (new or modified, each becomes a spec file), Impact; "Keep it concise (1-2 pages). Focus on the 'why' not the 'how'". Specs: "A spec is a behavior contract, not an implementation plan", with a "quick test: if the implementation can change without changing externally visible behavior, it likely does not belong in the spec", requirement text under 500 characters, each requirement needs a `#### Scenario:` with WHEN/THEN. Design says "Open Questions: unknowns that can safely be answered later without changing the specs, the approach, or the task breakdown", and "if a question would change the specs... resolve it now". Same file.
- **C.** The tasks instruction (about 35 lines): "small enough to complete in one session"; order by dependency; each task "MUST state how to verify completion (a test, command, observable behavior, or delivered artifact)"; each group lands its own tests and docs, not a final "testing" group; before writing tasks, resolve design open questions that "would change what gets built". Same file.
- **D.** `openspec validate` is a machine check (a change needs a delta spec unless `skip_specs`; requirement length; scenario shape). That is the kind of cheap deterministic gate we want. The docs' `review-the-plan.md` page is a stub with headings only ("Partial draft"). <https://raw.githubusercontent.com/Fission-AI/OpenSpec/main/docs-lab/guides/review-the-plan.md>
- **E, F, G.** `apply` says "Pause if you hit blockers or need clarification". `verify-change` compares code to scenarios (not read in full). No triage.
- **Gated or unattended.** Gated: a human reviews before code. The schema itself is plain data a harness can load.
- **Evidence.** None found.

### 1.3 BMAD-METHOD (`bmad-code-org/BMAD-METHOD`)

- **What it is.** In the current layout, skills live under `skills/method/`. `bmad-build-auto` is "implements one story, feature, or bug fix end to end without human interaction: plan, code, review, verify, report status", intended to be "invoked by an orchestrator". It is templated (a render script fills Jinja-style variables) and moves through step files: clarify-and-route, plan, implement, review. <https://raw.githubusercontent.com/bmad-code-org/BMAD-METHOD/main/skills/method/bmad-build-auto/SKILL.md> **[PROVEN]**
- **Licence.** MIT. <https://raw.githubusercontent.com/bmad-code-org/BMAD-METHOD/main/LICENSE>
- **Length (lines/words).** workflow.md 5.9 KB; step-01-clarify-and-route 72/1,362; step-02-plan 44/738; step-03-implement 63/672; step-04-review 183/2,777; claims-check 14/237. The step files are a sensible size, but they depend on the render script and `_bmad/` config.
- **D (the useful part).** A "READY FOR DEVELOPMENT STANDARD" in `workflow.md` lists seven properties of a plan: Actionable (every task has a file path and specific action), Logical (ordered by dependency), Testable (acceptance criteria are checks the implementer can prove "without pointing at code"), Surface-anchored, Complete (no placeholders), Sufficient, Coherent (no contradictions). Same directory, <https://raw.githubusercontent.com/bmad-code-org/BMAD-METHOD/main/skills/method/bmad-build-auto/workflow.md>
- **D (claims).** `references/claims-check.md`: the plan "is the change's own account of itself: testimony, not evidence". Extract each checkable claim ("what the change does, what it preserves, ordering, arithmetic, and parity with existing code"), try to falsify it against the code, report only falsified claims. It runs on a finished change (review of code), not on a plan before work. <https://raw.githubusercontent.com/bmad-code-org/BMAD-METHOD/main/skills/method/bmad-build-auto/references/claims-check.md>
- **E.** Step 1 routes to `oneshot` or `full` and warns `multiple-goals` ("Do not split or block"). The routing criteria are inside the 11 KB of the interactive `bmad-build` variant and the 8.9 KB `-auto` one; I did not extract them as a rule. <https://raw.githubusercontent.com/bmad-code-org/BMAD-METHOD/main/skills/method/bmad-build-auto/step-01-clarify-and-route.md>
- **Unattended.** Yes, explicitly: final statuses are written to the plan file's front matter, and a `HALT: <reason>` with `blocked` and a blocking condition (`unclear intent`, `no subagents`, `version-control metadata not writable`). There is also a `help/unattended-builds.md`. This is the closest published design to a gated factory stage. **[PROVEN]**
- **Evidence.** The repo has an `evals/method/bmad-code-review` folder with a case file (2.9 KB); I did not read results. No numbers found.

### 1.4 superpowers (`obra/superpowers`)

- **Licence.** MIT. <https://raw.githubusercontent.com/obra/superpowers/main/LICENSE>
- **Format.** `skills/<name>/SKILL.md` with `name` and `description` front matter, plus sibling prompt templates for subagents.
- **Length (lines/words).** writing-plans 204/1,637; brainstorming 355/3,143; test-driven-development 330/1,475; implementer-prompt 156/987; task-reviewer-prompt 209/1,354; code-reviewer (requesting-code-review) 198/915.
- **A.** `brainstorming` is a long interactive design flow with a hard gate before any code (lines 306 to 321). Too long and too chatty for a 3B-active model. <https://raw.githubusercontent.com/obra/superpowers/main/skills/brainstorming/SKILL.md>
- **C.** `writing-plans` is the most specific decomposition prompt I found:
  - "Task Right-Sizing": a task "is the smallest unit that carries its own test cycle and is worth a fresh reviewer's gate"; fold setup into the task that needs it; "split only where a reviewer could meaningfully reject one task while approving its neighbor".
  - Each task has Files (Create/Modify/Test with exact paths), an Interfaces block (Consumes, Produces) because "a task's implementer sees only their own task", and test-first steps.
  - "A plan longer than the code it describes has written the code instead." A self-review checks spec coverage, type consistency across tasks, and "Proportion: a plan several times longer than the spec it implements is a transcript".
  - Lines that "decide nothing" ("TBD", "handle edge cases") are a defect.
  - The current version asks for signatures and test names, not function bodies, a change from older versions. <https://raw.githubusercontent.com/obra/superpowers/main/skills/writing-plans/SKILL.md>
- **D.** The plan's self-review is a checklist run by the planner, not a separate reviewer; there is no feasibility check against the repo. In the same repo I found no separate plan-reviewer prompt on the default branch.
- **F.** `test-driven-development`: "NO PRODUCTION CODE WITHOUT A FAILING TEST FIRST"; "If you didn't watch the test fail, you don't know if it tests the right thing". Strongly worded, which suits a 3B model only after cutting the rationalisation tables (not counted). <https://raw.githubusercontent.com/obra/superpowers/main/skills/test-driven-development/SKILL.md>
- **G.** `task-reviewer-prompt.md` reviews one task diff in two parts, spec compliance (Missing / Extra / Misunderstood) then quality; treats the implementer's report as "unverified claims"; read-only; may not dispatch subagents; severity calibration (Critical/Important/Minor); the output is verdict plus findings with `file:line`. Spec compliance and quality are one prompt here, ours are two reviewers, so split by Part. <https://raw.githubusercontent.com/obra/superpowers/main/skills/subagent-driven-development/task-reviewer-prompt.md>
- **Unattended.** Designed for subagent-driven execution with a human at the plan and the end; implementer statuses `DONE_WITH_CONCERNS`, `BLOCKED`, `NEEDS_CONTEXT`.
- **Evidence.** None found in the repo (the repo has a skill that diagnoses failed sessions, not benchmarks).

### 1.5 mattpocock skills (`mattpocock/skills`)

- **Licence.** MIT. <https://raw.githubusercontent.com/mattpocock/skills/main/LICENSE>
- **Format.** `skills/<group>/<name>/SKILL.md` with front matter; most set `disable-model-invocation: true` (user-invoked). Plugin for Claude Code.
- **Length (lines/words).** grilling 30/306; to-spec 75/493; to-tickets 105/909; triage 112/990; tdd 39/621; code-review 89/1,083; AGENT-BRIEF.md (a sibling file of triage) 7.9 KB. These are the shortest in this note.
- **A.** `grilling`: map decisions as a tree, ask the whole "frontier" of questions each round, give a recommended answer to each, word each so "yes" accepts it; "Finding facts is your job, never the user's"; ends when "the frontier is empty... nothing left silently assumed". <https://raw.githubusercontent.com/mattpocock/skills/main/skills/productivity/grilling/SKILL.md>
- **B.** `to-spec`: synthesise, no interview; sections Problem, Solution, User Stories, Implementation Decisions ("Do NOT include specific file paths or code snippets"), Testing Decisions, Out of Scope; agree on the test seams first ("the ideal number is one"). The "long list of user stories" instruction is a bloat risk for a small model. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/to-spec/SKILL.md>
- **C.** `to-tickets`: "tracer bullet" vertical slices, each "sized to fit in a single fresh context window", each with a blocked-by list, "What to build" in behaviour terms and acceptance checkboxes; "avoid specific file paths or code snippets: they go stale fast". Then a human quiz on granularity. The no-paths rule is the opposite of the superpowers and Spec Kit rule that every task names a file. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/to-tickets/SKILL.md>
- **E.** `triage`: a state machine (needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix) with category bug or enhancement. Step 3 "Verify the claim": reproduce a bug before grilling. Output is an agent brief (current behaviour, desired behaviour, key interfaces, acceptance criteria, out of scope). It classifies readiness, not size. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/triage/SKILL.md>
- **F.** `tdd`: tests at pre-agreed seams only, "Red before green", anti-patterns named (implementation-coupled, tautological, mock drift, horizontal slicing). 39 lines. The best fit for F by size. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/tdd/SKILL.md>
- **G.** `code-review`: two parallel fresh-context axes, Standards and Spec ("requirements missing or partial; behaviour not asked for (scope creep); looks implemented but wrong. Quote the spec line"), reported separately and never merged. Plus a fixed baseline of twelve code smells. Close to our three reviewers; simplicity maps to its smell list. <https://raw.githubusercontent.com/mattpocock/skills/main/skills/engineering/code-review/SKILL.md>
- **Unattended.** `implement-spec` runs a task graph with fresh implementer subagents per ticket and one final review. An in-progress `software-factory` skill is vocabulary only and says "A run never waits for a human". <https://raw.githubusercontent.com/mattpocock/skills/main/skills/in-progress/software-factory/SKILL.md>
- **Evidence.** None found.

### 1.6 Anthropic: long-running harness, quickstart prompts, skills

- **Harness post.** An initializer session writes `feature_list.json` (over 200 items, each with category, description, steps, `passes: false`); later sessions take one feature, commit, and update a progress file. The post says coding agents may only flip `passes`, and chose JSON because models are less likely to overwrite it than Markdown. Its results are qualitative; it publishes no benchmark. <https://www.anthropic.com/engineering/effective-harnesses-for-long-running-agents> **[CREDIBLE]**
- **Actual prompts.** `anthropics/claude-quickstarts`, `autonomous-coding/prompts/`: `initializer_prompt.md` (106 lines, 526 words) and `coding_prompt.md` (197 lines, 874 words). Rules include "work on one feature", verify an already-passing feature before new work, and "IT IS CATASTROPHIC TO REMOVE OR EDIT FEATURES". Test steps are end-to-end through a browser. MIT. The 200-item minimum is wrong for our size of task. <https://github.com/anthropics/claude-quickstarts/tree/main/autonomous-coding/prompts> **[PROVEN]**
- **Skills repo.** `anthropics/skills`: LICENSE.txt files that I opened (skill-creator, pdf) are Apache-2.0. It holds document and design skills; the closest to our needs is `doc-coauthoring` (15.8 KB), which is a human co-writing flow. No planning, triage or review skill found. <https://github.com/anthropics/skills> **[PROVEN]**
- **Take-away for us.** The initializer/coder split with a protected, machine-checkable work list matches our graph; the list's format is worth copying, the prompt wording is not. **[ANALYSIS]**

### 1.7 cc10x `plan-review-gate` (`romiluz13/cc10x`)

- **Licence.** MIT. <https://raw.githubusercontent.com/romiluz13/cc10x/main/LICENSE>
- **Format and length.** One `SKILL.md`, 139 lines, 1,538 words, `allowed-tools: Read Bash Grep Glob`. <https://raw.githubusercontent.com/romiluz13/cc10x/main/plugins/cc10x/skills/plan-review-gate/SKILL.md>
- **D.** Three checks run in order, as tables of criterion, how to verify, blocking if. Feasibility: the plan file exists; every referenced path passes `Glob`; later phases depend only on earlier ones; the approach "matches codebase" after reading 1 or 2 files in the area; "no invented or unverified file/module assumptions"; plan mode fits the task (a request touching 3 or more files or a contract is not `direct`). Completeness: each request sentence maps to a plan item; each change has a named test or command; important claims are tagged `proven_by_code`, `inferred` or `needs_user_confirmation`. Scope: no unrequested features; each new file or abstraction cites the requirement row that needs it.
- **Unattended.** Fail-closed: any blocking issue gives `SPEC_GATE_FAIL`; "there is no 'APPROVED WITH COMMENTS'"; after three failed revisions it escalates ("the premise is wrong, not the wording"). It runs inline, not as a separate reviewer. Skips trivial plans.
- **Evidence.** None found. The skill is aimed at a large model; as written it is too long for ours. **[ANALYSIS]**
- **Other plan-review skills.** A web search listed several more (a Smithery `plan-review` that checks that referenced files and functions exist, a Tessl-listed `feasibility-reviewer`, a `plan-reviewer` agent inside an npm package). I read only the listings, not their prompts, so they are **[EARLY / HYPE]** and not assessed. <https://smithery.ai/skills/seanGSISG/plan-review>, <https://tessl.io/registry/skills/github/udecode/plate/feasibility-reviewer>

### 1.8 Taskmaster (`eyaltoledano/claude-task-master`)

- **What it is.** Prompts as JSON templates with Handlebars in `src/prompts/` (`parse-prd.json` 7.6 KB, `analyze-complexity.json` 3.4 KB, `expand-task.json` 8.7 KB). <https://github.com/eyaltoledano/claude-task-master/tree/main/src/prompts> **[PROVEN]**
- **Licence.** The LICENSE file says "MIT" but adds a Commons-Clause-style condition that bars selling the software, including hosting or consulting where its value derives from it. That is not an OSI licence. Treat the text as not safely copyable into our repo; write our own wording. <https://raw.githubusercontent.com/eyaltoledano/claude-task-master/main/LICENSE>
- **C and E.** The `analyze-complexity` system prompt is 124 words: for each task output `complexityScore` 1 to 10, `recommendedSubtasks`, an `expansionPrompt` and `reasoning`, as JSON. It considers "implementation effort, technical challenges, dependencies, and testing requirements". With codebase tools it may explore the repo first. This is the only published prompt I found that does sizing, and it is a numeric score with no calibration or stated threshold. `parse-prd` is 644 words and asks for dependency-aware ordered tasks as JSON, with an "appropriate number of" tasks. <https://github.com/eyaltoledano/claude-task-master/blob/main/src/prompts/analyze-complexity.json>
- **Evidence.** None found; the repo keeps its own complexity reports, which are outputs, not validation.

### 1.9 Aider, Roo/Cline, Agent OS, OpenHands, SWE-agent, Devin, Factory, Codex, Kiro

| Source | What is relevant | Licence | Size | Note |
| --- | --- | --- | --- | --- |
| Aider architect/editor | Architect prompt: "Act as an expert architect engineer... The editor engineer will rely solely on your instructions, so make them unambiguous and complete... DO NOT show the entire updated function/file". About 10 lines. <https://raw.githubusercontent.com/Aider-AI/aider/main/aider/coders/architect_prompts.py> | Apache-2.0 (file header) | 10 lines | Two-model split like ours, but with no review and no check; the "unambiguous and complete" push is the pattern that produced our over-prescribed task. [ANALYSIS] |
| Agent OS `shape-spec` | A planning command that asks questions, gathers visuals and reference code, reads product context, then saves a spec folder. Must run in plan mode and uses an ask-the-user tool throughout. <https://raw.githubusercontent.com/buildermethods/agent-os/main/commands/agent-os/shape-spec.md> | MIT | 267 lines / 996 words | Interactive only. No sizing rules. |
| Roo Code modes | `.roomodes` YAML with `roleDefinition`, `whenToUse`, tool groups; a documented "Boomerang" orchestrator that splits work into subtasks with "a clearly defined scope" and "only perform the work outlined". <https://raw.githubusercontent.com/RooCodeInc/Roo-Code/main/apps/docs/static/downloads/boomerang-tasks/roomodes.json> | Apache-2.0 | about 2.5 KB | Delegation format, not a sizing rule. Packaging idea: per-mode tool limits. |
| Cline memory bank | Six files (projectbrief, productContext, activeContext, systemPatterns, techContext, progress) read at the start of each task. No sizing or review content. <https://github.com/cline/cline/blob/main/docs/best-practices/memory-bank.mdx> | Apache-2.0 (repo LICENSE) | n/a | Memory pattern only; the page did not state the instruction text's licence. |
| OpenHands | Skills (formerly microagents) under `.agents/skills/` including a `custom-codereview-guide.md` (9.9 KB). I did not read it. <https://github.com/OpenHands/OpenHands/tree/main/.agents/skills> | MIT | n/a | Not assessed. |
| SWE-agent | Config-driven; the default has a single loop with no plan or review stage. Listing only. <https://github.com/SWE-agent/SWE-agent/tree/main/config> | MIT | n/a | No planning prompt to adopt. |
| Devin playbooks | A playbook is "a custom system prompt for a repeated task": Procedure (one imperative step per line), Specifications (postconditions), Advice and Pointers, Forbidden Actions, Required from User. No length or sizing guidance; warns against making tasks "too specific unless you really need to". <https://docs.devin.ai/product-guides/creating-playbooks> | docs, no licence | n/a | The section list is a handy brief format. |
| Factory.ai custom droids | A droid is a Markdown file with YAML front matter (`name`, `description`, `model`, `reasoningEffort`, `tools`) in `.factory/droids/`. The docs show review-oriented examples (summarise the intent, flag correctness risks and missing tests) and no planning droid. <https://docs.factory.com/cli/configuration/custom-droids> | docs, no licence | n/a | Packaging idea (tool policy in front matter). |
| OpenAI Codex / AGENTS.md | Files concatenated from root down, closer wins, capped at `project_doc_max_bytes` (32 KiB default); review rules belong in a `## Code Review Rules` section, kept concise. <https://learn.chatgpt.com/docs/agent-configuration/agents-md> | docs | 32 KiB cap | No planning content. |
| AWS Kiro | Specs are three files: requirements (or bugfix), design, tasks; sub-tasks marked `*` are optional; Quick Spec skips approval gates. The page gives no EARS example, no sizing rule and no prompt text. <https://kiro.dev/docs/specs/> | docs | n/a | "Not found" for published prompts. |

---

## 2. What the sources say about size and prescription (cross-cut)

- **Task size.** "One session" (OpenSpec), "fit in a single fresh context window" (mattpocock `to-tickets`), "smallest unit that carries its own test cycle" (superpowers), "independently testable increment" per story (Spec Kit). All are qualitative; none gives a number of files, lines or minutes. The numeric sizing evidence is in the sibling note. (research-task-triage-and-decomposition.md)
- **What a task may prescribe.** Three views: (1) exact files, signatures and test names, no bodies (superpowers current `writing-plans`); (2) a file path on every task (Spec Kit, BMAD "Actionable"); (3) behaviour only, no paths or snippets, because they go stale (mattpocock `to-tickets`, `AGENT-BRIEF`, OpenSpec specs). The first two are what make a plan checkable by `Glob`; the third protects against an unchecked claim being baked in. **[ANALYSIS]**
- **Checking a plan's claims.** Only cc10x (paths via `Glob`, claim tags) and BMAD (claims check, on code not on a plan) address it, in prompt text. OpenSpec and Spec Kit rely on schema validation and cross-artifact consistency.

---

## 3. Comparison table

Letters are the needs A to G from the top of this note. "U" is whether the text is designed for unattended or gated stages. Sizes are lines/words of the file(s) cited above.

| Candidate | Best file for | Licence | Package | Size | U | Evidence |
| --- | --- | --- | --- | --- | --- | --- |
| Spec Kit | A `clarify`, B `specify`, C `tasks`, D `analyze`+`checklist` | MIT | Markdown command with YAML front matter and a scripts block | 170 to 379 lines each; lean preset about 20 | Gated; `specify` guesses and caps open questions | none found |
| OpenSpec | B and C: schema instructions | MIT | one YAML schema plus small templates; CLI `validate` | tasks instruction about 35 lines | Gated | none found |
| BMAD `build-auto` | D claims-check and Ready standard, E route, unattended HALT | MIT | templated step files | claims-check 14/237; workflow 5.9 KB | Unattended | eval case present, no results read |
| superpowers | C `writing-plans`, F TDD, G reviewer | MIT | `SKILL.md` plus subagent prompt files | 204/1,637; 330/1,475; 209/1,354 | Gated plan, subagent execution | none found |
| mattpocock skills | A `grilling`, C `to-tickets`, E `triage`, F `tdd`, G `code-review` | MIT | `SKILL.md` | 30/306; 105/909; 112/990; 39/621; 89/1,083 | Gated (human quiz steps) | none found |
| cc10x plan-review-gate | D feasibility | MIT | one `SKILL.md` | 139/1,538 | Fail-closed, 3 rounds | none found |
| Anthropic harness and quickstart | C work-list format, F one-feature rule | MIT (quickstart); post is prose | two prompt files | 106/526 and 197/874 | Unattended | qualitative post only |
| Taskmaster | E and C complexity score | MIT plus sale restriction (do not copy) | JSON with Handlebars | 124-word system prompt | Tool-driven | none found |
| Aider architect | pattern for the plan-to-implement hand-off | Apache-2.0 | Python string | about 10 lines | Two-model | benchmark claims not checked here |
| Agent OS `shape-spec` | A and B | MIT | Markdown command | 267/996 | Interactive only | none found |
| Devin, Factory, Roo, Cline, Codex, Kiro | format ideas | docs or Apache-2.0 | various | n/a | various | none found |

---

## 4. [ANALYSIS] Best candidate per need

All of this is my judgement from the texts above, not tested on a small model.

- **A. Clarify before planning.**
  - *Adopt:* the `grilling` skill's core (frontier of questions, recommended answer per question, facts are looked up, not asked), plus Spec Kit `clarify`'s ambiguity taxonomy and its rule to skip questions that are about method or task breakdown.
  - *Change:* in a gated factory the "user" is the proposal approval gate. The stage should write at most 3 to 5 numbered questions, each with a recommended answer, and stop at the gate; unanswered ones carry into the proposal as assumptions (Spec Kit's `[NEEDS CLARIFICATION]` cap of 3). Cut the interactive loop. Use the taxonomy as a short checklist of about ten words each, not Spec Kit's 290 lines.
  - *Too long for 3B-active:* superpowers `brainstorming` (355 lines), Spec Kit `clarify` as shipped.
- **B. Proposal or spec from a request.**
  - *Adopt:* OpenSpec's proposal instruction (Why, What Changes, Capabilities, Impact; "why not how") and spec rules (behaviour contract, requirement under 500 characters, one WHEN/THEN scenario each, the "implementation can change without changing visible behaviour" test). Add mattpocock's "Out of Scope" and Spec Kit's Assumptions and capped open questions.
  - *Change:* we want What, Why, Non-goals, Open questions. OpenSpec has no Non-goals in the proposal (the design has Goals / Non-Goals); add it. Drop the CLI-specific text (`openspec list`, stores, `--json`).
  - *Gap:* nothing here says how to keep a spec from restating an unchecked claim about the code. See D.
- **C. Break a spec into small tasks.**
  - *Adopt:* OpenSpec's tasks instruction for the rules (one session, ordered by dependency, each task states its verification, tests inside the owning group); superpowers' "Task Right-Sizing" and Interfaces block (Consumes, Produces) so a task is self-contained for a fresh session; mattpocock's ticket fields (blocked by, behaviour, acceptance boxes); the "plan longer than the code has written the code" proportion check.
  - *Change:* decide the prescription rule ourselves, since the sources disagree. My suggestion: a task may name files and signatures it will create and the test it will pin, but must not state how the code works today, and must mark any statement about existing code as a claim for the D check (below). Add one concern per task as an explicit sentence (not stated in any source in exactly those words). No source gives a numeric size cap; ours must be set from the pilot data.
  - *Too long:* Spec Kit `tasks` (224 lines, mostly hooks and format rules), Taskmaster `parse-prd` (644 words, and not copyable).
- **D. Review a plan for feasibility and size; review a spec against a design.**
  - *Adopt:* cc10x's feasibility table (every path passes `Glob`; ordering; no guessed files presented as verified; claim tags `proven_by_code` / `inferred` / `needs_user_confirmation`) and its fail-closed rule with a 3-round cap; BMAD's seven-property Ready standard and 237-word claims check; Spec Kit `analyze`'s coverage passes (requirement with no task, task with no requirement, tasks naming undefined files) and `checklist`'s "unit tests for English" for spec versus design.
  - *Change:* turn the path and claim checks into a script where possible: path existence is a deterministic check, not a model judgement, so the reviewer stage should receive its output, not run `Glob` itself. Cut cc10x to the feasibility table and one verdict line. Run claims-check against the plan before work, not after code (BMAD uses it on code).
  - *Gap:* no published prompt checks "can a fresh session finish this task" or sizes a task against the repo. cc10x's "complexity proportional" and superpowers' "Proportion" are the nearest.
- **E. Triage or classify before work.**
  - *Best partial:* mattpocock `triage` (readiness states, "verify the claim before grilling", an agent brief) and BMAD step 1 (route to oneshot or full, `multiple-goals` warning, HALT on unclear intent).
  - *Change:* neither classifies size. Taskmaster's complexity prompt is the only sizing prompt, but it scores from task text alone with no calibration and cannot be copied. We would write this ourselves: a few fields (size class, ambiguity, discovery needed, one-concern yes/no) as JSON, ideally filled using facts from a repo-reading step.
  - *No good candidate for size.* The sibling note covers evidence for routing.
- **F. Test-first discipline for a small model.**
  - *Adopt:* mattpocock `tdd` (39 lines: seams, red before green, four anti-patterns) as the base, with superpowers' one-line principle "if you didn't watch the test fail, you don't know if it tests the right thing". Keep the harness's own check that the test fails first; both skills only ask the model to do so.
  - *Change:* do not use the superpowers file whole (330 lines, rationalisation tables) for a 3B-active model.
- **G. Task-level review.**
  - *Adopt:* superpowers' `task-reviewer-prompt.md` as the structure (Missing / Extra / Misunderstood for spec compliance; treat the implementer's report as unverified claims; severity calibration; verdict plus `file:line`), split into our three reviewers: spec compliance (Part 1), quality (Part 2), and simplicity from mattpocock `code-review`'s smell list ("Speculative Generality", "Middle Man", "Duplicated Code").
  - *Change:* each reviewer prompt should shrink to about 40 lines and one question. The Spec axis wording "quote the spec line for each finding" is cheap and keeps a small model grounded.
- **What has no good candidate.** (1) A numeric or calibrated task-size triage. (2) A feasibility check built for a small model. (3) Any prompt with measured results on a small local model. (4) A stage that checks a plan's claims about existing code before work starts, other than cc10x's heavy gate.

## 5. Which are too long or too chatty for a 3B-active model

Judging by size and interactivity, not by trial: superpowers `brainstorming` (355 lines, interactive), OpenSpec workflow skills in `src/core/templates/workflows/` (29 to 36 KB each), Spec Kit `clarify`, `specify`, `checklist` (290 to 380 lines), BMAD `step-04-review` (183 lines, 2,777 words) and Agent OS `shape-spec` (interactive only). Reasonable sizes: mattpocock `grilling`, `tdd`, `to-spec`, `to-tickets`; BMAD claims-check; superpowers implementer and reviewer prompts after trimming; OpenSpec tasks instruction; Spec Kit's lean preset. **[ANALYSIS]**

## 6. What I could not verify

- Whether any prompt here improves results with a small quantised model: no source publishes such a test, and I ran none.
- The text of Kiro's, Devin's and Factory's own planning prompts: not published.
- The OpenHands code-review guide, SWE-agent configs, the Tessl `feasibility-reviewer`, the Smithery `plan-review` skill and the other plan-reviewer listings: listings only.
- Whether BMAD's `step-01` routing rule is a short enough criterion to lift: I read the structure but not its full decision logic.
- Licence of Cline's memory-bank instruction text separately from the repo (repo LICENSE is Apache-2.0); Taskmaster's exact legal reading of its added condition.
- Repository state is the default branch on 2026-12-20; these repos change weekly (BMAD's layout in particular differs from the version described by older articles).

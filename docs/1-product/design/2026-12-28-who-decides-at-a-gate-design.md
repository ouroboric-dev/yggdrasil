---
title: Who decides at an approval point design doc
status: accepted
date: 2026-12-28
related: [../charter.md, 2026-12-24-credential-gateway-design.md, 2026-12-23-layers-design.md, 2026-12-20-run-dashboard-design.md, ../../2-engineering/specs/2026-10-11-yggdrasil-v0-spec.md]
style: direction
---

# Who decides at an approval point design doc

| | |
| --- | --- |
| **Author** | the founder, with Claude Code (Opus 5.6), from a conversation held 2026-12-27 and 2026-12-28 |
| **Within** | Odin holds the run that waits, the check of an answer, the confirmation page and the connection of an agent; Gungnir holds the schemas of an answer, of a delegation and of the ledger's new fields |
| **Engineering specs** | none yet. A change proposal and a plan follow once this design is approved |
| **Process** | tier 3, [spec-driven development](https://github.com/ouroboric-dev/ouroboric/blob/main/docs/4-ways-of-working/spec-driven-development.md) |

**Decided** is the founder's, said in the conversation. **Proposed** is the author's call, with its reason.

## 1. Summary

Two questions meet at an approval point today, and `ygg` treats them as one:

- **May this run use a paid service?** That is about a credential. It is answered once, when the run starts.
- **Who may decide this?** That is about identity. It is answered at each approval point.

This design takes them apart. A run stays alive while it waits, and keeps its credentials in memory, so an answer
never needs one. Each answer says who gave it, and `ygg` checks that.

It also starts from how the factory is used: an operator talks with an agent, and the agent calls `ygg`. The agent
prepares and drafts. The operator confirms, or has delegated that approval point to that agent for that run.

```text
operator  <-- talk -->  agent  -- starts, reads, drafts -->  ygg run (waits, holds the credentials)
    |                                                            ^
    '-- confirms what ygg itself shows --------------------------'
```

## 2. Intent

The founder, after the first real run through the credential gateway: "If the credentials were provided at the start
of the run through ygg command, why it's unavailable at the gate and I need to provide it again?" And then: "At the
gates, it's less about providing the same credentials again, it's more about identity management to prove that it is
the operator of the run that is approving or rejecting and not an agent or someone else."

On delegation: "that one which was delegated the run is allowed, but not others."

On how it is used: "The best way I have used ygg was asking for an agent to call it, I personally rarely call ygg
commands myself. the conversation is needed because at the gates we might need to reason about different paths
together."

On the proof: "the level of security needed and the cost for that security is a decision only the operator can take."

An approval point is worth what the approval is worth. Today nothing tells a person's approval from one that an agent
sent on its own.

## 3. Goals, non-goals, anti-goals

### Goals

- The operator gives the credentials of a run once, at its start, however many approval points it has.
- An agent can do all the work around an approval point. It cannot decide in the operator's name, as
  far as the proof that the operator chose holds.
- The operator chooses how strong that proof is, and what it may cost them.
- The operator can delegate named approval points of one run to one agent, and take that back.
- Another agent, or the same one in another session, is refused.
- The ledger says who decided each approval point, and how that was checked.
- An answer counts only for what its giver saw.

### Non-goals

- **Protection from a hostile program of the operator's own user.** Such a program can imitate a page, change the files
  of a run or replace `ygg`. §5.8 says what is left to it.
- **Several operators of one run,** roles, or an approval that needs two people.
- **An arbiter that `ygg` starts in a sandbox and that the operator can talk with.** Later (§8).
- **Approvals on a code host.** A pull request keeps its own rules.

### Anti-goals

- **A prompt that says yes by habit.** Every confirmation shows what is decided. One that is asked for each trifle is
  no longer read.
- **A credential used as proof of identity.** Whoever can unlock a token is not thereby the operator of a run.
- **A key on the disk that any program of the operator can take,** presented as proof.
- **A second way of working.** The commands of the terminal stay, and give the same answers by the same check.

## 4. What is there today

Read in the code on 2026-12-28.

- **`ygg` ends at an approval point,** with exit code 3. The token was only in its memory, so `ygg run approve` is a new
  process that asks its source again before it records anything.
- **Nobody checks who answers.** Any process of the operator's user can run `ygg run approve`. The ledger's
  `gate_approved` and `gate_rejected` hold the approval point and the note, and not who gave it. Only `part-done` records
  the login name.
- **The approval points can be passed without an answer.** `ygg run resume --mode unattended` at a stop loosens the mode
  of the run, and `--config` gives it another file with other `gates:` and caps. Neither asks anybody.
- **The run page can answer.** `ygg graph` starts `ygg run approve` or `reject`, on `127.0.0.1` and under a key. An
  answer from there counts only for the very stop that the person saw. An answer from the terminal has no such check: on
  the first real run one rejection was sent twice, and the second one threw away a new proposal.
- **Some approval points are hard.** They stop in every mode, and no config can change that: among them
  `guardrail-change`, `budget-cap`, `real-secrets-or-user-data` and `deploy-prod`.
- **Delegation exists as a custom only.** The company's skill `ygg-gates` tells an agent to ground each answer in an
  accepted document, and to leave hard stops and a spec that deviates from its design to a person. Nothing in `ygg`
  enforces it.

## 5. The design

### 5.1 The run waits

- **Decided:** the credentials are given once, at the start of the run.
- **Proposed:** at an approval point the process of the run stays, and keeps the credentials in its memory. It lets go of
  all else: the sandboxes, the gateway, the locks and what it had read of the config. *Reason:* the run page, the review
  of the screens and `ygg run push` need the locks while a run waits, and a gateway would hold the token in a container.
- **An answer wakes it.** The command that brings the answer needs no credential. The process then takes the run up as
  `ygg run resume` does: it reads the config, the layers and the state of the repositories again. So a cap that the
  operator raised while it waited counts, with the operator's proof (§5.3). Only the credentials are not asked for,
  unless the config now names another source.
- **When no process waits,** because it was ended or the machine was started again, the run is safe on the disk as
  today. The next answer takes it up, and asks for the credentials once more.
- **Decided: it does not wait for ever.** After 12 hours by the clock on the wall, time asleep included, or after the time that the
  operator's config names, the process ends and the credentials with it. *Reason:* a forgotten run should not hold a token
  for weeks.
- **It ends as soon as the run goes on without it,** or is removed. So no process keeps a token for a run that another
  command took up.
- **Who gets a run that waits:** one that is started in a terminal, by an agent through its connection (§5.5), or with a
  flag. Every other caller gets exit code 3 as today, so a script and a run in CI do not hang.
- **The run is nobody's child.** A source that asks in the terminal asks first. Then the run goes on by itself, and the
  command follows it and returns at the stop. The end of a session, of a terminal or of a tool call does not end the run.
  Ctrl-C does while the run works, as today, and has nothing to stop while it waits.

### 5.2 Three kinds of approval point

| Kind | Who decides | Which |
| --- | --- | --- |
| **Together,** the default | the operator confirms, after the conversation | every approval point that is not of another kind |
| **Delegated** | the agent that holds the delegation | the soft approval points that the operator named for this run |
| **Always the operator** | the operator only, and `ygg` refuses to delegate it | the hard approval points, and each stop at which the engine asks for a person in every mode: work that deviates from an accepted design, a spec that leaves out a decision of its owner, a plan of several parts, a contract change that was found by a guess |

- **Decided:** a stop that protects a guardrail always comes to the operator.
- **The stops that ask for a person today** keep asking for one, and a deviation stays with the operator as the skill
  `ygg-gates` says. This design loosens neither.
- **An approval point that is delegated stops in every mode,** also where the mode would let it pass. The mode
  `unattended` passes a point with nobody's judgement; a delegation gives it a judge who has to give a reason.
- **What a company lists in a layer's `stops`** cannot be delegated either, once the layers reach a run.

### 5.3 The operator confirms

- **`ygg` shows what is decided, not the agent.** The confirmation page of `ygg` has the run's title, the approval
  point, the decision, its whole text, the documents it is about, any choice saved for it earlier, and who drafted it.
- **The operator proves presence** in the way they chose (§5.4).
- **The answer is bound.** It names the run, the stop with its time, and the hashes of what was shown and of the answer's
  text. `ygg` refuses it for any other stop, for a changed document, and a second time. This holds for every door: the
  terminal, the page and the agent.
- **The same proof guards every way around an answer,** from every door: a looser mode, a config with looser `gates:` or
  higher caps, and a task that is taken up again after the run gave it up. An edit of the config file counts too. `ygg`
  compares the config with the one that the run recorded, and at a start with the last one that the operator confirmed. The page shows
  what is looser. This holds at a delegated approval point as well.
- **A draft that is not right is cancelled.** The operator says why in the conversation, and the agent drafts again.
- **Without an agent** the operator runs `ygg run approve` or `reject`, or uses the run page, and gives the same proof.

### 5.4 The operator chooses the proof

**Decided:** `ygg` offers several proofs, and the operator alone weighs what each protects against what it costs.

| Proof | What the operator does | What it is worth | What it costs |
| --- | --- | --- | --- |
| **A passkey on a phone** | scans a code and unlocks the phone | strong: the touch happens outside the computer. Where the phone's maker copies the passkey to a browser on the computer, it is worth what that browser asks for | a phone; Bluetooth and the internet on both |
| **A passkey on a security key** | touches the key | strong: the key cannot be copied or touched from afar | the key has to be bought |
| **An SSH key on a security key** | touches the key | strong, for the same reason; it works in a terminal with no browser | the key has to be bought |
| **A passkey in a password manager** | confirms in its window | weaker: an agent that drives the desktop might confirm it | nothing more |
| **The password of the system account** | types it | an agent does not know it; but it signs nothing, and a false window can ask for it | nothing; it works with no browser |
| **None** | answers as today | nothing: any program of the operator can answer | nothing |

- **`ygg` says what each is worth when the operator chooses,** and does not argue afterwards. It refuses none of them and
  prefers none by itself. The how-to recommends the phone, since most operators have one, if the small proof of §9 shows
  that it works.
- **The operator can set up more than one,** and use any of them. A phone that is lost is then no lock-out.
  Together they are worth as much as the weakest of them, and `ygg` says so when one is added.
- **The record names the kind of proof** that was set up and used (§5.7), so a reader can judge an approval. For a passkey
  that is what the browser reports.
- **A proof is set up once on a machine.** From then on `ygg` refuses an answer without one. Before that, or with none
  chosen, answers count as today, the record says `not checked`, and `ygg doctor` says that anybody can answer.
- **To add a proof or to take one away needs one that is set up,** and "none" is chosen in the same way. **Proposed:** a
  proof can add or take away only what is not stronger than itself, by the table. So an agent that gets past a weak one
  cannot remove a strong one.
- **The choice is no key of `factory.yaml`,** which an agent could edit. Only `ygg` changes it, after a proof.
- **The first proof cannot be guarded that way,** so the operator sets it up themselves. An operator who has lost all of
  them can start afresh by hand. `ygg doctor`, the next confirmation page and the record of the next run show both.
- **With no proof, `ygg` takes no delegation,** since any agent could answer anyway. The agent then works by the skill, as
  today.
- **An operator who delegates today, by the skill, sets up a proof at I4 and not before** (§6): from then on an agent with
  no delegation in `ygg` cannot answer. *Reason:* an exception for a while would be a way around the proof.

### 5.5 An agent works with a run

- **The agent's program opens a connection to `ygg`** and keeps it for its session. Through it the agent can start a run,
  read its state and its documents, hand in a draft, and answer where it holds a delegation. **Proposed:** the connection
  is a server of the Model Context Protocol that the agent's program starts. *Reason:* the programs in use support it.
- **The connection is the identity.** `ygg` gives it a name at random. There is no key and nothing on the disk that
  another agent could take. When the connection closes, the identity is gone, also when only the server was started again.
- **Decided: an agent's helpers count as the agent.** A program can give its own subagents the same connection, and `ygg` cannot
  tell them apart. Whoever delegates to an agent delegates to what it starts.
- **An agent that calls the commands instead** can read. Its answers need the operator's proof like any other.
- **Decided: a start is confirmed by the operator when it delegates something, or loosens the mode or the config.** Any other start is bounded by
  the caps of the config, as today.
- **The credential does not pass through the agent.** `ygg` runs the operator's command, as today. A source that can ask
  only in a terminal does not serve a run that an agent starts. The how-to shows sources that ask in a window.
- **A draft does not block.** The agent hands it in and asks later what became of it, since the programs end a call that
  is silent for long.

### 5.6 A delegation

- **It names** one run, one connection, the approval points, and an end: a time, or the end of the run.
- **The operator gives it at the start or later,** on the confirmation page, and can take it back at any moment. An answer
  that `ygg` has already recorded stays.
- **When the connection or the process of the run ends, so does the delegation.** The approval points come back to the
  operator.
- **A delegated answer says what it rests on.** An approval too quotes at least one source. A source is a document
  that was accepted and on the default branch, as last fetched from its origin, when the run started, or an answer that the
  operator gave in this run. The work under
  review is no source for itself. `ygg` checks that the quote is there; whether it fits is the agent's judgement, and the
  record shows it.
- **An answer without a source is a draft,** and goes to the operator.
- **A delegate cannot** loosen the mode, change the config, overrule a finding or delegate further. After three rejections
  in a row at one point the next answer is the operator's, since each costs a new round.

### 5.7 What the record says

Each `gate_approved` and `gate_rejected` gets:

| Field | Values |
| --- | --- |
| who decided | the operator, or a delegate by the name of its program and of its connection |
| how that was checked | the kind of proof, or `not checked` |
| who drafted it | when another than the one who decided |
| what was seen | the hashes of the documents and of the answer |
| what it rests on | for a delegate: the file, its commit and the quote |

These fields hold no name of a person, an account or a machine, since a report can be shared.

### 5.8 What is left to a hostile program

An agent on the host runs as the operator's user. With intent, it could change the run's files, replace `ygg`, read the
memory of a process where the system allows it, or show a page that looks like that of `ygg`.

This design stops an agent that approves by mistake, on its own initiative, because a text told it to, or for a run that
is not its own.

- **The proof covers the answer, and the eye covers the page.** A security key signs a value that `ygg` made from the
  answer. It does not show the text. The operator trusts the page for that.
- **An agent that drives the operator's browser or desktop** can press any button there. Only a proof
  outside of both, a phone or a security key, withstands that. An operator who chooses another accepts it knowingly.

## 6. Approaches considered, and the order of work

| Approach | For | Against |
| --- | --- | --- |
| **The agent drafts, `ygg` asks the operator, and some points are delegated.** Chosen | it is how the factory is used; each kind of approval point has one that decides | the most to build |
| **`ygg` waits in the operator's own terminal and asks there** | small; one prompt for the credentials | it leaves out the agent, and says nothing about who answers |
| **An arbiter that `ygg` starts in a sandbox** | the strongest identity, since `ygg` made it | the operator cannot reason with it as with an agent in a session; later (§8) |
| **A helper that keeps the credentials for hours** | one prompt for several runs | any program of the user can ask it, and it says nothing about identity |
| **A pair of keys for each agent, and signed answers** | a signature can be checked later | it shows no more than an open connection does, since nobody vouches for the key |

**Decided:** I1 is built at once, and I2 to I4 after order 3 of the roadmap. The work goes in steps:

1. **I1: the run waits, and an answer is bound to what was seen.** Useful alone: the credentials are given once, and no
   answer lands twice or on another stop.
2. **I2: the operator's proofs,** all those of §5.4, the confirmation page and the record of who decided. Useful alone
   for an operator who delegates nothing.
3. **I3: the connection of an agent:** start, read, draft. It needs I2.
4. **I4: delegation,** with the check of what an answer rests on. It needs I3.

## 7. Changes to other documents

- **The v0 spec, §7:** a stop no longer always ends the process; who may answer; what a looser mode needs; what an event
  records. This is a `guardrail-change`.
- **The credential gateway design:** it decided that nothing is kept running between commands (§5.1). That gives way for a
  run that waits. Its helper for several runs (§8) stays a later matter.
- **The layers design:** `stops` also means "not delegated".
- **The run dashboard design:** its approvals go through the confirmation.
- **The roadmap:** a letter, **I**, and its place in the order.
- **The skill `ygg-gates` and its scripts,** at I4: `ygg` does what they do now.

## 8. What comes after

- **An arbiter in a sandbox that the operator can talk with,** under the same rules of delegation.
- **A confirmation from another device,** such as a phone, when the operator is away.
- **A stronger proof for the hard approval points only,** where an operator wants the easy one for the rest.
- **Several operators,** and an approval that needs two of them.

## 9. Open questions

A small proof before I2 answers these, and the operator's machine is where it runs:

1. **Does a passkey work on a page of `ygg` at `localhost`,** from a phone, from a security key and from a password manager?
   A kind that does not work is left out of the table, and the others stay.
2. **What can an agent that drives the browser do** with each of them? The answer goes into the words with which `ygg`
   says what a proof is worth.

## 10. Left to the builder

- How an answer reaches the process that waits, also for a run in a deep folder, and what a killed process leaves.
- What wins when an answer comes as the time ends, and how `ygg run rm` treats a run that waits.
- How a run that waits is shown: the status stays `stopped`, with a word that a process waits and until when.
- For each approval point, the list of what is shown and hashed.
- The words of the page, the names of the commands and flags, and the schemas.

## 11. Success

- A run with three approval points asks for its credentials once.
- With a proof set up, an agent that calls `ygg run approve`, `ygg run resume --mode unattended` or `--config` with looser
  rules changes nothing, and gets a message that says who can decide.
- With a proof set up, a second agent, and the first one in a new session, are refused where a delegation names the first.
- With a proof set up, no delegation can name a hard approval point, and a deviation comes to the operator also where the point is delegated.
- An answer that is sent twice, or after the document has changed, is refused, from every door.
- While a run waits, its page, the review of its screens and `ygg run push` work, and no container of it is left.
- A script that expects exit code 3 still gets it.
- The operator chooses among the proofs of §5.4 with their worth and their cost in view, and no proof is forced on them.
- The operator takes a change from the request to its delivery in a conversation, and pastes no command.
- From the ledger alone a reader can tell which approval points a person decided.

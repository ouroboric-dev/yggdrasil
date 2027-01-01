---
title: "A credential comes from a command proposal"
status: implemented
date: 2026-12-24
related: ["../../../1-product/design/2026-12-24-credential-gateway-design.md", "../../../1-product/roadmap.md"]
---

> **Changed by [model-endpoints](../2026-12-29-model-endpoints/delta.md) (2026-12-29), from the switch to endpoints on.** The commands of the block `credentials` stand at `endpoints.<name>.credential`, in the same form. How `ygg` runs a command stands.

## Why

The accepted credential gateway design (2026-12-24) keeps a model provider's token out of every session and, on the host, out of every file, environment and command line. This proposal is its step 1, and order 1 of the operator journey initiative in the roadmap: the operator's config may name a command as the source of a credential. Today `ygg` reads `CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY` and each tracker's token from its own environment, which the scripts fill by sourcing a plain file. So the token is in a file, in the environment of every `ygg`, and in the environment of most programs that `ygg` starts: host git, the `podman` clients of the model commands and of doctor, and the helpers of `ygg init`. After this change an operator whose config names commands runs the factory with no credentials file, and the token is in no environment on the host except that of the one session command that still needs it until step 2 (the gateway) is built.

## What changes

- Gungnir: `factory.yaml` gains `credentials`, a map with the fixed names `claude` and `openrouter`, each `{command: [<program>, <argument>...]}`. A tracker entry gains `token: {command: [...]}`, which excludes `token_env`.
- Odin: a new package holds the credentials of one `ygg` process. It runs a source's command with no shell, at most once, at the first need, and keeps the answer in memory. A credential with no command is read from the environment, as today.
- Odin: `ygg` refuses a config that names a credential command when the config file lies inside a git work tree.
- Odin: the agent adapters, the tracker and `ygg run report --redact` take a credential from that holder and no longer from `os.Getenv`.
- Odin: every program that `ygg` starts on the host gets an environment without the credential variables. A credential's own command is one of those programs. Two exceptions: the session command, which gets the one credential it needs, and a `ygg` that the dashboard starts, which needs them when the source is the environment.
- Odin: `ygg doctor` names the source of each credential that a role or a tracker needs, and says that the environment is the weakest source. It runs no command.
- Scripts, in yggdrasil and in the company umbrella: the credentials file becomes optional. A script that finds none loads nothing and lets `ygg` find its credentials.
- Documents: Odin's and Gungnir's architecture pages, the proof runs page, and the company's host guide, which shows the command source with three secret tools.

## What does not change

- A session still gets the token in its environment, and the firewall still opens the provider. That ends with step 2 of the design, the gateway.
- The tracker adapter still gets its token in its environment as `YGG_TRACKER_TOKEN`.
- The names of the environment variables, and every run of an operator whose config names no command.
- The sandbox, its image and its firewall. No guarded file of Gleipnir is touched.
- The marking of the `ygg` process against other processes of the user (design §5.2). It needs the live-run detection to move first, and comes with step 2.

## Leaves

The leaves the change expects to touch:

- engine/gungnir
- engine/odin
- the yggdrasil umbrella (scripts, documents)
- the company umbrella (scripts, the host guide)

## Success criteria

- With `credentials.claude.command` in the config and no credentials file, `ygg run` starts its first session, and the secret tool was asked once.
- A config inside a git work tree that names a credential command is refused before anything runs, with the file and the reason.
- With the environment as the source, the host git that `ygg` starts has no credential variable in its environment.
- `ygg doctor` prints the source of each credential and runs no command.
- No output of `ygg`, no log, no ledger event and no error message holds a credential or the output of a credential's command.
- A run of an operator whose config names no command behaves as before.

## Risks

- A secret tool that waits for a person makes `ygg` wait. A command that never answers must end with a plain message, and the time limit must be long enough for an unlock.
- A `ygg` with no terminal (an approval from the dashboard, a detached approval) fails when the tool needs to ask. The design accepts this until the helper exists; the message must say what to do.
- An error path that prints a command's output would print a secret. Every message about a failed command names the credential and the program, and never its output.
- Taking the credential variables out of a child's environment could break a helper that needs one. None is known: the tracker adapter gets its token by an explicit list, and a session by the adapter.
- The work spans two leaves and two umbrellas, so it lands as several pull requests in an order: Gungnir, Odin's pin, Odin, the scripts.

## Decisions

- **Decided 2026-12-24:** the command source is the first step of the initiative, before the layers.
  The founder's choice: it stands alone and removes the credentials file, the pain point that started the audit.
- **Decided 2026-12-24:** each `ygg` command runs the source's command itself; no helper holds a token between commands.
  From the design. A helper is a later step.
- **Decided 2026-12-24:** a `ygg` with no terminal works while the tool is unlocked and fails plainly when it must ask.
  From the design, accepted for the first build.
- **Decided 2026-12-24:** the tracker's token gets a command as its source, and is still handed over in the adapter's environment.
  From the design.
- **Decided 2026-12-24:** a credential command is refused in a config inside a git work tree.
  From the design: a repository must never name a program that runs on the operator's machine.

## Open questions

- **q1:** How long may a credential's command take? Proposed: five minutes, since a person may have to unlock the tool; the limit is a constant, not a setting.
  (Who can answer: the author; the founder may overrule)
- **q2:** Does `ygg run report --redact` run the commands to learn the values it hides? Proposed: yes, for the credentials the config names, since the flag is explicit and a report that leaks a token is the worse failure.
  (Who can answer: the author; the founder may overrule)

## Notes

Built outside the factory, by agent sessions with pull requests a person approves, test first, as the roadmap says for this initiative. Step 2 of the design starts only after its three small proofs.

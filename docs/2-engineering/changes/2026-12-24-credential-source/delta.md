---
title: "A credential comes from a command delta"
status: accepted
date: 2026-12-24
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in Gungnir `schema/factory.schema.json` and `schema.Factory`
  - Will read: `factory.yaml` accepts a top-level key `credentials`, a map whose only keys are `claude` and `openrouter`. Each value is a map with the one key `command`, a list of one or more non-empty strings: a program and its arguments. Any other key, an empty list or an empty string is refused, with the file and the dotted key in the message.
- **R2** (modified), in Gungnir `schema/factory.schema.json` and `schema.FactoryTracker`
  - Will read: a `trackers` entry names its token by `token_env`, or by `token`, a map with the one key `command` in the form of R1, or by neither. An entry with both is refused: `trackers: project <name> names both token_env and token`.
  - Reads now: a `trackers` entry names its token by `token_env` or not at all; a key `token` is refused as unknown.
- **R3** (added), in Odin `docs/architecture.md`, a new part "Credentials" under Responsibilities
  - Will read: one holder serves the credentials of a `ygg` process: `claude`, `openrouter` and each tracker's token. For a credential whose config names a command, it runs the program with its arguments and no shell, with the environment of `ygg` less every credential variable (`CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY`, each tracker's `token_env`), its standard error on the standard error of `ygg`, and reads the credential from its standard output, less one trailing line end. It runs the command at the first need and at most once in the life of the process. For a credential with no command it reads the environment variable (`CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY`, the tracker's `token_env`).
- **R4** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: a command that exits with a failure, prints nothing, prints more than 64 KiB or does not end within five minutes fails the `ygg` command that needed it. The message names the credential and the program and never holds the command's output: `credentials.claude: the command op failed: exit status 1`. When `ygg` has no terminal on its standard input the message adds that the secret tool may need to be unlocked first.
- **R5** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: `ygg` refuses a config in which `credentials` or a tracker's `token` names a command when the config file, after its links are resolved, lies inside a git work tree: a folder that holds `.git`, or any folder below one. The message: `<file>: a credential's command may only be named in a config outside every repository`. The refusal comes when the config is loaded, before any command or session runs.
- **R6** (modified), in Odin `docs/architecture.md`, the agents and the tracker
  - Will read: the agent adapters, the tracker config and `ygg run report --redact` take each credential from the holder.
  - Reads now: the adapters read the environment of `ygg` at each session start; the tracker config looks `token_env` up in the environment; the report takes the values it hides from the environment.
- **R7** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: every program that `ygg` starts on the host gets an environment without `CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY` and each variable that a tracker's `token_env` names. Two exceptions: the session command, to which the adapter gives the one credential it needs, and a `ygg` that the dashboard starts, which keeps the environment it was given.
- **R8** (added), in Odin `ygg doctor`
  - Will read: for each credential that a role's agent or a project's tracker needs, `ygg doctor` prints one line with its source: `credentials.claude: from the command op` or `credentials.claude: from the environment (CLAUDE_CODE_OAUTH_TOKEN), the weakest source`, and a warning when the source is the environment and the variable is not set. It runs no credential's command.
- **R9** (modified), in the scripts `ygg-smoke-real.sh`, `ygg-smoke-realms.sh`, `ygg-smoke-loop.sh` (yggdrasil) and `ygg-proof-run.sh`, `ygg-gate-send.sh`, `experiment-frozen-task.sh` (the company umbrella)
  - Will read: the credentials file is optional. A script loads it in the subshell of the command when it exists, and loads nothing when it does not; it never fails for a missing file, and never prints it.
  - Reads now: four of the six refuse to start without the file, or without a name in it.
- **R10** (modified), in the company's host guide, `docs/2-engineering/host-setup.md`
  - Will read: the guide shows `credentials` with a command for three secret tools, says that the config then lies outside every repository, and names the credentials file as the fallback and the weakest source.
  - Reads now: the guide names the credentials file as the place of the tokens.

## Leaves

- engine/gungnir: R1, R2
- engine/odin: R3 to R8
- the yggdrasil umbrella: R9 (three scripts), the proof runs page
- the company umbrella: R9 (three scripts), R10

## Notes

No requirement touches a session, the sandbox or the firewall. Design §5.2's mark on the `ygg` process, and §5.3 to §5.5, belong to step 2.

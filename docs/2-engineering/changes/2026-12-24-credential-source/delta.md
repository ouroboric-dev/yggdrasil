---
title: "A credential comes from a command delta"
status: implemented
date: 2026-12-24
amended: 2026-12-24
related: ["proposal.md"]
---

## Requirements

- **R1** (added), in Gungnir `schema/factory.schema.json` and `schema.Factory`
  - Will read: `factory.yaml` accepts a top-level key `credentials`, a map whose only keys are `claude` and `openrouter`. Each value is a map with the one key `command`, a list of one or more non-empty strings: a program and its arguments. Any other key, an empty list or an empty string is refused, with the file and the dotted key in the message.
- **R2** (modified), in Gungnir `schema/factory.schema.json` and `schema.FactoryTracker`
  - Will read: a `trackers` entry names its token by `token_env`, or by `token`, a map with the one key `command` in the form of R1, or by neither. An entry with both is refused: `trackers: project "<name>" names both token_env and token`. A `token_env` must look like the name of a secret, since `ygg` takes that variable out of its environment (R7): the name holds `TOKEN`, `KEY`, `SECRET`, `PASSWORD` or `CREDENTIAL`, or ends in `_PAT`, in any case. Any other name is refused when the config is loaded: `<file>: trackers: project "<name>": token_env <NAME> does not look like the name of a secret`. This refuses a config that names, say, `PATH`, and a config whose variable has another name must rename it.
  - Reads now: a `trackers` entry names its token by `token_env` or not at all; a key `token` is refused as unknown.
- **R3** (added), in Odin `docs/architecture.md`, a new part "Credentials" under Responsibilities
  - Will read: one holder serves the credentials of a `ygg` process: `claude`, `openrouter` and each tracker's token. For a credential whose config names a command, it runs the program with its arguments and no shell, with the environment of `ygg` less every credential variable (`CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY`, each tracker's `token_env`, and `YGG_TRACKER_TOKEN`), its standard error on the standard error of `ygg`, and reads the credential from its standard output, less one trailing line end. It runs the command at the first need and at most once in the life of the process: the command runs under the process, not under the caller that asked first, so a caller that gives up does not end it, and every caller gets the one answer. When `ygg` ends it stops a command that still runs; a program that the command has detached from itself is not chased. For a credential with no command it reads the environment variable (`CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY`, the tracker's `token_env`).
- **R4** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: a command that exits with a failure, prints nothing, prints more than 64 KiB or does not end within five minutes fails the `ygg` command that needed it. The message names the credential and the program and never holds the command's output: `credentials.claude: the command op failed: exit status 1`. When the standard input of `ygg` is not a terminal, as for a detached `ygg` or one the dashboard starts, the message adds that the secret tool may need to be unlocked first. The null device is not a terminal.
- **R5** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: `ygg` refuses a config in which `credentials` or a tracker's `token` names a command when any folder on the way to the config file lies inside a git work tree: a folder that holds `.git`, or any folder below one. The way is the folder of the path as given and the folder of each link that is followed, so a link inside a repository is refused even when it points outside. The message: `<file>: a credential's command may only be named in a config outside every repository`. A config whose place cannot be checked, such as a pipe, is refused too: `<file>: a credential's command may only be named in a config file whose place can be checked`. `ygg` resolves the path once, checks it, and reads that resolved file. The refusal comes when the config is loaded, before any command or session runs.
- **R6** (modified), in Odin `docs/architecture.md`, the agents and the tracker
  - Will read: the agent adapters, the tracker config and `ygg run report --redact` take each credential from the holder.
  - Reads now: the adapters read the environment of `ygg` at each session start; the tracker config looks `token_env` up in the environment; the report takes the values it hides from the environment.
- **R7** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: every program that `ygg` starts on the host gets an environment without `CLAUDE_CODE_OAUTH_TOKEN`, `OPENROUTER_API_KEY` and each variable that a tracker's `token_env` names. `ygg` also takes these variables out of its own environment once the holder has read them. Three exceptions: the session command, to which the adapter gives the one credential it needs; the tracker adapter, which gets its token as `YGG_TRACKER_TOKEN`; and a `ygg` that the dashboard starts, which keeps the environment it was given. A limit: a command that reads no config (`ygg init`, `ygg project sync`, `ygg library pin`, `ygg dashboard serve` before a config is loaded, `ygg run rm --no-containers`) cannot know a tracker's `token_env` and does not strip it. The two fixed names and `YGG_TRACKER_TOKEN` are stripped by every command.
- **R8** (added), in Odin `ygg doctor`
  - Will read: for each credential that a role's agent or a project's tracker needs, `ygg doctor` prints one line with its source: `credentials.claude: from the command op` or `credentials.claude: from the environment (CLAUDE_CODE_OAUTH_TOKEN), the weakest source`, and a warning when the source is the environment and the variable is not set. It runs no credential's command.
- **R9** (modified), in the scripts `ygg-smoke-real.sh`, `ygg-smoke-realms.sh`, `ygg-smoke-loop.sh` (yggdrasil) and `ygg-proof-run.sh`, `ygg-gate-send.sh`, `experiment-frozen-task.sh` (the company umbrella)
  - Will read: the credentials file is optional. A script loads it in the subshell of the command when it exists, and loads nothing when it does not; it never fails for a missing file, and never prints it.
  - Reads now: four of the six refuse to start without the file, or without a name in it.
- **R10** (modified), in the company's host guide, `docs/2-engineering/host-setup.md`
  - Will read: the guide shows `credentials` with a command for three secret tools, says that the config then lies outside every repository, and names the credentials file as the fallback and the weakest source. It says that a command prints the credential and nothing else on its standard output, prints the same value each time and needs no prompt when a script runs it.
  - Reads now: the guide names the credentials file as the place of the tokens.
- **R11** (added), in Odin `docs/architecture.md`, "Credentials"
  - Will read: `ygg run`, and each command that takes a run up again (`resume`, `retry`, `approve`, `reject`), refuses before it starts a session or records anything when a credential it needs has no source: the config names no command for it and its variable is not set. It asks for the credentials of the roles of the run's graph, on a `resume` too, and, for a run of a tracker item only, for the token of the run's project, by its `token` command or its `token_env`. A role on a local model, a credential that no role of the graph uses, and the tracker's token of a run with no item are not asked for. So a `resume` can refuse for a credential that only a role already finished needed. It looks first at every variable, which costs nothing, and only then runs the commands, once each as in R3: so a tool that must be unlocked asks at the start and not in the middle of a run, and never before a refusal that a missing variable would give anyway. The message names the credential, the variable and the two ways out: `credentials.claude: CLAUDE_CODE_OAUTH_TOKEN is not set: name a command under credentials.claude, or set the variable`. The run is left as it was: nothing is written to its files and no kept tracker update is sent before the check, an approval or a rejection that is refused this way is not recorded, and the same command can be given again once the credential has a source.
  - Reads now: a variable that is not set is no failure at the start; the session that needs it fails when its role comes up, after the roles before it have run.

## Leaves

- engine/gungnir: R1, R2
- engine/odin: R3 to R8, R11
- the yggdrasil umbrella: R9 (three scripts), the proof runs page
- the company umbrella: R9 (three scripts), R10

## Notes

No requirement touches a session, the sandbox or the firewall. Design §5.2's mark on the `ygg` process, and §5.3 to §5.5, belong to step 2.

Amended on 2026-12-24, after the build of T001 to T009: R2 (the name of a `token_env`), R3 (`YGG_TRACKER_TOKEN`, the life of a command), R4 (the terminal), R5 (every folder on the way, a place that cannot be checked), R7 (the tracker adapter, the limit of a command that reads no config), R10 (what a command prints) and the new R11. The reviews of the tasks asked for each; R2 and R5 are stricter than the text accepted first.

# The credential-gateway spike

Prepared 2026-12-23 for decision 6 of the operator-journey audit
(`docs/5-research/2026-12-23-operator-journey-audit.md`): no agent can read a credential. This kit is throwaway.
It answers one question and is then deleted or rewritten properly.

## The question

Does a Claude subscription token (`claude setup-token`) work when Claude Code holds only a placeholder, and a gateway
outside it adds the real token to each request? If yes, the token need not enter the sandbox.

## What is known before the run

Read in Claude Code's documentation on 2026-12-23 (the gateway, authentication, environment and legal pages):

- `ANTHROPIC_BASE_URL` points Claude Code at a gateway. `ANTHROPIC_AUTH_TOKEN` is sent as `Authorization: Bearer`,
  and it ranks above `CLAUDE_CODE_OAUTH_TOKEN`, so a placeholder there is what the client sends.
- The docs say a gateway that passes a claude.ai login to Anthropic must forward `Authorization` and the OAuth
  capability in `anthropic-beta`. They do not name that value, and they do not describe a gateway that *adds* a
  subscription token. So this combination is **not documented**: only a run can tell.
- **Terms, for the founder to judge before the run.** The legal page says developers "may not collect, store, or
  intermediate Claude.ai credentials or session tokens", and that customers may not intermediate Claude usage on
  their end users' behalf. It does not address one person who passes their own token through their own gateway for
  their own sessions. If that reading is not acceptable, do not run this, and the gateway is for API keys and
  OpenRouter keys only.

## Files

- `gateway.py`: the gateway. It holds the token, replaces the client's credential and logs no secret.
- `run-spike.sh`: three runs of `claude -p` (a control and two gateway variants), with PASS or FAIL for each.
- `fake_upstream.py`, `stub-claude.sh`: stand-ins. With them the whole kit was dry-run on 2026-12-23 without a token.

## Run it

Give the token to this one command with your secret tool. Nothing prints it or stores it. For example, with the
credentials file the factory uses today:

```zsh
( set -a; . ~/.ygg/factory.env; set +a; ./run-spike.sh )
```

It costs three one-word answers on the subscription. Paste the output (it holds no secret) into the session that
continues this work.

## Read the result

| control | A | B | Meaning |
| --- | --- | --- | --- |
| FAIL | any | any | the setup is wrong; nothing is proved |
| PASS | PASS | PASS | a gateway works, and needs to add nothing |
| PASS | FAIL | PASS | a gateway works when it adds the OAuth beta value |
| PASS | FAIL | FAIL | not this way; read the statuses the gateway saw |

In A and B the line "claude held the real token" must say `False`.

## The second check: a secret manager with `ygg run`

Decision 6 also says a credential may come from a command. `ygg` reads the token from its own environment, so this
should work today with no change. It was not tried. To try it, start any run with scripted or real roles through
your secret tool instead of the file, for example `op run -- ygg run ...` or
`env CLAUDE_CODE_OAUTH_TOKEN="$(pass show claude/factory)" ygg run ...`, and check that the run starts its first
session. Then the file can go.

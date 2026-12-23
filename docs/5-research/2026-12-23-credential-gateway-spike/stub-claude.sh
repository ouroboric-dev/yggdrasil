#!/usr/bin/env bash
# A stand-in for claude, for the self-test: it calls the base URL with the bearer it was given and prints "ok" on a 200.
[ "${1:-}" = --version ] && { echo "stub 0"; exit 0; }
if [ -n "${ANTHROPIC_BASE_URL:-}" ]; then
  code="$(curl -s -o /dev/null -w '%{http_code}' -X POST "$ANTHROPIC_BASE_URL/v1/messages" -H "Authorization: Bearer $ANTHROPIC_AUTH_TOKEN" -H "anthropic-beta: stub-beta" -d '{}')"
  [ "$code" = 200 ] && echo ok || { echo "status $code"; exit 1; }
else
  [ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && echo ok
fi

#!/usr/bin/env bash
# The credential-gateway spike (operator-journey audit of 2026-12-23, decision 6): does a Claude subscription token
# work when Claude Code holds only a placeholder and a gateway outside it adds the real token?
#   run-spike.sh [--port N] [--claude BIN] [--beta VALUE]
# It needs CLAUDE_CODE_OAUTH_TOKEN (from `claude setup-token`) in ITS OWN environment: give it with your secret tool,
# for one command. It never prints the token, never writes it to a file, and gives it only to gateway.py and, in the
# control run, to claude as the factory does today.
# Three runs of `claude -p` with one short prompt each, in an empty HOME so that no login of yours is used:
#   control   claude holds the real token and talks to Anthropic directly (today's design; proves the setup)
#   A         claude holds a placeholder and talks to the gateway, which replaces Authorization
#   B         as A, and the gateway also adds the anthropic-beta value --beta (default oauth-2025-04-20)
# It prints PASS or FAIL per run with the statuses the gateway saw, then the verdict. Exit 0 it ran, 2 refused.
# Cost: three one-word answers on your subscription. Nothing is installed and nothing outside the temp folder is written.
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
port=18940 claude_bin="claude" beta="oauth-2025-04-20" upstream="https://api.anthropic.com"
while [ $# -gt 0 ]; do
  case "$1" in
    --port) port="$2"; shift 2 ;;
    --claude) claude_bin="$2"; shift 2 ;;
    --beta) beta="$2"; shift 2 ;;
    --upstream) upstream="$2"; shift 2 ;; # for the self-test only
    *) echo "usage: run-spike.sh [--port N] [--claude BIN] [--beta VALUE]" >&2; exit 2 ;;
  esac
done
[ -n "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] || { echo "spike: CLAUDE_CODE_OAUTH_TOKEN is not set in this command's environment" >&2; exit 2; }
command -v "$claude_bin" >/dev/null || { echo "spike: no $claude_bin on PATH" >&2; exit 2; }
tmp="$(mktemp -d)"; gw=""
cleanup() { [ -z "$gw" ] || kill "$gw" 2>/dev/null || true; rm -rf "$tmp"; }
trap cleanup EXIT
prompt="Reply with the single word: ok"
echo "claude: $("$claude_bin" --version 2>/dev/null | head -1)"

ask() { # ask NAME VAR=VALUE... : one claude -p in an empty HOME with only the given variables
  local name="$1"; shift
  mkdir -p "$tmp/$name/home"
  local out rc=0
  out="$(env -i PATH="$PATH" HOME="$tmp/$name/home" TERM="${TERM:-dumb}" LANG="${LANG:-C.UTF-8}" "$@" \
    timeout 180 "$claude_bin" -p "$prompt" --strict-mcp-config 2>"$tmp/$name/stderr")" || rc=$?
  if [ "$rc" -eq 0 ] && grep -qi '\bok\b' <<<"$out"; then
    echo "PASS  $name"
  else
    # the token is never in these: claude's stderr is filtered for it before it is shown
    echo "FAIL  $name (exit $rc): $(printf '%s' "$out" | head -c 200 | tr '\n' ' ') $(grep -vF "$CLAUDE_CODE_OAUTH_TOKEN" "$tmp/$name/stderr" | head -c 300 | tr '\n' ' ')"
  fi
}
gateway() { # gateway NAME [--add-beta VALUE]
  local name="$1"; shift
  python3 -I "$HERE/gateway.py" --port "$port" --upstream "$upstream" --log "$tmp/$name.log" "$@" >/dev/null & gw=$!
  for _ in $(seq 50); do (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null && return 0; sleep 0.1; done
  echo "spike: the gateway did not start on port $port" >&2; exit 2
}
seen() { # what the gateway saw, with no credential in it
  python3 -I - "$1" <<'PY'
import json, sys
rows = [json.loads(l) for l in open(sys.argv[1])] if __import__("os").path.exists(sys.argv[1]) else []
if not rows:
    print("      the gateway saw no request"); sys.exit()
st = {}
for r in rows:
    st[r["status"]] = st.get(r["status"], 0) + 1
print("      requests:", len(rows), "statuses:", dict(sorted(st.items())))
print("      credential headers claude sent:", sorted({h for r in rows for h in r["client_credential_headers"]}))
print("      anthropic-beta values claude sent:", sorted({b for r in rows for b in r["client_beta"]}))
print("      claude held the real token:", any(r["client_held_real_token"] for r in rows))
PY
}

ask control CLAUDE_CODE_OAUTH_TOKEN="$CLAUDE_CODE_OAUTH_TOKEN"

gateway A
ask A ANTHROPIC_BASE_URL="http://127.0.0.1:$port" ANTHROPIC_AUTH_TOKEN="spike-placeholder"
kill "$gw" 2>/dev/null || true; wait "$gw" 2>/dev/null || true; gw=""
seen "$tmp/A.log"

gateway B --add-beta "$beta"
ask B ANTHROPIC_BASE_URL="http://127.0.0.1:$port" ANTHROPIC_AUTH_TOKEN="spike-placeholder"
kill "$gw" 2>/dev/null || true; wait "$gw" 2>/dev/null || true; gw=""
seen "$tmp/B.log"

echo "Read it as: control FAIL = the setup is wrong, the other two prove nothing. A or B PASS with 'held the real"
echo "token: False' = a gateway can keep a subscription token out of the sandbox. Both FAIL = not this way."

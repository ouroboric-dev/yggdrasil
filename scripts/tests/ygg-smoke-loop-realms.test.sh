#!/usr/bin/env bash
# Tests that ygg-smoke-loop.sh and ygg-smoke-realms.sh, which nobody sits at, start their run with no terminal on
# standard input (change a-run-that-waits, T012).   scripts/tests/ygg-smoke-loop-realms.test.sh
# A stub `ygg` and a stub `devcontainer`: no model, no engine, no network. The test's folder is left in TMPDIR.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The whole test runs under env -i, with PATH, HOME and GOPATH in its own folder (hermetic.sh).
# shellcheck source-path=SCRIPTDIR source=hermetic.sh
. "$HERE/hermetic.sh"
HERMETIC_TOOLS="git jq python3" hermetic_enter "$@"
# shellcheck source-path=SCRIPTDIR source=stdin-tty.sh
. "$HERE/stdin-tty.sh"
S="$(cd "$HERE/.." && pwd)"
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export YGG_ENGINE_CHECK=0 # the engine environment has its own test (ygg-engine.test.sh)

printf '#!/bin/sh\necho 0.89.0\n' >"$T/bin/devcontainer"
cat >"$T/bin/fake-ygg" <<'EOF2'
#!/usr/bin/env bash
case "${1:-} ${2:-}" in "run --"* | "run approve" | "run reject" | "run resume" | "run retry") [ -z "${STDIN_LOG:-}" ] || { t=none; [ ! -t 0 ] || t=tty; echo "$2 $t" >>"$STDIN_LOG"; } ;; esac
case "${1:-} ${2:-}" in "run --project") mkdir -p "$3/.factory/runs/R1"; echo "{}" >"$3/.factory/runs/R1/ledger.jsonl" ;; esac
echo "the fake ygg: $*"
EOF2
chmod +x "$T/bin/devcontainer" "$T/bin/fake-ygg"
export YGG_CMD="$T/bin/fake-ygg" YGG_ODIN="$T/odin"
mkdir -p "$T/odin/testdata/smoke-loop" "$T/odin/testdata/smoke-realms/smoke-lead" "$T/it"
printf 'realms:\n  dir: x\n' >"$T/it/factory.yaml"

smoke() { # SCRIPT: runs it with a terminal on standard input
  hermetic_path_ok "$PATH" || { echo "FAIL the test's PATH leaves its folder: $PATH"; exit 3; }
  : >"$STDIN_LOG"
  with_tty "$S/$1" --folder "$T/it" --env "$T/no-such.env" >"$T/out" 2>&1
  rc=$?
}
for script in ygg-smoke-loop.sh ygg-smoke-realms.sh; do
  smoke "$script"
  check "$script: it ran to its end (exit $rc)" test "$rc" -eq 0
  check "$script: its run got no terminal on standard input" stdin_none --project
done

hermetic_done
exit "$fail"

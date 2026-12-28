#!/usr/bin/env bash
# Test of lib/smoke-seen.sh: the code of a stop, as the smoke scripts take it from what ygg printed. No engine.
set -uo pipefail
cd "$(dirname "$0")/.." || exit 1
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT
fail=0
check() { # check DESCRIPTION WANT GOT
  if [ "$2" = "$3" ]; then echo "PASS  $1"; else echo "FAIL  $1: got '$3', want '$2'"; fail=1; fi
}
# shellcheck source-path=SCRIPTDIR source=../lib/smoke-seen.sh
. lib/smoke-seen.sh || { echo "FAIL  lib/smoke-seen.sh"; exit 1; }

cat >"$T/first" <<'OUT'
Run r1 stopped at approval point plan-gate. Read /x/gates, then run one of:
  ygg run approve r1 plan-gate --seen 0000aaaa --project /x [--note "..." | --decisions <file>]
  ygg run reject r1 plan-gate --seen 0000aaaa --project /x --reason "..." | --decisions <file>
OUT
cat >"$T/second" <<'OUT'
$ ygg run approve r1 plan-gate --seen 0000aaaa --project /x
Run r1 stopped at approval point ui-gate. Read /x/gates, then run one of:
  ygg run approve r1 ui-gate --seen 1111bbbb --project /x [--note "..." | --decisions <file>]
- "repos/api": it is merged. Then run: git -C /x fetch origin && ygg run approve r1 part-done --seen 2222cccc
OUT
printf 'Run r1 stopped at approval point loop, which takes no approval. Read /x, then run:\n  ygg run reject r1 loop --seen 3333dddd --reason "..."\n' >"$T/reject"
printf 'Run r1 stopped at approval point old-gate. Read /x, then run:\n  ygg run approve r1 old-gate [--note "..."]\n' >"$T/old"

check "the code of the gate that is asked for" "--seen 0000aaaa" "$(seen_flag r1 plan-gate "$T/first")"
check "another gate's code is not taken" "--seen 1111bbbb" "$(seen_flag r1 ui-gate "$T/first" "$T/second")"
check "a command that was pasted is not one that ygg printed" "" "$(seen_flag r1 plan-gate "$T/second")"
check "a command after others on its line" "--seen 2222cccc" "$(seen_flag r1 part-done "$T/second")"
check "a stop that only takes a rejection" "--seen 3333dddd" "$(seen_flag r1 loop "$T/reject")"
sed 's/0000aaaa/4444eeee/g' "$T/first" >"$T/again"
check "the last one that was printed" "--seen 4444eeee" "$(seen_flag r1 plan-gate "$T/first" "$T/again")"
check "another run's code is not taken" "" "$(seen_flag r2 plan-gate "$T/first")"
check "an older ygg prints none" "" "$(seen_flag r1 old-gate "$T/old")"
check "a file that is not there" "--seen 0000aaaa" "$(seen_flag r1 plan-gate "$T/none" "$T/first")"
exit "$fail"

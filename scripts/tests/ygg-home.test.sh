#!/usr/bin/env bash
# Tests for lib/ygg-home.sh and lib/load-env.sh.   scripts/tests/ygg-home.test.sh
# Every case runs in a subshell with HOME, YGG_HOME and YGG_FOLDER of its own: the real home is never read.
# shellcheck disable=SC2329 # check calls the helpers by name
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S="$HERE/.."
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
# run CODE: the code under the lib, in a clean environment; out and err in $T/out, rc in $rc
run() { env -i PATH="$PATH" HOME="${H-$T/home}" ${YGG_HOME+YGG_HOME="$YGG_HOME"} ${OUROBORIC_HOME+OUROBORIC_HOME="$OUROBORIC_HOME"} ${YGG_FOLDER+YGG_FOLDER="$YGG_FOLDER"} XDG_CONFIG_HOME="$T/xdg" \
  bash -c ". '$S/lib/ygg-home.sh'; $1" >"$T/out" 2>&1; rc=$?; }
has() { grep -q -F -- "$1" "$T/out"; }
is() { [ "$(head -n 1 "$T/out")" = "$1" ]; }
mkdir -p "$T/home" "$T/xdg/ygg"
cfg() { mkdir -p "$T/home/.ygg"; printf '%s\n' "$1" >"$T/home/.ygg/config.yaml"; }

run ygg_home
check "ygg_home is ~/.ygg" bash -c "[ $rc = 0 ]" && check "  and says so" is "$T/home/.ygg"
YGG_HOME="$T/y" run ygg_home
check "YGG_HOME wins" is "$T/y"
YGG_HOME="rel/y" run ygg_home
check "a relative YGG_HOME stops, names it, and does not fall back to HOME" bash -c "[ $rc = 2 ] && grep -q YGG_HOME '$T/out' && ! grep -q '$T/home' '$T/out'"
H="rel" run ygg_home
check "a relative HOME stops and names YGG_HOME" bash -c "[ $rc = 2 ]" && has "YGG_HOME"
run ouroboric_home
check "ouroboric_home is ~/.ouroboric" is "$T/home/.ouroboric"
OUROBORIC_HOME="rel" run ouroboric_home
check "a relative OUROBORIC_HOME stops" bash -c "[ $rc = 2 ]" && has OUROBORIC_HOME
run ygg_home
check "XDG_CONFIG_HOME is not read" bash -c "! grep -q xdg '$T/out'"

# ygg_folder: flag, variable, file, in that order
cfg 'folder: /w/file'
run 'ygg_folder /w/flag'
check "the flag wins" is /w/flag
YGG_FOLDER=/w/var run 'ygg_folder ""'
check "then YGG_FOLDER" is /w/var
run 'ygg_folder ""'
check "then folder: of config.yaml" is /w/file
cfg "folder: '/w/with space'  # a comment"; run 'ygg_folder ""'
check "a single-quoted value with a space and a comment" is "/w/with space"
cfg 'folder: /w/plain value # a comment'; run 'ygg_folder ""'
check "an unquoted value stops at the comment" is "/w/plain value"
cfg "folder: '/w/a: b #c'"; run 'ygg_folder ""'
check "a quoted value keeps ': ' and ' #'" is "/w/a: b #c"
cfg "folder: '/w/it''s'"; run 'ygg_folder ""'
check "a doubled single quote is one" is "/w/it's"
cfg 'folder: "/w/q\"x\\y"'; run 'ygg_folder ""'
check "a double-quoted value with escapes" is '/w/q"x\y'
printf 'other: 1\nfolder: /w/second\n' >"$T/home/.ygg/config.yaml"; run 'ygg_folder ""'
check "the folder key may follow others" is /w/second

cfg 'folder: ~/work'; run 'ygg_folder ""'
check "a ~ value is refused, and says it is not expanded" bash -c "[ $rc = 2 ]" && has "not expanded"
cfg 'folder: relative/w'; run 'ygg_folder ""'
check "a relative value is refused" bash -c "[ $rc = 2 ]" && has "absolute"
run 'ygg_folder rel/x'
check "a relative flag value is refused" bash -c "[ $rc = 2 ]"
rm -f "$T/home/.ygg/config.yaml"; run 'ygg_folder ""'
check "no source: exit 2, names ygg init, prints nothing on stdout" bash -c "[ $rc = 2 ]" && has "ygg init"
check "  and guesses no path" bash -c "! grep -q 'ygg-it' '$T/out'"
YGG_HOME=rel run 'ygg_folder ""'
check "a relative YGG_HOME stops ygg_folder too" bash -c "[ $rc = 2 ]" && has YGG_HOME

# lib/load-env.sh: the credentials file is optional. It is sourced, not called, so that the file is loaded at the
# caller's own level. Every value here is made up.
V='made-up-value-0123456789'
E="$T/env"; mkdir -p "$E/dir.env" "$E/path"
# L FILE: the lines a caller writes
L() { printf "YGG_LOAD_ENV_FILE='%s' . '%s/lib/load-env.sh'" "$1" "$S"; }
NAMES='MADE_UP_A MADE_UP_B MADE_UP_C MADE_UP_D MADE_UP_E'
printf 'MADE_UP_A=%s\nexport MADE_UP_B=%s\ndeclare -x MADE_UP_C="%s"\ntypeset -x MADE_UP_D=%s\ndeclare MADE_UP_E=%s\n' "$V" "$V" "$V" "$V" "$V" >"$E/factory.env"
CHILD="bash -c 'for n in $NAMES; do [ \"\${!n-}\" = $V ] && echo \"\$n\"; done'"
run "set -euo pipefail; $(L "$E/factory.env"); $CHILD"
check "load-env: a child of the caller sees every name, declare and typeset lines included, and nothing else is said" bash -c "[ $rc = 0 ] && [ \"\$(tr '\n' ' ' <'$T/out')\" = '$NAMES ' ]"
cp "$T/out" "$T/new"
run "set -euo pipefail; set -a; . '$E/factory.env'; set +a; $CHILD"
check "  as with set -a; . FILE; set +a" cmp -s "$T/out" "$T/new"
run "set -eu; $(L "$E/none.env"); echo \"rc=\$? a=\${MADE_UP_A-unset}\""
check "load-env: a missing file is success, and says nothing" bash -c "[ $rc = 0 ] && [ \"\$(cat '$T/out')\" = 'rc=0 a=unset' ]"
run "set -eu; $(L "$E/dir.env"); echo \"rc=\$?\""
check "load-env: a folder is not loaded, and says nothing" bash -c "[ $rc = 0 ] && [ \"\$(cat '$T/out')\" = 'rc=0' ]"
for opts in '' e u x v a eu 'eux' 'va'; do
  run "${opts:+set -$opts; }before=\$-; $(L "$E/factory.env"); after=\$-; set +xv; [ \"\$before\" = \"\$after\" ] && echo same || echo \"\$before \$after\""
  check "load-env: the shell options are as before (set -${opts:-nothing}), and no value is shown" bash -c "grep -q -x same '$T/out' && ! grep -q '$V' '$T/out'"
done
run "$(L "$E/factory.env"); compgen -v | grep -E '^(_ygg_|YGG_LOAD_ENV)'; true"
check "load-env: it leaves no name of its own behind" bash -c "[ ! -s '$T/out' ]"
run ". '$S/lib/load-env.sh'; echo \"rc=\$?\""
check "load-env: with YGG_LOAD_ENV_FILE not set it says so, and answers 2" bash -c "grep -q -x 'rc=2' '$T/out' && grep -q 'YGG_LOAD_ENV_FILE' '$T/out'"
printf 'MADE_UP_A=%s\nMADE_UP_B=(%s\n' "$V" "$V" >"$E/broken.env"
for opts in +e -e; do
  run "set $opts; $(L "$E/broken.env"); echo \"rc=\$?\""
  check "load-env: a file that does not load is named (set $opts)" has "the credentials file $E/broken.env could not be loaded"
  check "  once, with none of its contents" bash -c "[ \"\$(grep -c 'could not be loaded' '$T/out')\" = 1 ] && ! grep -q -e '$V' -e MADE_UP '$T/out'"
done
run "$(L "$E/broken.env"); echo \"rc=\$?\""
check "load-env: and the answer is 1" has "rc=1"
printf 'false\nMADE_UP_A=%s\n' "$V" >"$E/fails.env"
run "set -e; $(L "$E/fails.env"); echo reached"
check "load-env: under set -e a failing line stops the caller, as a plain source did" bash -c "[ $rc != 0 ] && ! grep -q reached '$T/out'"
run "$(L "$E/fails.env"); echo \"rc=\$? a=\$MADE_UP_A\""
check "  and without set -e the rest is loaded" is "rc=0 a=$V"
printf 'MADE_UP_A=abc %s\nMADE_UP_B=x$%s\n' "$V" unset_name >"$E/words.env"
run "set -u; $(L "$E/words.env"); true"
check "load-env: what the shell would say about a line's words is not shown" bash -c "! grep -q -e '$V' -e unset_name '$T/out'"
printf 'MADE_UP_A=from-path\n' >"$E/path/bare.env"
printf 'MADE_UP_A=from-cwd\n' >"$E/bare.env"
run "cd '$E'; PATH='$E/path':\$PATH; $(L bare.env); echo \"\$MADE_UP_A\""
check "load-env: a name with no slash is the file of this folder, never one on PATH" is "from-cwd"

[ "$fail" -eq 0 ] && echo "ygg-home.test.sh: all ok" || echo "ygg-home.test.sh: FAILURES"
exit "$fail"

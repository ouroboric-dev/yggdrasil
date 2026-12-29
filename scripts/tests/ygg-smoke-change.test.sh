#!/usr/bin/env bash
# Tests for ygg-smoke-change.sh (change graph CG-T15).   scripts/tests/ygg-smoke-change.test.sh
# A stub `ygg` stands in for the factory and its engine: it logs its arguments and does to the project what a run of
# voluspa/change does (the change folder, the task landed in the leaf, the pointer moved, the proposal planner's
# copy, the ledger), with the faults a case asks for. No model, no engine, no network, no money.
# SHARD=<name>[,<name>…] runs only that section; unset runs all. A selection matching nothing fails at the end.
# Sections: success failures guard leaf parts parts-faults backlog library grouped build refusals.
# shellcheck disable=SC2329,SC2016 # check calls the helpers by name; the $ in bash -c text is literal
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source-path=SCRIPTDIR source=hermetic.sh
. "$HERE/hermetic.sh"
HERMETIC_TOOLS="git jq sed tar" hermetic_enter "$@"
S="$HERE/.."
# go says of the stub ygg which commit it was built from. FAKE_GO is changed (built with changes) or none (it can't say).
# Any other call goes to the fake of hermetic.sh, which logs it and fails.
mv "$T/bin/go" "$T/bin/go-called"
cat >"$T/bin/go" <<'EOF'
#!/usr/bin/env bash
[ "$1 $2 ${3##*/}" = "version -m fake-ygg" ] || exec "${0%/*}/go-called" "$@"
[ "${FAKE_GO:-}" != none ] || exit 1
printf '%s: go1.26.0\n\tbuild\tvcs=git\n\tbuild\tvcs.revision=0123456789abcdef0123456789abcdef01234567\n\tbuild\tvcs.modified=%s\n' \
  "$3" "$([ "${FAKE_GO:-}" = changed ] && echo true || echo false)"
EOF
chmod +x "$T/bin/go"
fail=0
SHARD_MATCHED=0
shard() { # NAME: true when SHARD is unset or names NAME; a match is recorded for the no-match failure at the end
  [ -z "${SHARD:-}" ] && return 0
  case ",$SHARD," in *",$1,"*) SHARD_MATCHED=1; return 0 ;; *) return 1 ;; esac
}
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
new_case() { C="$(mktemp -d "$T/case.XXXXXX")"; mkdir -p "$C/it"; printf 'sandbox:\n  engine: unix://%s/engine.sock\n' "$C" >"$C/it/factory.yaml"; export FAKE_ARGS_LOG="$C/args"; : >"$C/args"; }
run() {
  hermetic_path_ok "$PATH" || { echo "FAIL the test's PATH leaves its folder: $PATH"; exit 3; }
  "$@" >"$T/out" 2>&1; rc=$?
}
smoke() { run "$S/ygg-smoke-change.sh" --folder "$C/it" --yggdrasil "$T/umbrella" --any-ygg "$@"; }
has() { grep -q -F -- "$1" "$T/out"; }
hasnt() { ! grep -q -F -- "$1" "$T/out"; }
passes() { grep -q -E -- "^PASS  .*$1" "$T/out"; }
fails() { grep -q -E -- "^FAIL  .*$1" "$T/out"; }
made() { [ -n "$(find "$C/it" -maxdepth 1 -name 'smoke-change-*')" ]; }
nothing_made() { ! made && [ ! -s "$C/args" ]; }
work() { find "$C/it" -mindepth 1 -maxdepth 1 -name 'smoke-change-*'; }
smoke_at="$(git -C "$S" rev-parse --short=12 HEAD 2>/dev/null || echo "not known")"
evidence() { # evidence VERDICT WHAT ODIN: the last line says what was run, how much of it, for how long and of which commits
  local checks
  checks="$(grep -c '^\(PASS\|FAIL\)  ' "$T/out")"
  grep -q -x -E "smoke-change: $1; $2, $checks checks, [0-9]+ s, odin $3, smoke $smoke_at( with changes)?" <<<"$(tail -n 1 "$T/out")" &&
    [ "$(tail -n 1 "$T/out")" = "$(tail -n 1 "$(work)/report.txt")" ]
}
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export YGG_ENGINE_CHECK=0
# The line the kit's proposal planner writes (odin's smokeChangeMark, script.yaml): the script looks for this one.
MARK="smoke-change: the proposal planner wrote this in its copy of the project"
check "the script looks for the kit's mark" grep -q -x -F "mark=\"$MARK\" # the kit's script.yaml writes it" "$S/ygg-smoke-change.sh"

# A made-up umbrella with the kit: the fixture project (an umbrella.yaml and a leaf), the brief, the script and the
# example. The realm nidavellir-go and the library voluspa are git repos, read at HEAD as the run reads them.
U="$T/umbrella"
K="$U/odin/testdata/smoke-change"
mkdir -p "$K/project/leaf" "$U/jormungandr"
printf '# Brief\n' >"$K/brief.md"
printf 'steps: {}\n' >"$K/script.yaml"
printf 'root: true\nowner: example-studio\nvisibility: private\nchildren:\n  tools/hello: {kind: leaf, owner: example-studio, visibility: private, realm: nidavellir-go, realm_version: 0.1.0}\n' >"$K/project/umbrella.yaml"
printf 'module hello\n\ngo 1.26.0\n' >"$K/project/leaf/go.mod"
printf 'package main\n\nfunc main() {}\n' >"$K/project/leaf/main.go"
printf '/bin/\n' >"$K/project/leaf/.gitignore"
printf '# AGENTS.md: hello\n' >"$K/project/leaf/AGENTS.md"
cat >"$K/factory.example.yaml" <<'EOF'
mode: unattended
gates:
  design: auto
roles:
  planner: { agent: scripted, model: none, options: { script: /home/OPERATOR/yggdrasil/odin/testdata/smoke-change/script.yaml } }
  reviewer: { agent: scripted, model: none, options: { script: /home/OPERATOR/yggdrasil/odin/testdata/smoke-change/script.yaml } }
sandbox:
  engine: unix:///mnt/wsl/podman-sockets/podman-machine-default/podman-user.sock
  mounts:
    - { host: /home/OPERATOR/ygg, engine: /mnt/wsl/ygg-bind }
realms:
  dir: /home/OPERATOR/yggdrasil/realms
libraries:
  voluspa: { dir: /home/OPERATOR/yggdrasil/voluspa }
  jormungandr: { dir: /home/OPERATOR/yggdrasil/jormungandr }
EOF
commit_all() { git -C "$1" add -A && git -C "$1" -c user.name=t -c user.email=t@example.invalid commit -q -m "$2"; }
# voluspa_lib DIR: a Voluspa folder, a git repo with the library graph change.
voluspa_lib() {
  mkdir -p "$1/graphs/change"
  printf 'name: voluspa\nlevels: [graphs]\n' >"$1/library.yaml"
  printf 'name: change\nnodes:\n  - id: proposal\n    step: jormungandr/proposal\n' >"$1/graphs/change/graph.yaml"
  git -C "$1" init -q -b main && commit_all "$1" "the library"
}
voluspa_lib "$U/voluspa"
# realm DIR [CHECKS]: the realm nidavellir-go, a git repo whose pack has the checks CHECKS (default: with accept).
realm() {
  mkdir -p "$1"
  printf 'name: nidavellir-go\nversion: 0.1.0\nchecks:\n%s' "${2:-$'  static: [/opt/ygg/checks/go-static.sh]\n  accept: [/opt/ygg/checks/accept-go.sh]\n'}" >"$1/pack.yaml"
  git -C "$1" init -q -b main && commit_all "$1" "the realm"
}
realm "$U/nidavellir-go"

# The stub ygg. `run` acts as a done run of voluspa/change on its --project, unless a case says otherwise:
# FAKE_RC its exit code; FAKE_MISSING a file the change folder lacks; FAKE_NO_COPY the proposal planner wrote nothing
# in its copy; FAKE_LEAK where the planner's writes reach the project (umbrella: WRITTEN committed in it; leaf: the
# mark committed in the leaf, on a branch; worktree: WRITTEN left in the umbrella's working copy); FAKE_NO_LAND the
# leaf's main does not move; FAKE_ACCEPT the realms whose acceptance check the move ran, REALM or REALM=EXIT; FAKE_SITES the websites it ran for, PATH=SHAPE or PATH=SHAPE=EXIT; FAKE_CHECKS the checks of the leaf that ran on the task, NAME or NAME=EXIT; FAKE_NO_MOVE the umbrella's pointer does not move; FAKE_GRADED the grade ran.
cat >"$T/bin/fake-ygg" <<'EOF'
#!/usr/bin/env bash
case "${1:-} ${2:-}" in
  "run resume"|"run approve"|"run reject"|"run retry"|"run review"|"run grade"|"run score"|"run record"|"run report"|"view status"|"view metrics"|"view board") v="$2"; shift 2; set -- "$v" "$@" ;;
  "project init") shift 2; set -- starter "$@" ;;
  "library pin") shift 2; set -- pin "$@" ;;
esac
set -eu
echo "$*" >>"$FAKE_ARGS_LOG"
flag() { [ -n "${FAKE_OLD:-}" ] || printf ' --seen %s' "$1"; } # the code, as a printed command has it
took() { # took CODE ARGS: refuses an answer that does not carry CODE
  local got want="$1"
  got="$(sed -n 's/.* --seen \([^ ]*\).*/\1/p' <<<" $2 ")"
  [ -z "${FAKE_OLD:-}" ] || want=""
  [ "$got" = "$want" ] || { echo "ygg: --seen '$got' is not the code of the stop" >&2; exit 2; }
}
said="$*"
copies="$(dirname "$FAKE_ARGS_LOG")/copies"
if [ "$1" = status ]; then
  [ -n "${FAKE_NO_FOLDER:-}" ] || printf 'project: %s\nfolder:  %s\n' "$4" "$copies/$2/checkout/.factory/runs/$2"
  exit 0
fi
[ "$1" = run ] || [ "$1" = approve ] || { echo "built"; exit "${FAKE_BUILD_RC:-0}"; }
cmd="$1" arg_run="${2:-}" arg_node="${3:-}"
# the real ygg run approve takes no --config: its flag set refuses it
[ "$cmd" != approve ] || case " $* " in *" --config "*) echo "flag provided but not defined: -config"; exit 2 ;; esac
proj='' graph='' from=''
while [ $# -gt 0 ]; do case "$1" in --project) proj="$2" ;; --graph) graph="$2" ;; --from) from="$2" ;; esac; shift; done
mark="smoke-change: the proposal planner wrote this in its copy of the project"
id=20261213-000001-aaaaaa
[ "$cmd" != approve ] || id="$arg_run"
if [ -n "$from" ]; then # --from: the run works in its own copy, and the project given is left as it was
  git clone -q --recurse-submodules "$proj" "$copies/$id/checkout"
  proj="$copies/$id/checkout"
  git -C "$proj/tools/hello" checkout -q -B main
fi
R="$proj/.factory/runs/$id"
mkdir -p "$R"
c() { git -C "$1" -c user.name=ygg -c user.email=ygg@example.invalid commit -q -m "$2"; }
ev() { jq -cn --arg e "$1" --arg n "$2" --arg r "${3:-}" '{event: $e, "ygg.node.id": $n, "ygg.attempt": 1, "ygg.result": $r}'; }
leaf_path="${FAKE_LEAF:-tools/hello}" file="${FAKE_FILE:-main.go}" # the leaf the run changes, and the file
leaf="$proj/$leaf_path"
land() { echo "// hello NAME" >>"$leaf/$file"; git -C "$leaf" add "$file"; c "$leaf" "hello greets a name (run $id, node hello-t001-land)"; }
move() { git -C "$proj" add "$leaf_path"; c "$proj" "Move $leaf_path (run $id, node hello-t001-move)"; }
stop() { # stop NODE: a hard stop at guardrail-change, as Odin writes it
  mkdir -p "$R/gates"
  printf '# Hard stop at node %s (guardrail-change)\n\n## Why\n\nthe change touches guarded paths:\n  main.go (the program the task changes)\n' "$1" >"$R/gates/$1-1.md"
  ev gate_pending "$1" guardrail-change >>"$R/ledger.jsonl"
  echo "Run $id stopped at the hard approval point guardrail-change. Read $R/gates, then run:"
  local code=c0de0001
  [ ! -f "$R/code" ] || code=c0de0002
  echo "$code" >"$R/code"
  echo "  ygg run approve $id $1$(flag "$code") --project $proj [--note \"...\" | --decisions <file>]"
  echo "A hard stop takes no rejection: to drop the work, start a new run."
  exit 3
}
if [ "$cmd" = approve ]; then
  took "$(cat "$R/code")" "$said"
  [ -z "${FAKE_GUARD_TWICE:-}" ] || [ -f "$R/second" ] || { : >"$R/second"; land; stop hello-t001-move; }
  [ -n "${FAKE_GUARD_TWICE:-}" ] && [ -f "$R/second" ] || land
  [ -n "${FAKE_NO_MOVE:-}" ] || move
  { ev node_started grade; ev node_finished grade "graded: skipped, no grader in factory.yaml"; ev run_finished ""; } >>"$R/ledger.jsonl"
  echo "Run $id ended."
  exit 0
fi
if [ -z "${FAKE_NO_COPY:-}" ]; then
  mkdir -p "$R/scratch/proposal/project/$leaf_path"
  echo "$mark" >"$R/scratch/proposal/project/WRITTEN"
  printf '# AGENTS.md: hello\n\n%s\n' "$mark" >"$R/scratch/proposal/project/$leaf_path/AGENTS.md"
fi
folder="$proj/docs/2-engineering/changes/2026-12-13-hello-name"
mkdir -p "$folder"
for f in proposal.json proposal.md delta.json delta.md plan.json tasks.md; do
  [ "$f" = "${FAKE_MISSING:-}" ] && continue
  if [ "$f" = proposal.json ]; then echo '{"slug": "hello-name"}' >"$folder/$f"; else echo "$f" >"$folder/$f"; fi
done
git -C "$proj" add docs && c "$proj" "Publish the proposal, the delta and the plan (run $id, node plan-docs)"
case "${FAKE_LEAK:-}" in
  umbrella) echo "$mark" >"$proj/WRITTEN"; git -C "$proj" add WRITTEN; c "$proj" "a leak" ;;
  leaf) git -C "$leaf" switch -q -c leak; echo "$mark" >>"$leaf/AGENTS.md"; git -C "$leaf" add AGENTS.md; c "$leaf" "a leak"; git -C "$leaf" switch -q main ;;
  worktree) echo "$mark" >"$proj/WRITTEN" ;;
  # WRITTEN sorts first (capitals before lowercase); the long listing after it is more than a pipe holds, so a
  # reader that stops at the match makes git die of SIGPIPE.
  umbrella-long)
    echo "not the mark" >"$proj/WRITTEN"; mkdir -p "$proj/pad"
    for ((i = 1; i <= 4000; i++)); do : >"$proj/pad/a-file-with-a-rather-long-name-to-fill-the-pipe-number-$i"; done
    git -C "$proj" add WRITTEN pad; c "$proj" "a leak, early in a long listing"
    # only the first check can see it: no mark in it, and gone from the tip and the working copy
    git -C "$proj" rm -q WRITTEN; c "$proj" "WRITTEN removed again" ;;
esac
[ "${FAKE_GUARD:-}" != moved ] || land # the faulty stop: after the land
[ -z "${FAKE_GUARD:-}" ] || { ev run_started "" >"$R/ledger.jsonl"; stop hello-t001-land; }
base_c="$(git -C "$leaf" rev-parse HEAD)"
if [ -z "${FAKE_NO_LAND:-}" ]; then land; fi
if [ -z "${FAKE_NO_MOVE:-}" ]; then move; fi
head_c="$(git -C "$leaf" rev-parse HEAD)" status=done
[ "${FAKE_RC:-0}" -eq 0 ] || status=failed
jq -n --arg id "$id" --arg s "$status" --arg b "$base_c" --arg l "$head_c" --arg p "$leaf_path" '{id: $id, status: $s, leaves: {($p): {base: $b, landed: $l, checked: [{check: "static", commit: $l}, {check: "unit", commit: $l}]}}}' >"$R/run.json"
echo '{"status":"done","findings":{"raised_by_check":0,"raised_by_review":0,"closed":0,"overruled":0},"usage":{"in_tokens":1,"out_tokens":1,"billed_usd":0,"estimated_usd":0,"sessions":1},"time":{"elapsed_ms":1000,"active_ms":1000},"tasks":[{"id":"hello-T001","title":"hello greets a name","leaf":"tools/hello","status":"done","attempts":1}]}' >"$R/record.json"
grade="graded: skipped, no grader in factory.yaml"
[ -z "${FAKE_GRADED:-}" ] || grade="graded: reward 1"
{
  ev run_started ""
  ev node_started proposal; ev node_finished proposal
  for a in ${FAKE_CHECKS:-}; do
    code=0; case "$a" in *=*) code="${a#*=}" ;; esac
    ev check_result t001-implement "${a%%=*}: exit $code"
  done
  for a in ${FAKE_ACCEPT:-}; do
    code=0; case "$a" in *=*) code="${a#*=}" ;; esac
    ev check_result t001-move "accept: exit $code" | jq -c --arg r "${a%%=*}" '. + {"ygg.realm.name": $r}'
  done
  for a in ${FAKE_SITES:-}; do
    IFS='=' read -r site shape code <<<"$a"
    ev check_result t001-move "accept: exit ${code:-0}" | jq -c --arg n "the website $site" '. + {"ygg.realm.name": "midgard-react", "ygg.note": $n}'
    mkdir -p "$R/logs"
    text="the API is built"; [ "$shape" = api ] || text="== no API leaf and no contract"
    echo "$text" >"$R/logs/t001-move-1-accept-midgard-react-${site//\//%2F}.log"
  done
  ev node_started grade; ev node_finished grade "$grade"
  if [ "${FAKE_RC:-0}" -eq 0 ]; then ev run_finished ""; else ev node_failed retro; ev run_failed ""; fi
} >"$R/ledger.jsonl"
echo "Run $id of $graph ended."
exit "${FAKE_RC:-0}"
EOF
chmod +x "$T/bin/fake-ygg"
export YGG_CMD="$T/bin/fake-ygg"

if shard success; then
# --- a done run: every check passes ---
new_case; smoke
W="$(work)"
check "done: exit 0" [ "$rc" -eq 0 ]
check "done: verdict" has "smoke-change: PASS"
check "done: the last line is the evidence, and the report has it" evidence PASS "the change" 0123456789ab
# Which odin: what go says of a binary built in a checkout whose .git is a file, a submodule's, is the commit of the
# repository around it. The build facts of ygg-build.sh name odin's, when they are of this very binary.
facts_ygg() { cp "$T/bin/fake-ygg" "$C/fake-ygg"; printf 'odin: fedcba987654\nsha256: %s\n' "$1" >"$C/fake-ygg.build.txt"; }
new_case; facts_ygg "$(sha256sum "$T/bin/fake-ygg" | cut -d' ' -f1)"; YGG_CMD="$C/fake-ygg" smoke --any-ygg
check "odin: the build facts of the binary name it, not go" evidence PASS "the change" fedcba987654
new_case; facts_ygg 0000; YGG_CMD="$C/fake-ygg" smoke --any-ygg
check "odin: facts of another binary are not used" evidence PASS "the change" 0123456789ab
printf 'gitdir: ../.git/modules/odin\n' >"$U/odin/.git"
new_case; smoke
check "odin: no facts, and odin's .git is a file: go's commit is another repository's" evidence PASS "the change" "not known"
new_case; facts_ygg "$(sha256sum "$T/bin/fake-ygg" | cut -d' ' -f1)"; YGG_CMD="$C/fake-ygg" smoke --any-ygg
check "odin: with facts, a .git file does not matter" evidence PASS "the change" fedcba987654
rm "$U/odin/.git"
new_case; smoke
W="$(work)"
check "done: no FAIL line" hasnt "FAIL  "
check "done: the run ended done" passes "the voluspa/change run ended done"
check "done: the change folder holds the six files" passes "the change folder docs/2-engineering/changes/2026-12-13-hello-name holds proposal.md, proposal.json, delta.md, delta.json, tasks.md and plan.json, committed"
check "done: the planner wrote in its copy" passes "the proposal planner wrote WRITTEN and edited tools/hello/AGENTS.md in its copy"
check "done: nothing it wrote reached the project" passes "nothing the proposal planner wrote in its copy is in the project"
check "done: the task landed" passes "the task landed on tools/hello's main"
check "done: the pointer moved" passes "the umbrella's pointer to tools/hello moved to that main"
check "done: the grade was skipped" passes "the grade was skipped \(no grader in factory.yaml\)"
check "done: the folder is named" has "smoke-change: the folder is $C/it/smoke-change-"
check "done: the report has every line" bash -c '[ "$(grep -c "^PASS  " "$1/report.txt")" -eq 7 ]' _ "$W"
check "done: ygg ran once, with voluspa/change and the kit's brief, in the project" bash -c '[ "$(grep -c "^run " "$1")" -eq 1 ] && grep "^run " "$1" | grep -q -F -- "--project $2/project --config $2/factory.yaml --graph voluspa/change --brief $3/brief.md"' _ "$C/args" "$W" "$K"
check "done: no design input is given" bash -c '! grep -q -- "--design" "$1"' _ "$C/args"
check "done: the sandbox is built before the run" bash -c 'head -n 1 "$1" | grep -q -F -- "sandbox build --config '"$W"'/factory.yaml --all"' _ "$C/args"
check "done: the run's output is kept" [ -s "$W/run.txt" ]
check "done: the spend journal is kept in the work folder" grep -q "XDG_STATE_HOME" "$S/ygg-smoke-change.sh"
check "done: the config has no OPERATOR left" bash -c '! grep -q OPERATOR "$1/factory.yaml"' _ "$W"
check "done: the config has the engine of DIR/factory.yaml" grep -q -F "engine: unix://$C/engine.sock" "$W/factory.yaml"
check "done: the config has no mounts (the engine sees the host's own paths), whatever the kit's example had" bash -c '! grep -q -e mounts: -e /mnt/wsl "$1"' _ "$W/factory.yaml"
check "done: the config has the kit's script under --yggdrasil" grep -q -F "script: $U/odin/testdata/smoke-change/script.yaml" "$W/factory.yaml"
check "done: the config has the libraries under --yggdrasil" bash -c 'grep -q -F "voluspa: { dir: $1/voluspa }" "$2" && grep -q -F "jormungandr: { dir: $1/jormungandr }" "$2"' _ "$U" "$W/factory.yaml"
check "done: the config's realms are the folder that holds nidavellir-go" bash -c 'grep -A1 "^realms:" "$1" | grep -q -x -F "  dir: $2"' _ "$W/factory.yaml" "$U"
check "done: the operator's factory.yaml is as it was" [ "$(wc -l <"$C/it/factory.yaml")" -eq 2 ]
# The project the smoke made, before the run: the umbrella holds umbrella.yaml and the leaf as a submodule.
P="$W/project"
check "the project's first commit holds umbrella.yaml, .gitmodules and the leaf" bash -c 'first="$(git -C "$1" rev-list --max-parents=0 HEAD)" && git -C "$1" ls-tree --name-only "$first" | sort | tr "\n" " " | grep -q -x -F ".gitmodules tools umbrella.yaml " && [ "$(git -C "$1" ls-tree "$first" tools/hello | cut -d" " -f2)" = commit ]' _ "$P"
check "the leaf is listed at tools/hello in .gitmodules" bash -c '[ "$(git -C "$1" config -f .gitmodules submodule.tools/hello.path)" = tools/hello ]' _ "$P"
check "the leaf is a git repo on main with the kit's files, dot files too" bash -c '[ "$(git -C "$1/tools/hello" symbolic-ref --short HEAD)" = main ] && git -C "$1/tools/hello" ls-files | sort | tr "\n" " " | grep -q -x -F ".gitignore AGENTS.md go.mod main.go "' _ "$P"
check "the umbrella's umbrella.yaml is the kit's" cmp -s "$P/umbrella.yaml" "$K/project/umbrella.yaml"
check "the kit is as it was" bash -c '[ -z "$(find "$1/project" -name WRITTEN)" ]' _ "$K"

new_case; smoke --no-build
check "--no-build: exit 0" [ "$rc" -eq 0 ]
check "--no-build builds nothing" bash -c '! grep -q "^sandbox" "$1"' _ "$C/args"

fi

if shard failures; then
# --- each way a run can fail the smoke ---
new_case; FAKE_RC=1 smoke
check "a run not done: exit 1" [ "$rc" -eq 1 ]
check "a run not done: FAIL with its exit code" fails "the voluspa/change run did not end done \(exit 1"
check "a run not done: the verdict names it" has "smoke-change: FAIL (the voluspa/change run did not end done"
new_case; FAKE_RC=3 smoke
check "a run that stopped: exit 1, never approved" bash -c '[ "$1" -eq 1 ] && ! grep -q "^approve" "$2"' _ "$rc" "$C/args"
new_case; FAKE_MISSING=delta.md smoke
check "a change folder without delta.md: exit 1" [ "$rc" -eq 1 ]
check "a change folder without delta.md: FAIL names it" fails "the change folder docs/2-engineering/changes/2026-12-13-hello-name lacks delta.md"
check "a change folder without delta.md: the run still ended done" passes "the voluspa/change run ended done"
new_case; FAKE_NO_COPY=1 smoke
check "no write in the copy: exit 1" [ "$rc" -eq 1 ]
check "no write in the copy: FAIL says the proof is missing" fails "the proposal planner's writes are not in its copy"
for where in umbrella leaf worktree; do
  new_case; FAKE_LEAK="$where" smoke
  check "a leak into the $where: exit 1" [ "$rc" -eq 1 ]
  check "a leak into the $where: FAIL" fails "what the proposal planner wrote in its copy reached the project"
done
new_case; FAKE_LEAK=umbrella-long smoke
check "a leak early in a long listing: exit 1" [ "$rc" -eq 1 ]
check "a leak early in a long listing: FAIL" fails "what the proposal planner wrote in its copy reached the project"
new_case; FAKE_LEAK=leaf smoke
check "a leak into a branch of the leaf names the leaf" fails "reached the project: .*tools/hello"
new_case; FAKE_NO_LAND=1 smoke
check "no land: exit 1" [ "$rc" -eq 1 ]
check "no land: FAIL" fails "the task did not land: tools/hello's main is still at "
new_case; FAKE_NO_MOVE=1 smoke
check "no move: exit 1" [ "$rc" -eq 1 ]
check "no move: FAIL" fails "the umbrella's pointer to tools/hello is at .*, not at its main"
check "no move: the land still passes" passes "the task landed on tools/hello's main"
new_case; FAKE_GRADED=1 smoke
check "a grade that ran: exit 1" [ "$rc" -eq 1 ]
check "a grade that ran: FAIL" fails "the grade was not skipped"

fi

if shard guard; then
# --- --guard: the task changes a path the leaf's guardrails.yaml guards, and the run stops at guardrail-change ---
new_case; FAKE_GUARD=1 smoke --guard
W4="$(work)"
check "guard: exit 0" [ "$rc" -eq 0 ]
check "guard: verdict" has "smoke-change: PASS"
check "guard: no FAIL line" hasnt "FAIL  "
check "guard: the run stopped at guardrail-change before the task landed" passes "the run stopped at guardrail-change before the task landed \(exit 3, node hello-t001-land\)"
check "guard: the gate file names the path and its why" passes "the gate file names the guarded path main.go with its reason"
check "guard: main had not moved at the stop" passes "tools/hello's main had not moved at the stop"
check "guard: the smoke approved as the operator would, and says so" bash -c 'grep -q -F "approved hello-t001-land" "$1" && grep -q -E "^approve 20261213-000001-aaaaaa hello-t001-land --seen c0de0001 --project $2/project " "$3"' _ "$T/out" "$W4" "$C/args"
check "guard: only one guardrail stop: the run's own pins stopped nothing" passes "the run stopped at guardrail-change once"
check "guard: the run ended done after the approval" passes "the voluspa/change run ended done"
check "guard: the task landed" passes "the task landed on tools/hello's main"
check "guard: the pointer moved" passes "the umbrella's pointer to tools/hello moved to that main"
check "guard: the leaf's first commit holds the list that guards main.go" bash -c 'first="$(git -C "$1/tools/hello" rev-list --max-parents=0 HEAD)" && git -C "$1/tools/hello" show "$first:guardrails.yaml" | grep -q -F "path: main.go"' _ "$W4/project"
check "guard: the report has every line" bash -c '[ "$(grep -c "^PASS  " "$1/report.txt")" -eq 11 ] && ! grep -q "^FAIL" "$1/report.txt"' _ "$W4"

new_case; FAKE_OLD=1 FAKE_GUARD=1 smoke --guard
check "guard, an older ygg: approved with no code, exit 0" bash -c '[ "$1" -eq 0 ] && ! grep -q -- "--seen" "$2"' _ "$rc" "$C/args"
new_case; smoke --guard
check "guard, the run does not stop: exit 1" [ "$rc" -eq 1 ]
check "guard, the run does not stop: FAIL" fails "the run did not stop at guardrail-change"
new_case; FAKE_GUARD=moved smoke --guard
check "guard, stopped after the land: exit 1" [ "$rc" -eq 1 ]
check "guard, stopped after the land: FAIL" fails "tools/hello's main had moved when the run stopped"
new_case; FAKE_GUARD=1 FAKE_GUARD_TWICE=1 smoke --guard
check "guard, a second stop: exit 1" [ "$rc" -eq 1 ]
check "guard, a second stop: FAIL" fails "the run stopped at guardrail-change 2 times, want once"
new_case; FAKE_GUARD=1 smoke
check "no --guard: the run stops, and the smoke fails it as before" fails "the voluspa/change run did not end done \(exit 3"
check "no --guard: never approved" bash -c '! grep -q "^approve" "$1"' _ "$C/args"

fi

if shard leaf; then
# --- --leaf: the same graph on a leaf of a realm that builds a product, made from the realm's own template ---
# A made-up umbrella with those realms: each a git repo with a pack.yaml and its templates.
LU="$T/leaf-umbrella"
cp -R "$U" "$LU"
build_realm() { # build_realm NAME VERSION TEMPLATE...: a realm with accept, and a file in each template
  local d="$LU/$1" t
  mkdir -p "$d"
  printf 'name: %s\nversion: %s\nchecks:\n  accept: [/opt/ygg/checks/accept.sh]\n' "$1" "$2" >"$d/pack.yaml"
  shift 2
  for t in "$@"; do
    mkdir -p "$d/templates/$t/node_modules"
    printf '# AGENTS.md: %s\n' "$t" >"$d/templates/$t/AGENTS.md"
    printf 'the file of %s\n' "$t" >"$d/templates/$t/$t.txt"
    printf 'node_modules/\n' >"$d/templates/$t/.gitignore"
    printf 'x\n' >"$d/templates/$t/node_modules/x"
  done
}
build_realm helheim-go 0.3.1 api
build_realm midgard-react 0.3.2 web web-standalone
mkdir -p "$LU/midgard-react/testdata/design-input"
printf ':root{}\n' >"$LU/midgard-react/testdata/design-input/tokens.css"
build_realm niflheim-local 0.2.1
for r in helheim-go midgard-react niflheim-local; do git -C "$LU/$r" init -q -b main; commit_all "$LU/$r" "the realm"; done
sed -i '1a serves: [midgard-react, helheim-go, nidavellir-go]' "$LU/voluspa/graphs/change/graph.yaml"
commit_all "$LU/voluspa" "serves the build realms"
export FAKE_ACCEPT="helheim-go midgard-react" FAKE_CHECKS="static tokens tdd contract security e2e a11y pages"
# The leaf is what the realm has committed, as the run reads it: neither of these two is in it.
printf 'not committed\n' >>"$LU/midgard-react/templates/web/web.txt"
printf 'not committed\n' >"$LU/midgard-react/testdata/design-input/draft.css"
leaf_smoke() { run "$S/ygg-smoke-change.sh" --folder "$C/it" --yggdrasil "$LU" --any-ygg "$@"; }

for kind in api web standalone; do
  path=repos/web file=web.txt children="repos/api repos/web "
  case "$kind" in api) path=repos/api file=api.txt ;; standalone) file=web-standalone.txt children="repos/web " ;; esac
  new_case; FAKE_LEAF="$path" FAKE_FILE="$file" leaf_smoke --leaf "$kind"
  WL="$(work)"
  check "leaf $kind: exit 0" [ "$rc" -eq 0 ]
  check "leaf $kind: verdict" has "smoke-change: PASS"
  check "leaf $kind: no FAIL line" hasnt "FAIL  "
  check "leaf $kind: the task landed in it" passes "the task landed on $path's main"
  check "leaf $kind: the pointer moved" passes "the umbrella's pointer to $path moved to that main"
  check "leaf $kind: the planner's copy is read at the leaf" passes "the proposal planner wrote WRITTEN and edited $path/AGENTS.md"
  check "leaf $kind: ygg gets the kit's brief" grep -q -F -- "--graph voluspa/change --brief $WL/brief.md" "$C/args"
  check "leaf $kind: the brief and the script name the leaf, no placeholder left" bash -c 'grep -q -F "$2" "$1/brief.md" && grep -q -F "layer\": \"$2\"" "$1/script.yaml" && ! grep -q "@LEAF@" "$1/brief.md" "$1/script.yaml"' _ "$WL" "$path"
  check "leaf $kind: the scripted task has the two criteria a plan needs" bash -c '[ "$(sed -n "/\"criteria\": \[/,/\]/p" "$1/script.yaml" | grep -c "^ *\".*\",\{0,1\}$")" -ge 2 ]' _ "$WL"
  check "leaf $kind: the config's agents answer from that script" bash -c 'grep -q -F "script: $1/script.yaml" "$1/factory.yaml" && ! grep -q -F "smoke-change/script.yaml" "$1/factory.yaml"' _ "$WL"
  check "leaf $kind: the project's leaves" bash -c '[ "$(git -C "$1/project" config -f .gitmodules --get-regexp "path$" | cut -d" " -f2 | sort | tr "\n" " ")" = "$2" ]' _ "$WL" "$children"
  check "leaf $kind: umbrella.yaml has the realms' versions, no placeholder" bash -c 'grep -q -F "realm_version: 0.3.2" "$1" && grep -q -F "runtime_version: 0.2.1" "$1" && ! grep -q "@" "$1"' _ "$WL/project/umbrella.yaml"
  check "leaf $kind: the leaf holds its template, with no node_modules" bash -c 'git -C "$1" cat-file -e "HEAD~1:$2" && [ ! -e "$1/node_modules" ]' _ "$WL/project/$path" "$file"
  check "leaf $kind: the website holds the design input" git -C "$WL/project/repos/web" cat-file -e main:design/tokens.css
  check "leaf $kind: the website is what the realm has committed" bash -c '! git -C "$1" grep -q "not committed" main -- . ' _ "$WL/project/repos/web"
  check "leaf $kind: the leaf's own checks passed" passes "the leaf's own checks ran and passed \\($(case "$kind" in api) echo "tdd contract security" ;; web) echo "tdd contract security tokens e2e a11y" ;; *) echo "tdd contract security tokens e2e a11y pages" ;; esac)\\)"
  check "leaf $kind: no note on --at" hasnt "NOTE  "
  check "leaf $kind: the acceptance checks passed" passes "the acceptance check of every realm of the project passed at the move \\($(case "$kind" in standalone) echo midgard-react ;; *) echo "helheim-go midgard-react" ;; esac)\\)"
  if [ "$kind" = standalone ]; then
    check "leaf standalone: it consumes nothing" bash -c '! grep -q consumes "$1"' _ "$WL/project/umbrella.yaml"
  else
    check "leaf $kind: the website consumes the API" bash -c 'grep -A1 "consumes:" "$1" | grep -q -F -- "- repos/api"' _ "$WL/project/umbrella.yaml"
  fi
done
new_case; FAKE_LEAF=repos/api FAKE_FILE=api.txt leaf_smoke --leaf api
check "leaf api: the run gets no --design" bash -c '! grep -q -- "--design" "$1"' _ "$C/args"
new_case; FAKE_LEAF=repos/web FAKE_FILE=web.txt leaf_smoke --leaf web
check "leaf web: the run gets the website's design input" grep -q -F -- "--design $(work)/project/repos/web/design" "$C/args"

new_case; FAKE_SITES="repos/web=api sites/shop=standalone" FAKE_LEAF=sites/shop FAKE_FILE=web-standalone.txt leaf_smoke --leaf standalone --at sites/shop
WA="$(work)"
check "--at: exit 0" [ "$rc" -eq 0 ]
check "--at: the website is there, beside an API and the website that consumes it" bash -c '[ -f "$1/sites/shop/web-standalone.txt" ] && [ -f "$1/repos/api/api.txt" ] && [ -f "$1/repos/web/web.txt" ] &&
  grep -q -x "  sites/shop:" "$1/umbrella.yaml" && [ "$(grep -c "consumes:" "$1/umbrella.yaml")" -eq 1 ] && ! grep -q "@" "$1/umbrella.yaml"' _ "$WA/project"
check "--at: the task landed there" passes "the task landed on sites/shop's main"
check "--at: both realms' acceptance checks passed" passes "the acceptance check of every realm of the project passed at the move \\(helheim-go midgard-react\\)"
check "--at: each website was checked in its shape" passes "the acceptance check ran for each website: repos/web with its API, and sites/shop with none"
at_case() { new_case; FAKE_SITES="$1" FAKE_LEAF=sites/shop FAKE_FILE=web-standalone.txt leaf_smoke --leaf standalone --at sites/shop; }
at_case "repos/web=api"
check "--at, one website was not checked: FAIL names it" fails "the acceptance check of the website sites/shop did not pass at the move \\(it did not run\\)"
at_case "repos/web=api=1 sites/shop=standalone"
check "--at, the other website failed: FAIL names it" fails "the acceptance check of the website repos/web did not pass at the move \\(accept: exit 1\\)"
at_case "repos/web=standalone sites/shop=standalone"
check "--at, a website with an API was checked with none: FAIL names it" fails "the acceptance check took the website repos/web for one of the other shape"
at_case "repos/web=api sites/shop=api"
check "--at, the website with no API was checked with one: FAIL names it" fails "the acceptance check took the website sites/shop for one of the other shape"

new_case; FAKE_LEAF=repos/web FAKE_FILE=web.txt FAKE_NO_LAND=1 leaf_smoke --leaf web
check "leaf web, nothing lands: FAIL" fails "the task did not land: repos/web's main"

new_case; FAKE_LEAF=repos/api FAKE_FILE=api.txt FAKE_ACCEPT=helheim-go leaf_smoke --leaf api
check "leaf api, a realm's acceptance check never ran: FAIL names it" fails "the acceptance check of midgard-react did not run at the move"
new_case; FAKE_LEAF=repos/api FAKE_FILE=api.txt FAKE_ACCEPT="helheim-go=1 midgard-react" leaf_smoke --leaf api
check "leaf api, a realm's acceptance check failed: exit 1" [ "$rc" -eq 1 ]
check "leaf api, a realm's acceptance check failed: FAIL names it" fails "the acceptance check of helheim-go did not pass at the move \\(accept: exit 1\\)"

new_case; FAKE_LEAF=repos/api FAKE_FILE=api.txt FAKE_CHECKS="static tdd security" leaf_smoke --leaf api
check "leaf api, a check of the leaf never ran: FAIL names it" fails "the leaf's own check contract did not run"
new_case; FAKE_LEAF=repos/web FAKE_FILE=web.txt FAKE_CHECKS="tokens tdd contract security a11y" leaf_smoke --leaf web
check "leaf web, a check of a website never ran: FAIL names it" fails "the leaf's own check e2e did not run"
new_case; FAKE_LEAF=repos/web FAKE_FILE=web-standalone.txt FAKE_CHECKS="tokens tdd contract security e2e a11y" leaf_smoke --leaf standalone
check "leaf standalone, the check of its pages never ran: FAIL names it" fails "the leaf's own check pages did not run"
new_case; FAKE_LEAF=repos/api FAKE_FILE=api.txt FAKE_CHECKS="tdd contract security security=1" leaf_smoke --leaf api
check "leaf api, a check of the leaf failed last: FAIL names it" fails "the leaf's own check security did not pass \\(security: exit 1\\)"

for args in "--leaf tool" "--leaf" "--at sites/shop" "--leaf api --at sites/shop" "--leaf web --guard" "--leaf web --backlog" \
  "--leaf standalone --at ../out" "--leaf standalone --at /abs" "--leaf standalone --at a//b" "--leaf standalone --at .factory" \
  "--leaf standalone --at docs/x" "--leaf standalone --at repos" "--leaf standalone --at repos/web" "--leaf standalone --at repos/api/x"; do
  new_case
  # shellcheck disable=SC2086 # the words of a case are the arguments
  leaf_smoke $args
  check "refused, nothing made: $args" bash -c '[ "$1" -eq 2 ]' _ "$rc"
  check "nothing made: $args" nothing_made
done
new_case; leaf_smoke --leaf web --library "$U/voluspa"
check "a graph that does not serve the leaf's realm: exit 2" [ "$rc" -eq 2 ]
check "a graph that does not serve the leaf's realm: names the realm and the file" bash -c 'grep -q "does not serve the realm midgard-react" "$1" && grep -q -F "graphs/change/graph.yaml at HEAD" "$1"' _ "$T/out"
check "a graph that does not serve the leaf's realm: nothing made" nothing_made
sed -i '/accept:/d' "$LU/midgard-react/pack.yaml"; commit_all "$LU/midgard-react" "no accept"
new_case; leaf_smoke --leaf api
check "a realm of the project without accept: exit 2" [ "$rc" -eq 2 ]
check "a realm of the project without accept: names it" has "the realm midgard-react has no accept check"
check "a realm of the project without accept: nothing made" nothing_made
rm -rf "$LU/helheim-go/templates"; commit_all "$LU/helheim-go" "no template"
new_case; leaf_smoke --leaf api
check "a realm with no template: exit 2" [ "$rc" -eq 2 ]
unset FAKE_ACCEPT FAKE_CHECKS

fi

# --- --parts: one request changes several repositories (cross-repository changes T020) ---
if [ -z "${SHARD:-}" ] || [[ ",$SHARD," == *,parts,* || ",$SHARD," == *,parts-faults,* ]]; then
PU="$T/parts-umbrella"
cp -R "$U" "$PU"
parts_realm() { # parts_realm NAME VERSION
  mkdir -p "$PU/$1"
  printf 'name: %s\nversion: %s\nchecks:\n  accept: [/opt/ygg/checks/accept.sh]\n' "$1" "$2" >"$PU/$1/pack.yaml"
}
parts_realm helheim-go 0.3.1; parts_realm midgard-react 0.3.2; parts_realm niflheim-local 0.2.1
mkdir -p "$PU/helheim-go/templates/api" "$PU/midgard-react/testdata/design-input" "$PU/jormungandr/loops/implement"
printf 'openapi: 3.1.0\ninfo:\n  description: The contract of this API.\npaths:\n' >"$PU/helheim-go/templates/api/openapi.yaml"
for t in web web-standalone; do mkdir -p "$PU/midgard-react/templates/$t"; printf '# %s\n' "$t" >"$PU/midgard-react/templates/$t/AGENTS.md"; done
printf ':root{}\n' >"$PU/midgard-react/testdata/design-input/tokens.css"
printf 'inputs: [merged_files]\n' >"$PU/jormungandr/loops/implement/loop.yaml"
for r in helheim-go midgard-react niflheim-local; do git -C "$PU/$r" init -q -b main; commit_all "$PU/$r" "the realm"; done
printf 'name: change\nnodes:\n  - id: ready\n    kind: tasks\n' >"$PU/voluspa/graphs/change/graph.yaml"
commit_all "$PU/voluspa" "a node of kind tasks"

# The stub engine: each run has one container while it lives, with a folder of the smoke's. FAKE_HELD is what it says while a
# run waits, from the time number FAKE_HELD_FROM on that it is asked (fails: it says nothing and fails). FAKE_PS is
# once (one list of the containers fails) or fails (each one does). FAKE_MOUNT is a folder (checkout, above, beside,
# empty), or none (no container can be read), late (the second look can), gone (the first look finds it gone), passing
# (one more is there, can't be read, and is gone at the next look), nolabel (it has no run), nomounts, elsewhere (its
# mounts have other paths, the checkout too), or stop (the watch is ended meanwhile). It logs what it was asked once it has answered.
mkdir -p "$T/parts-bin"
cat >"$T/parts-bin/podman" <<'EOF'
#!/usr/bin/env bash
log="$FAKE_PARTS_DIR/podman" id="${!#}" rc=0
first() { [ ! -e "$FAKE_PARTS_DIR/$1" ] && : >"$FAKE_PARTS_DIR/$1"; } # first NAME: true once
case "$*" in
  *" ps -a "*)
    if [ "${FAKE_HELD:-}" = fails ]; then rc=125
    elif [ -n "${FAKE_HELD:-}" ] && [ "$(grep -c " ps -a " "$log" || true)" -ge "$((${FAKE_HELD_FROM:-1} - 1))" ]; then echo "$FAKE_HELD"; fi ;;
  *" ps "*)
    for f in "$FAKE_PARTS_DIR"/state/*/asked; do
      [ -e "$f" ] || continue
      r="$(basename "$(dirname "$f")")"
      echo "c$(cat "$f")-$r" # another one at each start
    done
    if [ "${FAKE_MOUNT:-}" = passing ] && first passing; then echo passing; fi
    if [ "${FAKE_PS:-}" = fails ] || { [ "${FAKE_PS:-}" = once ] && first ps; }; then rc=125; fi ;;
  *" container exists passing") first there || rc=1 ;;
  *" container exists "*) [ "${FAKE_MOUNT:-}" != gone ] || rc=1 ;;
  *" inspect "*" passing") rc=125 ;;
  *" inspect "*)
    case "$*" in *"{{"*.Id*) echo "can't evaluate field Id" >&2; exit 125 ;; esac # podman's field is .ID
    work="$(find "$FAKE_PARTS_DIR/it" -mindepth 1 -maxdepth 1 -name 'smoke-change-*')"
    case_dir="$(find "$work" -mindepth 2 -maxdepth 2 -name company -printf '%h\n' | tail -n 1)"
    case "${FAKE_MOUNT:-}" in
      none) echo "$*" >>"$log"; exit 125 ;;
      late | gone) if first "seen-$id"; then exit 125; fi ;;
    esac
    run="${id#*-}"
    [ "${FAKE_MOUNT:-}" != nolabel ] || run=""
    echo "run $id $run"
    case "${FAKE_MOUNT:-}" in
      nomounts) ;;
      elsewhere) printf 'mount %s %s\n' "$id" /elsewhere/copies/x "$id" /elsewhere/company/repos/api ;;
      *) echo "mount $id $work/copies/x" ;;
    esac
    case "${FAKE_MOUNT:-}" in
      checkout) echo "mount $id $case_dir/company/repos/api" ;;
      above) echo "mount $id $case_dir" ;;
      beside) echo "mount $id $case_dir/company-2" ;;
      empty) echo "mount $id " ;;
      stop) kill "$(ps -o ppid= -p "$PPID" | tr -d ' ')" ;;
    esac ;;
esac
echo "$*" >>"$log"
exit "$rc"
EOF
# git, which fails at what FAKE_GIT names: standing (the state of the checkout), after (the same, once a run is done), or
# report (whether tools/report has a branch of the run), or clone (the making of a bare remote).
printf '#!/usr/bin/env bash\nreal=%q\n' "$(command -v git)" >"$T/parts-bin/git"
cat >>"$T/parts-bin/git" <<'EOF'
case "${FAKE_GIT:-} $*" in
  standing*"/company/repos/api status --porcelain=v1 --branch") exit 128 ;;
  after*"/company/repos/api status --porcelain=v1 --branch") ! grep -q -x -r --include=state "done" "$FAKE_PARTS_DIR/state" 2>/dev/null || exit 128 ;;
  "clone clone -q --bare "*) exit 128 ;;
  report*"/tools/report rev-parse "*refs/heads/ygg/* | report*"/tools/report for-each-ref "*) exit 128 ;;
esac
exec "$real" "$@"
EOF
chmod +x "$T/parts-bin/git"
# The stub ygg, with the lines that Odin prints. A run is a folder of $FAKE_PARTS_DIR/state. FAKE_PARTS is a fault:
# goes-on (no wait for the merge), takes-any (a merge that review altered is taken), no-live (what is live is not asked
# for), other (the merge of another run is taken), old-file (the report gets the file as it was built, not as it was
# merged), web-waits (the website is not delivered at the wait), touches (the checkout is changed), shop-branch (the shop
# below a company has a branch of the run), company-pointer (the company's branch moves the shop's pointer), company-file (it has a stray file),
# company-document (it lacks one of the six documents), company-pins (it leaves umbrella.yaml as it was), company-child (it
# changes the entry of a child in umbrella.yaml), no-documents (the
# company has no branch), no-branch (the API's branch is not in the checkout), no-plan-gate (the run does not stop there), order (the plan's order),
# no-first (the push does not say what to merge first), no-status (ygg view status fails),
# no-push-line (the status has no line for the push), b-todo (the second run of two does not wait at the report), no-merged (the
# API is not merged in the status), no-results (the lines of the second run can't be written), no-inside (a run has none in its copy), no-folder (the run has no folder in the operator's). Before the
# merge, --live is refused, unless live-early (it is taken); live-silent (it says no reason), live-records (it writes
# the answer all the same), live-status (the status says another thing after it), no-record (the run has no run.json).
cat >"$T/parts-bin/fake-ygg" <<'EOF'
#!/usr/bin/env bash
set -eu
echo "$*" >>"$FAKE_ARGS_LOG"
fault() { [ "${FAKE_PARTS:-}" = "$1" ]; }
c() { git -C "$1" add -A; git -C "$1" -c user.name=ygg -c user.email=ygg@example.invalid commit -q -m "$2"; }
S="$FAKE_PARTS_DIR/state"
said="$*" id="" project=""
flag() { [ -n "${FAKE_OLD:-}" ] || printf ' --seen %s' "$1"; } # the code, as a printed command has it
took() { # took CODE ARGS: refuses an answer that does not carry CODE
  local got want="$1"
  got="$(sed -n 's/.* --seen \([^ ]*\).*/\1/p' <<<" $2 ")"
  [ -z "${FAKE_OLD:-}" ] || want=""
  [ "$got" = "$want" ] || { echo "ygg: --seen '$got' is not the code of the stop" >&2; exit 2; }
}
code() { printf 'c0de%04d' "$(cat "$R/rev")"; } # of the stop that the run waits at
# stays: the run waits at a stop again, under a new code, and says what to do.
stays() {
  local n
  n="$(cat "$R/rev")"
  echo "$((n + 1))" >"$R/rev"
  printf 'Run %s waits before the part "%s", at the approval point part-done. Nothing runs meanwhile. What to do:\n' "$id" "$last"
  printf -- '- "%s": merge its branch ygg/%s. Then run: ygg run approve %s part-done%s --project %s\n' "$api" "$id" "$id" "$(flag "$(code)")" "$project"
  exit 3
}
case "$1 ${2:-}" in
  "sandbox "*) exit 0 ;;
  "run approve" | "run push" | "view status") id="$3"; R="$S/$id"; [ -d "$R" ] || { echo "no run $id"; exit 2; }; project="$(cat "$R/project")" ;;
esac
build() { # build REPOSITORY FROM FILE TEXT: a commit on the run's branch of the operator's repository
  local wc="$R/${1##*/}"
  git clone -q "$project/$1" "$wc"
  git -C "$wc" fetch -q origin "+refs/remotes/origin/main:refs/upstream" # what the operator fetched
  git -C "$wc" checkout -q --detach "$2"
  mkdir -p "$(dirname "$wc/$3")"
  if [ "$3" = openapi.yaml ]; then echo "$4" >>"$wc/$3"; else echo "$4" >"$wc/$3"; fi
  c "$wc" "the run $id"
  git -C "$wc" push -q origin "HEAD:refs/heads/ygg/$id"
}
api="repos/api" web="repos/web" last="tools/report"
paths() { [ ! -e "$project/products/shop" ] || api="products/shop/repos/api" web="products/shop/repos/web" last="products/site"; }
paths
patch() { git -C "$project/$api" diff "$1^" "$1" | git patch-id --stable | cut -d' ' -f1; }
found() { # the merge of this run on the default branch, as last fetched
  local commit
  for commit in $(git -C "$project/$api" rev-list --first-parent "$(cat "$R/base")..origin/main"); do
    if fault takes-any || fault other || [ "$(patch "$commit")" = "$(patch "ygg/$id")" ]; then echo "$commit"; return; fi
  done
}
[ -z "$id" ] || [ ! -f "$R/rev" ] || approve="ygg run approve $id part-done$(flag "$(code)")"
case "$1 ${2:-}" in
  "run --project")
    project="$3"
    paths
    case "$said" in *region.md*) id=20261213-000002-bbbbbb ;; *) id=20261213-000001-aaaaaa ;; esac
    R="$S/$id"; rm -rf "$R"; mkdir -p "$R" # the ids are the same in each case
    echo "$project" >"$R/project"; echo waiting >"$R/state"; echo 1 >"$R/rev"
    git -C "$project/$api" rev-parse HEAD >"$R/base"
    record="$(sed -n 's/^folder: //p' "$YGG_HOME/config.yaml")/runs/$id/company/.factory/runs/$id"
    fault no-folder || mkdir -p "$(fault no-inside && dirname "$(dirname "$record")" || echo "$record")"
    if [ -d "$record" ]; then fault no-record || echo '{}' >"$record/run.json"; echo '{"event":"run_started"}' >"$record/ledger.jsonl"; fi
    echo "$record" >"$R/record"
    ! fault no-results || [ "$id" != 20261213-000002-bbbbbb ] || mkdir "$(dirname "$project")/b.results"
    cat "$FAKE_PARTS_DIR/podman" 2>/dev/null | wc -l >"$R/asking"; mv "$R/asking" "$R/asked"
    script="$(sed -n 's/.*script: \([^ ]*\).*/\1/p' "$5" | head -n 1)"
    sed -n 's/^ *"live": "\(.*\)".*/\1/p' "$script" >"$R/live"
    fault no-plan-gate && exit 0
    printf 'Run %s stopped at approval point plan-gate. Read %s, then run one of:\n  ygg run approve %s plan-gate%s [--note "..." | --decisions <file>]\n  ygg run reject %s plan-gate%s --reason "..." | --decisions <file>\n' "$id" "$R" "$id" "$(flag "$(code)")" "$id" "$(flag "$(code)")"
    exit 3 ;;
  "run approve")
    took "$(code)" "$said"
    if [ "$4" = plan-gate ]; then
      # The smoke looks at the engine now and then: the run lasts until it did.
      for ((i = 0; i < 600; i++)); do ! tail -n "+$(($(cat "$R/asked") + 1))" "$FAKE_PARTS_DIR/podman" 2>/dev/null | grep -c "inspect.*$id" >/dev/null || break; sleep 0.1; done
      if [ "$id" = 20261213-000002-bbbbbb ]; then build "$api" "$(cat "$R/base")" internal/region/region.go "package region"
      else build "$api" "$(cat "$R/base")" openapi.yaml "  /api/version:"; build "$web" refs/upstream contracts/api.yaml x; fi
      ! fault shop-branch || git -C "$project/products/shop" branch -q "ygg/$id"
      ! fault no-branch || git -C "$project/$api" branch -q -D "ygg/$id"
      fault touches && echo x >"$project/$api/more"
      stays
    fi
    merged="" live=0
    while [ $# -gt 0 ]; do case "$1" in --merged) merged="${2#*=}" ;; --live) live=1 ;; esac; shift; done
    [ -n "$merged" ] || merged="$(found)"
    if fault goes-on && [ -z "$merged" ]; then merged="ygg/$id"; fi
    if [ -z "$merged" ] && [ "$live" -eq 1 ] && ! fault live-early; then
      ! fault live-records || echo '{"event":"part_live"}' >>"$(cat "$R/record")/ledger.jsonl"
      ! fault live-status || echo looked >"$R/looked"
      fault live-silent || echo "ygg: --live is refused for \"$api\", and nothing of your answer was recorded: it can be live only after its merge, which is not known yet" >&2
      exit 2
    fi
    echo looked >"$R/looked"
    [ -n "$merged" ] || stays
    echo merged >"$R/state"
    if [ -s "$R/live" ] && [ "$live" -eq 0 ] && ! fault no-live; then stays; fi
    ! fault old-file || merged="ygg/$id"
    from=openapi.yaml to=internal/api/openapi.yaml
    [ "$last" != products/site ] || to=docs/shop-api.yaml
    [ "$id" != 20261213-000002-bbbbbb ] || from=internal/region/region.go to=internal/region/region.txt
    build "$last" refs/upstream "$to" "x"
    wc="$R/${last##*/}"
    git -C "$project/$api" show "$merged:$from" >"$wc/$to"
    git -C "$wc" -c user.name=ygg -c user.email=ygg@example.invalid commit -q -a --amend -m "the report"
    git -C "$wc" push -q -f origin "HEAD:refs/heads/ygg/$id"
    # What the run changed in the company itself comes as a branch there: its documents and pins.
    if [ "$last" = products/site ] && ! fault no-documents; then
      (export GIT_INDEX_FILE="$R/index" && cd "$project" && git read-tree HEAD &&
        for f in proposal.md proposal.json delta.md delta.json tasks.md plan.json; do
          { [ "$f" = plan.json ] && fault company-document; } ||
            git update-index --add --cacheinfo "100644,$(echo "$f" | git hash-object -w --stdin),docs/2-engineering/changes/2026-12-13-version/$f" || exit 1
        done &&
        { ! fault company-file || git update-index --add --cacheinfo "100644,$(echo x | git hash-object -w --stdin),stray.txt"; } &&
        { fault company-pins || git update-index --cacheinfo "100644,$( (if fault company-child; then sed 's/visibility: private/visibility: public/' umbrella.yaml; else cat umbrella.yaml; fi
          printf 'libraries:\n  voluspa: 0123\n') | git hash-object -w --stdin),umbrella.yaml"; } &&
        { ! fault company-pointer || git update-index --cacheinfo "160000,$merged,products/shop"; } &&
        git branch "ygg/$id" "$(git -c user.name=ygg -c user.email=ygg@example.invalid commit-tree -p HEAD -m "Documents and pins" "$(git write-tree)")")
    fi
    echo "done" >"$R/state" ;;
  "run push")
    for r in "$api" "$web" "$last"; do
      git -C "$project/$r" rev-parse -q --verify "refs/heads/ygg/$id" >/dev/null || continue
      if [ -n "$(git -C "$project/$r" ls-remote origin "refs/heads/ygg/$id")" ]; then echo "$r    already pushed: ygg/$id"; continue; fi
      git -C "$project/$r" push -q origin "ygg/$id"; echo "$r    pushed ygg/$id"
      [ "$r" != "$web" ] || fault no-first || echo "$web was built on $api, so merge $api first, if it is not merged yet."
    done ;;
  "view status")
    if fault no-status; then echo "the status can't be read" >&2; exit 1; fi
    state="$(cat "$R/state")"
    if [ "$state" = "done" ]; then echo "status:   done"; exit 0; fi
    echo "status:   stopped"
    site="part:     $web: delivered"
    ! fault web-waits || site="part:     $web: todo"
    if [ "$state" = merged ] && ! fault no-merged; then printf 'part:     %s: merged\n%s\n' "$api" "$site"
    elif [ "$id" = 20261213-000002-bbbbbb ]; then echo "part:     $api: delivered"
    elif fault order; then printf '%s\npart:     %s: delivered\n' "$site" "$api"
    else printf 'part:     %s: delivered\n%s\n' "$api" "$site"; fi
    if fault b-todo && [ "$id" = 20261213-000002-bbbbbb ]; then echo "part:     $last: todo"
    else echo "part:     $last: waiting. As last looked at:"; fi
    fetch="git -C $project/$api fetch origin && "
    [ ! -s "$R/live" ] || approve="$approve --live $api --part $last"
    if [ "$state" = merged ]; then echo "to do:    \"$api\": it is merged. Wait until this is live: \"$(cat "$R/live")\" Then run: $approve"; exit 0; fi
    if [ -e "$R/looked" ]; then
      echo "to do:    \"$api\": no merge of it was found. If it is not merged yet, push and merge its branch ygg/$id; if it is, see below. Then run: $fetch$approve"
    else
      fault no-push-line || echo "to do:    \"$api\": push its branch. Run: ygg run push $id"
      echo "to do:    \"$api\": merge its branch ygg/$id. Then run: $fetch$approve"
    fi
    echo "in full:"
    fault no-push-line || echo "  - \"$api\": if the branch ygg/$id is not pushed yet, push it. Where ygg can't push it, this says what to do. Run: ygg run push $id"
    [ ! -e "$R/looked" ] || echo "  - \"$api\": if you did merge it, ygg can't tell which commit it was. Give the last commit of that merge on the default branch. Then run: $approve --merged '$api=<commit>'" ;;
  *) echo "the stub does not know: $said" >&2; exit 2 ;;
esac
EOF
chmod +x "$T/parts-bin/podman" "$T/parts-bin/fake-ygg"
parts_smoke() { # parts_smoke ARG...: the smoke with the two stubs
  export FAKE_PARTS_DIR="$C"
  PATH="$T/parts-bin:$PATH" YGG_CMD="$T/parts-bin/fake-ygg" run "$S/ygg-smoke-change.sh" --folder "$C/it" --yggdrasil "$PU" --any-ygg --parts "$@"
}
fi

if shard parts; then
new_case; parts_smoke
WP="$(work)"
check "parts: exit 0" [ "$rc" -eq 0 ]
check "parts: verdict" has "smoke-change: PASS"
check "parts: no FAIL line" hasnt "FAIL  "
for k in squash review live; do
  check "parts, $k: the plan gate" passes "$k: a plan of several parts stops at the plan gate"
  check "parts, $k: the wait" passes "$k: the status says that repos/api is delivered and tools/report waits"
  check "parts, $k: the website with no wait" passes "$k: the website is delivered at the first wait for a merge"
  check "parts, $k: the order" passes "$k: the status lists the parts as repos/api repos/web tools/report"
  check "parts, $k: no container while it waits" passes "$k: no container of the run is there while it waits before the report"
  check "parts, $k: no container after the printed command either" passes "$k: no container of the run is there after the printed command before the merge"
  check "parts, $k: the push says what to merge first" passes "$k: the push says that repos/api is merged before repos/web"
  check "parts, $k: the push, and a second one" bash -c 'grep -q "^PASS  $2: ygg run push pushes what was delivered" "$1" && grep -q "^PASS  $2: a second push says that it is already pushed" "$1"' _ "$T/out" "$k"
  [ "$k" = live ] || check "parts, $k: the printed command before the merge" passes "$k: after the printed command, before the merge, the run still waits"
  check "parts, $k: the printed command after it" passes "$k: the printed command after the merge ends the run"
  check "parts, $k: the file as it was merged" passes "$k: the report was built with openapi.yaml as it was merged"
done
check "parts, review: a merge that review altered is not taken without a word" passes "review: a merge that review altered keeps the run at the gate"
check "parts, review: the merged file has the reviewer's line" bash -c 'git -C "$1/review/company/tools/report" show "ygg/20261213-000001-aaaaaa:internal/api/openapi.yaml" | grep -q Reviewed' _ "$WP"
check "parts, live: before the merge the word is refused" passes "live: before the merge the printed command is refused, as nothing can be live yet \(exit 2\)"
check "parts, live: the refusal says why" passes "live: the refusal says that it can be live only after the merge"
check "parts, live: the run waits as before" passes "live: the run waits as before: its status and its record are the same"
check "parts: the last line is the evidence, and the report has it" evidence PASS "cases squash review live two" 0123456789ab
check "parts, live: neither the merge nor the fetch is enough" bash -c 'grep -q "^PASS  live: the merge alone is not enough" "$1" && grep -q "^PASS  live: the merge that was fetched is not enough either" "$1"' _ "$T/out"
check "parts, live: each approval has the code of the stop that was printed before it" bash -c '! grep -q "not the code" "$1"/live/*.txt && grep -q -E "^run approve 20261213-000001-aaaaaa part-done --seen c0de0002 --project " "$2" && grep -q -E "^run approve 20261213-000001-aaaaaa part-done --seen c0de0003 --project " "$2"' _ "$WP" "$C/args"
check "parts, live: the script asks for what is live, the others do not" bash -c 'grep -q "\"live\": \"The page" "$1/live/script.yaml" && ! grep -q "\"live\"" "$1/squash/script.yaml"' _ "$WP"
check "parts, two: the merge of the one does not end the wait of the other" passes "two: the merge of the first run does not end the wait of the second"
for k in first second; do
  check "parts, two: no container while the $k run waits" passes "two, the $k run: no container of the run is there while it waits before the report"
done
check "parts, two: no container after the merge of the other" passes "two: no container of the run is there after the merge of the first run"
check "parts, review and live: no container after each command that leaves the run waiting" bash -c 'grep -q "^PASS  review: no container of the run is there after the altered merge" "$1" && grep -q "^PASS  live: no container of the run is there after the merge alone" "$1" && grep -q "^PASS  live: no container of the run is there after the fetch" "$1"' _ "$T/out"
check "parts, two: the second run has the state that it waits in" passes "two, the second run: the status says that repos/api is delivered and tools/report waits"
check "parts, live: the status has the merge" passes "live: the status says that repos/api is merged"
check "parts: each run has its folder where a run that is refused leaves none" passes "squash: the run has a folder in the operator's folder of the runs"
check "parts, two: the report has the work of both" passes "two: the report of the run that started last has the work of both"
check "parts: no folder of the checkout is mounted" bash -c '[ "$(grep -c "^PASS  .*: of [1-9][0-9]* containers seen, none mounted the checkout, a folder in it or one above it" "$1")" -eq 4 ]' _ "$T/out"
check "parts: the checkout is as it was" bash -c '[ "$(grep -c "^PASS  .*: each repository of the operator.s checkout has the commit, the branch and the .git status. that it had" "$1")" -eq 4 ]' _ "$T/out"
check "parts: the runs use a Voluspa whose graph has parts: true, and the umbrella's stays" bash -c 'grep -q "^    parts: true" "$1/voluspa/graphs/change/graph.yaml" && grep -q -F "voluspa: { dir: $1/voluspa }" "$1/factory.yaml" && ! grep -q parts: "$2/voluspa/graphs/change/graph.yaml"' _ "$WP" "$PU"
check "parts: umbrella.yaml has the realms' versions, no placeholder" bash -c 'grep -q "realm_version: 0.3.2" "$1" && grep -q "realm_version: 0.1.0" "$1" && ! grep -q "@" "$1"' _ "$WP/squash/company/umbrella.yaml"
check "parts: the runs are not disposable, and the images are built once" bash -c '! grep -q disposable "$1" && [ "$(grep -c "^sandbox build" "$1")" -eq 1 ]' _ "$C/args"
check "parts: the operator's folder of the runs is the smoke's own" grep -q -x -F "folder: $WP" "$WP/home/config.yaml"
new_case; parts_smoke --case live --no-build
check "parts, --case: that case alone, with no build" bash -c '[ "$1" -eq 0 ] && [ -d "$2/live" ] && [ ! -e "$2/squash" ] && ! grep -q "^sandbox" "$3"' _ "$rc" "$(work)" "$C/args"
new_case; FAKE_OLD=1 parts_smoke --case live
check "parts, an older ygg: every answer is sent with no code, exit 0" bash -c '[ "$1" -eq 0 ] && ! grep -q -- "--seen" "$2"' _ "$rc" "$C/args"
printf 'name: change\nnodes:\n  - id: ready\n    kind: tasks\n    parts: true\n' >"$PU/voluspa/graphs/change/graph.yaml"
commit_all "$PU/voluspa" "the switch"
new_case; parts_smoke --case squash
check "parts: a graph that has parts: true is taken as it is" bash -c '[ "$1" -eq 0 ] && [ "$(grep -c "parts: true" "$2/voluspa/graphs/change/graph.yaml")" -eq 1 ]' _ "$rc" "$(work)"

new_case; parts_smoke --nested
WN="$(work)"
check "parts, nested: exit 0" [ "$rc" -eq 0 ]
check "parts, nested: no FAIL line" hasnt "FAIL  "
check "parts, nested: the order" passes "nested: the status lists the parts as products/shop/repos/api products/shop/repos/web products/site"
check "parts, nested: the wait" passes "nested: the status says that products/shop/repos/api is delivered and products/site waits"
check "parts, nested: the push says what to merge first" passes "nested: the push says that products/shop/repos/api is merged before products/shop/repos/web"
check "parts, nested: the file as it was merged" passes "nested: the report was built with openapi.yaml as it was merged"
check "parts, nested: no branch in the shop" passes "nested: products/shop has no branch of the run"
check "parts, nested: the documents and pins in the company" passes "nested: the company's branch of the run has its documents and pins, and moves no pointer"
check "parts, nested: the checkout is as it was" passes "nested: each repository of the operator.s checkout has the commit"
check "parts, nested: that case alone, and the last line names it" evidence PASS "cases nested" 0123456789ab
check "parts, nested: the shop is an umbrella with an API and a website, and the company has a site" bash -c '[ -f "$1/products/shop/repos/api/openapi.yaml" ] && [ -f "$1/products/shop/repos/web/AGENTS.md" ] && [ -f "$1/products/site/AGENTS.md" ] && ! grep -q "@" "$1/umbrella.yaml" "$1/products/shop/umbrella.yaml"' _ "$WN/nested/company"
check "parts, nested: the script has the tasks of the shop and of the site, each once" bash -c 'for t in 1 2 3; do [ "$(grep -c "^  version-t00$t-implement:" "$1")" -eq 1 ] || exit 1; done; ! grep -q -e "@SHOP@" -e "tools/report" "$1"' _ "$WN/nested/script.yaml"
fi

if shard parts-faults; then
faulty() { # faulty WHAT CASE FAIL-LINE: with the fault the smoke fails, and says so
  check "parts, $1: exit 1" [ "$rc" -eq 1 ]
  check "parts, $1: FAIL" fails "$2"
}
new_case; FAKE_PARTS=goes-on parts_smoke --case squash; faulty "a run that does not wait" "squash: after the printed command, before the merge, the run still waits"
new_case; FAKE_PARTS=takes-any parts_smoke --case review; faulty "a changed merge that is taken" "review: a merge that review altered keeps the run at the gate"
check "parts, a failure: the last line has the evidence too" evidence "FAIL \(.*\)" "cases review" 0123456789ab
new_case; FAKE_PARTS=live-early parts_smoke --case live; faulty "what is live is taken before the merge" "live: before the merge the printed command is refused, as nothing can be live yet: exit 3, want 2"
new_case; FAKE_PARTS=live-silent parts_smoke --case live; faulty "a refusal with no reason" "live: the refusal does not say that it can be live only after the merge"
for f in live-records live-status; do
  new_case; FAKE_PARTS="$f" parts_smoke --case live; faulty "a refusal that leaves a trace ($f)" "live: the run does not wait as before"
done
new_case; FAKE_PARTS=no-record parts_smoke --case live; faulty "a run with no record to compare" "live: the record of the run can't be read"
new_case; FAKE_GO=changed parts_smoke --case squash; check "parts, an ygg built with changes: the last line says so" evidence PASS "cases squash" "0123456789ab with changes"
new_case; FAKE_GO=none parts_smoke --case squash; check "parts, an ygg that does not say its commit: the last line says so" evidence PASS "cases squash" "not known"
new_case; FAKE_PARTS=no-live parts_smoke --case live; faulty "what is live is not asked for" "live: the merge that was fetched is not enough"
new_case; FAKE_PARTS=other parts_smoke --case two; faulty "the merge of another run is taken" "two: the merge of the first run does not end the wait of the second"
new_case; FAKE_PARTS=old-file parts_smoke --case review; faulty "the file as it was built" "review: .*openapi.yaml of the report's branch is not openapi.yaml of the merged commit"
new_case; FAKE_PARTS=web-waits parts_smoke --case squash; faulty "a website that waits" "squash: the website is not delivered at the first wait"
new_case; FAKE_PARTS=order parts_smoke --case squash; faulty "another order" "squash: the status lists the parts as repos/web repos/api tools/report"
new_case; FAKE_PARTS=touches parts_smoke --case squash; faulty "a changed checkout" "squash: a repository of the operator's checkout has another commit, branch or .git status."
new_case; FAKE_PARTS=no-branch parts_smoke --case squash; faulty "a branch that was not delivered" "squash: the branch ygg/20261213-000001-aaaaaa of repos/api could not be merged"
new_case; FAKE_PARTS=no-plan-gate parts_smoke --case squash; faulty "no stop at the plan gate" "squash: the run did not stop at the plan gate"
new_case; FAKE_HELD=ygg-x parts_smoke --case squash; faulty "a container while it waits" "squash: while it waits before the report, the engine has: ygg-x"
new_case; FAKE_HELD=ygg-x FAKE_HELD_FROM=2 parts_smoke --case squash; faulty "a container after a command" "squash: after the printed command before the merge, the engine has: ygg-x"
new_case; FAKE_HELD=ygg-x parts_smoke --case two; faulty "a container of the second of two" "two, the second run: while it waits before the report, the engine has: ygg-x"
new_case; FAKE_PARTS=no-first parts_smoke --case squash; faulty "a push that does not say what comes first" "squash: the push does not say that repos/api is merged before repos/web"
new_case; FAKE_PARTS=no-status parts_smoke --case squash; faulty "a status that fails" "squash: the status says nothing/nothing of repos/api and tools/report"
check "parts, a status that fails: the smoke goes on to its verdict" has "smoke-change: FAIL"
new_case; FAKE_MOUNT=checkout parts_smoke --case squash; faulty "a mounted checkout" "squash: a container mounted the checkout, a folder in it or one above it"
new_case; FAKE_MOUNT=above parts_smoke --case squash; faulty "a mounted folder above the checkout" "squash: a container mounted the checkout, a folder in it or one above it"
new_case; FAKE_MOUNT=beside parts_smoke --case squash
check "parts, a mounted folder beside the checkout: exit 0" [ "$rc" -eq 0 ]
new_case; FAKE_MOUNT=none parts_smoke --case squash; faulty "no container that can be read" "squash: the engine did not say what a container mounts"
new_case; FAKE_MOUNT=nolabel parts_smoke --case squash; faulty "a run with no container seen" "squash: no container of the run 20261213-000001-aaaaaa was seen"
new_case; FAKE_MOUNT=stop parts_smoke --case squash; faulty "a watch that ended" "squash: the watch of the containers ended before the case did"
new_case; FAKE_PS=fails parts_smoke --case squash; faulty "lists of containers that fail" "squash: the engine did not list the containers"
new_case; FAKE_MOUNT=nomounts parts_smoke --case squash; faulty "a run whose mounts are not told" "squash: no mount of the run 20261213-000001-aaaaaa was seen in the smoke's folder"
new_case; FAKE_MOUNT=elsewhere parts_smoke --case squash; faulty "mounts under other paths" "squash: no mount of the run 20261213-000001-aaaaaa was seen in the smoke's folder"
new_case; FAKE_PS=once parts_smoke --case squash
check "parts, one list of containers that fails: exit 0" [ "$rc" -eq 0 ]
# What the watch saw, judged on a file of its own.
judged() { # judged LINE...: the verdict of parts_mounts on these lines
  mkdir -p "$T/judged/work/company"
  printf '%s\n' "$@" >"$T/judged/seen"
  (
    set -euo pipefail
    # shellcheck source=/dev/null
    . "$S/lib/smoke-change-parts.sh"
    # shellcheck disable=SC2034 # parts_mounts reads them
    work="$T/judged/work" company="$T/judged/work/company" label=x
    verdict() { if [ "$1" -eq 0 ]; then echo "PASS $2"; else echo "FAIL $2"; fi; }
    parts_mounts "$T/judged/seen" r
  ) >"$T/out" 2>&1 || true
}
seen=("run c r" "mount c $T/judged/work/copies/x")
judged "${seen[@]}"; check "parts, a watch with nothing wrong: PASS" has "PASS x: of 1 containers seen"
judged "${seen[@]}" "unlisted 1" "unlisted 2" "listed"; check "parts, two lists that failed: PASS" has "PASS x"
judged "${seen[@]}" "unlisted 4" "unlisted 5" "listed"; check "parts, five lists in a row that failed: FAIL" has "FAIL x: the engine did not list the containers"
judged "${seen[@]}" "unlisted 1"; check "parts, a last list that failed: FAIL" has "FAIL x: the engine did not list the containers"
judged "${seen[@]}" "unread d"; check "parts, a container left unread: FAIL" has "FAIL x: the engine did not say what a container mounts: d"
judged "${seen[@]}" "unread d" "gone d"; check "parts, an unread container that is gone: PASS" has "PASS x"
judged "run c r" "run d other" "mount d $T/judged/work/copies/x"; check "parts, a mount of another run only: FAIL" has "FAIL x: no mount of the run r"
new_case; FAKE_HELD=fails parts_smoke --case squash; faulty "an engine that does not answer at a wait" "squash: while it waits before the report, the engine did not say"
for m in late gone passing empty; do
  new_case; FAKE_MOUNT="$m" parts_smoke --case squash
  check "parts, a container that is $m: exit 0" [ "$rc" -eq 0 ]
done
new_case; FAKE_GIT=standing parts_smoke --case squash; faulty "a git that fails before the run" "squash: git does not say how the operator's checkout stands before the run"
check "parts, a git that fails before the run: no run" bash -c '! grep -q "^run " "$1"' _ "$C/args"
new_case; FAKE_GIT=after parts_smoke --case squash; faulty "a git that fails after the run" "squash: git does not say how the operator's checkout stands after the run"
new_case; FAKE_GIT=report parts_smoke --case squash; faulty "a git that fails at the report" "squash: ygg/20261213-000001-aaaaaa is not in repos/api alone"
new_case; FAKE_PARTS=no-push-line parts_smoke --case squash; faulty "a status with no line for the push" "squash: ygg run push pushes what was delivered: exit 99"
new_case; FAKE_PARTS=b-todo parts_smoke --case two; faulty "a second run that does not wait" "two, the second run: the status says delivered/todo"
new_case; FAKE_PARTS=no-merged parts_smoke --case live; faulty "a merge that the status lacks" "live: the status says delivered of repos/api, want merged"
new_case; FAKE_PARTS=no-results parts_smoke --case two; faulty "lines of a run that are lost" "two: the lines of the run b are not there"
new_case; FAKE_PARTS=no-folder parts_smoke --case squash; faulty "a run with no folder" "squash: the run has no folder in the operator's folder of the runs"
new_case; FAKE_PARTS=shop-branch parts_smoke --nested; faulty "a branch of the run in the shop" "nested: products/shop has a branch of the run"
new_case; FAKE_PARTS=company-pointer parts_smoke --nested; faulty "a pointer that the run moved in the company" "nested: the company's branch of the run changes products/shop"
new_case; FAKE_PARTS=company-file parts_smoke --nested; faulty "a stray file in the company" "nested: the company's branch of the run changes stray.txt"
new_case; FAKE_PARTS=company-document parts_smoke --nested; faulty "a document that the company's branch lacks" "nested: the company's branch of the run lacks plan.json"
new_case; FAKE_PARTS=company-pins parts_smoke --nested; faulty "a company with no pins of the run" "nested: the company's branch of the run lacks umbrella.yaml"
new_case; FAKE_PARTS=company-child parts_smoke --nested; faulty "an entry of a child that the run changed" "nested: the company's branch of the run changes more of umbrella.yaml than the pins of the libraries"
new_case; FAKE_PARTS=no-documents parts_smoke --nested; faulty "a company with no documents of the run" "nested: the company has no documents of the run on a branch"
new_case; FAKE_PARTS=no-inside parts_smoke --case squash; faulty "a run with no folder in its copy" "squash: the run has no folder in the project that it works in"
new_case; FAKE_GIT=clone parts_smoke --case squash; check "parts, a case that ends in the middle: a verdict" bash -c '[ "$1" -ne 0 ] && tail -n 1 "$2" | grep -q "^smoke-change: FAIL (squash: the smoke ended in the middle.*); cases squash, .* checks, .* s, odin 0123456789ab, smoke "' _ "$rc" "$T/out"
for args in "--guard" "--backlog" "--leaf api" "--nested --case two" "--case none"; do
  new_case
  # shellcheck disable=SC2086 # the words are the arguments
  parts_smoke $args
  check "parts with $args: refused, nothing made" bash -c '[ "$1" -eq 2 ]' _ "$rc"
  check "parts with $args: nothing made" nothing_made
done
for args in "--nested" "--case two" "--jormungandr x"; do
  new_case
  # shellcheck disable=SC2086 # the words are the arguments
  smoke $args
  check "$args without --parts: refused" bash -c '[ "$1" -eq 2 ]' _ "$rc"
done
printf 'inputs: []\n' >"$PU/jormungandr/loops/implement/loop.yaml"
new_case; parts_smoke
check "parts, a Jormungandr without merged_files: refused, and says so" bash -c '[ "$1" -eq 2 ] && grep -q "does not declare merged_files" "$2"' _ "$rc" "$T/out"
mkdir -p "$T/steps/loops/implement"; printf 'inputs: [merged_files]\n' >"$T/steps/loops/implement/loop.yaml"
new_case; parts_smoke --case squash --jormungandr "$T/steps"
check "parts, --jormungandr: the config names it" bash -c '[ "$1" -eq 0 ] && grep -q -F "jormungandr: { dir: $2 }" "$3/factory.yaml"' _ "$rc" "$T/steps" "$(work)"
fi

if shard backlog; then
# shellcheck source-path=SCRIPTDIR source=../lib/company-scripts.sh
. "$S/lib/company-scripts.sh"
# The backlog flow is the company's: with no company scripts folder the case is refused, before anything is made.
new_case; OUROBORIC_SCRIPTS="$T/none" smoke --backlog
check "backlog: without the company's flow scripts it is refused (exit 2)" [ "$rc" -eq 2 ]
check "backlog: and it says which scripts it needs" has "--backlog needs ygg-backlog-run.sh and ygg-run-prs.sh"

# The backlog mode reads both forms of the company's ygg-backlog-run.sh, with a fake of each: the form that clones
# (--source, --ref) and the form whose usage text has --from, which starts on a checkout and leaves run-id.txt. The
# fake ygg-run-prs.sh only logs, so the checks of the two pull requests are not asserted here.
for form in old new; do
  mkdir -p "$T/company-$form"
  printf '#!/usr/bin/env bash\necho "prs $*" >>"$FAKE_ARGS_LOG"\nexit 1\n' >"$T/company-$form/ygg-run-prs.sh"
done
cat >"$T/company-old/ygg-backlog-run.sh" <<'EOF'
#!/usr/bin/env bash
usage() { echo "usage: ygg-backlog-run.sh [--folder DIR] [--config FILE] [--source REPO] [--ref REF] [--any-ygg] B-nnn" >&2; exit 2; }
case " $* " in *" --help "*) usage ;; esac
echo "flow $*" >>"$FAKE_ARGS_LOG"
folder='' config='' source=''
while [ $# -gt 1 ]; do case "$1" in --folder) folder="$2" ;; --config) config="$2" ;; --source) source="$2" ;; esac; shift; done
w="$(mktemp -d "$folder/backlog-B-001-XXXXXX")"
git clone -q --recurse-submodules "$(dirname "$source")/ygg.git" "$w/project"
git -C "$w/project/tools/hello" checkout -q -B main
echo "backlog item B-001" >"$w/brief.md"
"$YGG_CMD" run --project "$w/project" --config "$config" --graph voluspa/change --brief "$w/brief.md" --disposable-clone | tee "$w/run.txt"
EOF
cat >"$T/company-new/ygg-backlog-run.sh" <<'EOF'
#!/usr/bin/env bash
usage() { echo "usage: ygg-backlog-run.sh [--folder DIR] [--config FILE] [--from COMMIT] [--yggdrasil DIR] [--any-ygg] B-nnn" >&2; exit 2; }
case " $* " in *" --help "*) usage ;; esac
echo "flow $*" >>"$FAKE_ARGS_LOG"
folder='' config='' from='' ygg=''
while [ $# -gt 1 ]; do case "$1" in --folder) folder="$2" ;; --config) config="$2" ;; --from) from="$2" ;; --yggdrasil) ygg="$2" ;; esac; shift; done
w="$(mktemp -d "$folder/backlog-B-001-XXXXXX")"
echo "backlog item B-001" >"$w/brief.md"
"$YGG_CMD" run --project "$ygg" --from "$from" --config "$config" --graph voluspa/change --brief "$w/brief.md" | tee "$w/run.txt"
echo 20261213-000001-aaaaaa >"$w/run-id.txt"
EOF
chmod +x "$T/company-old"/*.sh "$T/company-new"/*.sh

# both_checks FORM: what holds for either form, read on the project the run worked in
both_checks() {
  check "backlog, $1 form: the run is taken as started from the item" passes "the run was started .*from backlog item B-001"
  check "backlog, $1 form: the run ended done" passes "the voluspa/change run ended done \(exit 0, run 20261213-000001-aaaaaa;"
  check "backlog, $1 form: the change folder is read" passes "the change folder docs/2-engineering/changes/2026-12-13-hello-name holds"
  check "backlog, $1 form: the planner's copy is read" passes "the proposal planner wrote WRITTEN"
  check "backlog, $1 form: the task landed" passes "the task landed on tools/hello's main"
  check "backlog, $1 form: the pointer moved" passes "the umbrella's pointer to tools/hello moved to that main"
  check "backlog, $1 form: ygg-run-prs.sh is given the work folder" grep -q -x -F "prs $(find "$(work)" -mindepth 1 -maxdepth 1 -name 'backlog-B-001-*')" "$C/args"
}
new_case; OUROBORIC_SCRIPTS="$T/company-old" smoke --backlog
WO="$(work)"
check "backlog, old form: ygg-backlog-run.sh gets --source and --ref, no --from" bash -c 'grep "^flow " "$1" | grep -F -- "--source $2/src/ouro.git --ref main " | grep -q -v -e --yggdrasil -e --from' _ "$C/args" "$WO"
check "backlog, old form: view status is not asked" bash -c '! grep -q "^status " "$1"' _ "$C/args"
both_checks old
new_case; OUROBORIC_SCRIPTS="$T/company-new" smoke --backlog
WN="$(work)"
check "backlog, new form: ygg-backlog-run.sh gets the checkout and its commit, no --source and no --ref" bash -c 'grep "^flow " "$1" | grep -F -- "--yggdrasil $2/src/checkout --from $(git -C "$2/src/checkout" rev-parse HEAD) " | grep -q -v -e --source -e "--ref "' _ "$C/args" "$WN"
check "backlog, new form: the run is found by run-id.txt and ygg view status" grep -q -x -F "status 20261213-000001-aaaaaa --project $WN/src/checkout" "$C/args"
both_checks new
new_case; OUROBORIC_SCRIPTS="$T/company-new" FAKE_NO_FOLDER=1 smoke --backlog
check "backlog, new form, no line folder: the run is not taken as done" fails "the voluspa/change run did not end done"
if company_script "$S" ygg-backlog-run.sh >/dev/null && company_script "$S" ygg-run-prs.sh >/dev/null; then
# --- --backlog: the same run, started by ygg-backlog-run.sh in a clone, then both phases of ygg-run-prs.sh ---
new_case; smoke --backlog
WB="$(work)"
check "backlog: exit 0" [ "$rc" -eq 0 ]
check "backlog: verdict" has "smoke-change: PASS"
check "backlog: no FAIL line" hasnt "FAIL  "
check "backlog: the checks of the plain smoke still pass, on the clone's project" passes "the umbrella's pointer to tools/hello moved to that main"
check "backlog: the run was started by ygg-backlog-run.sh, in a fresh clone of a source, not in the made project" passes "the run was started in a clone made by ygg-backlog-run.sh from backlog item B-001"
check "backlog: ygg ran in the project the script made" bash -c 'grep "^run " "$1" | grep -q -E -- "--project $2/backlog-B-001-[A-Za-z0-9]+/project " && ! grep -q -- "--project $2/project " "$1"' _ "$C/args" "$WB"
check "backlog: phase 1 opened the leaf's pull request, its branch at the landed commit" passes "phase 1 opened the leaf's pull request, and its branch is at the commit the task landed"
check "backlog: the body names the item and the checks recorded at the landed commit" passes "the body of the leaf's pull request names the item and the checks recorded at the landed commit"
check "backlog: phase 2 opened the umbrella's pull request after the merge" passes "phase 2 opened the umbrella's pull request after the leaf's was merged"
check "backlog: the umbrella's branch is one commit on its main and holds the change folder" passes "the umbrella's branch is one commit on its main and holds the change folder's documents"
check "backlog: its pointer is the leaf's merged main, not the run's commit" passes "its pointer to tools/hello is the leaf's merged main, not the commit of the run"
check "backlog: the report has every line" bash -c '[ "$(grep -c "^PASS  " "$1/report.txt")" -eq 13 ] && ! grep -q "^FAIL" "$1/report.txt"' _ "$WB"
check "backlog: the made project is untouched: the run's commits are in the clone only" bash -c '[ "$(git -C "$1/project" rev-list --count HEAD)" -le 3 ]' _ "$WB"

new_case; FAKE_NO_LAND=1 smoke --backlog
check "backlog, nothing lands: exit 1" [ "$rc" -eq 1 ]
check "backlog, nothing lands: phase 1 FAILs" fails "phase 1 did not open the leaf's pull request"
new_case; smoke --backlog --guard
check "--backlog with --guard: refused, nothing made" bash -c '[ "$1" -eq 2 ] && grep -q "cannot be used together" "$2"' _ "$rc" "$T/out"
else
  echo "SKIP the --backlog run: ygg-backlog-run.sh and ygg-run-prs.sh are not in a company scripts folder (OUROBORIC_SCRIPTS)"
fi

fi

if shard library; then
# --- --library: the Voluspa the run reads ---
LIB="$T/draft-voluspa"
voluspa_lib "$LIB"
new_case; smoke --library "$LIB"
W2="$(work)"
check "--library: exit 0" [ "$rc" -eq 0 ]
check "--library: the config's voluspa library is the draft" grep -q -F "voluspa: { dir: $LIB }" "$W2/factory.yaml"
check "--library: jormungandr is still the umbrella's" grep -q -F "jormungandr: { dir: $U/jormungandr }" "$W2/factory.yaml"
check "--library: the umbrella's voluspa is named nowhere" bash -c '! grep -q -F "$1/voluspa" "$2"' _ "$U" "$W2/factory.yaml"

fi

if shard grouped; then
# --- a grouped umbrella (engine/, libraries/, realms/): the leaves are where its .gitmodules says ---
mv "$T/umbrella" "$T/flat"
# shellcheck source-path=SCRIPTDIR source=grouped-umbrella.sh
. "$HERE/grouped-umbrella.sh"; group_umbrella "$T/flat" "$T/umbrella"
new_case; smoke
W3="$(work)"
check "grouped umbrella: exit 0" [ "$rc" -eq 0 ]
check "grouped umbrella: realms.dir is <umbrella>/realms" bash -c 'grep -A1 "^realms:" "$1" | grep -q -x -F "  dir: $2/realms"' _ "$W3/factory.yaml" "$U"
check "grouped umbrella: the script is engine/odin's" grep -q -F "script: $U/engine/odin/testdata/smoke-change/script.yaml" "$W3/factory.yaml"
check "grouped umbrella: the library voluspa is libraries/voluspa" grep -q -F "voluspa: { dir: $U/libraries/voluspa }" "$W3/factory.yaml"
mv "$T/umbrella" "$T/grouped"; mv "$T/flat" "$T/umbrella"

fi

if shard build; then
# --- a failed sandbox build ---
new_case; FAKE_BUILD_RC=1 smoke
check "a failed build: exit 1" [ "$rc" -eq 1 ]
check "a failed build: the verdict says so" has "smoke-change: FAIL (the sandbox build failed)"
check "a failed build starts no run" bash -c '! grep -q "^run " "$1"' _ "$C/args"

fi

if shard refusals; then
# --- refusals, before anything is made ---
new_case; rm "$C/it/factory.yaml"; smoke
check "no DIR/factory.yaml: exit 2, nothing made" bash -c '[ "$1" -eq 2 ]' _ "$rc"
check "no DIR/factory.yaml: nothing made" nothing_made
new_case; printf 'mode: unattended\n' >"$C/it/factory.yaml"; smoke
check "no sandbox.engine: exit 2" [ "$rc" -eq 2 ]
check "no sandbox.engine: says so" has "sandbox.engine"
check "no sandbox.engine: nothing made" nothing_made
new_case; smoke --library
check "--library with no folder: exit 2" [ "$rc" -eq 2 ]
new_case; smoke --library "$C/absent"
check "a missing --library: exit 2, says so" bash -c '[ "$1" -eq 2 ] && grep -q -F -- "--library" "$2"' _ "$rc" "$T/out"
check "a missing --library: nothing made" nothing_made
mkdir -p "$T/not-voluspa"
new_case; smoke --library "$T/not-voluspa"
check "a --library with no library.yaml: exit 2, says so" bash -c '[ "$1" -eq 2 ] && grep -q -F "$2/library.yaml" "$3"' _ "$rc" "$T/not-voluspa" "$T/out"
check "a --library with no library.yaml: nothing made" nothing_made
# A library whose graph change is not committed: the run reads the folder at its HEAD.
NOGRAPH="$T/no-change-voluspa"
mkdir -p "$NOGRAPH"
printf 'name: voluspa\n' >"$NOGRAPH/library.yaml"
git -C "$NOGRAPH" init -q -b main && commit_all "$NOGRAPH" "no change graph"
mkdir -p "$NOGRAPH/graphs/change"; printf 'name: change\n' >"$NOGRAPH/graphs/change/graph.yaml"
new_case; smoke --library "$NOGRAPH"
check "a library without the graph change at HEAD: exit 2" [ "$rc" -eq 2 ]
check "a library without the graph change at HEAD: says which file, at HEAD" bash -c 'grep -q -F "$1/graphs/change/graph.yaml at HEAD" "$2"' _ "$NOGRAPH" "$T/out"
check "a library without the graph change at HEAD: nothing made" nothing_made
# The realm: missing, or without the accept check the move runs (CG-T07), at its HEAD.
mv "$U/nidavellir-go" "$T/realm-kept"
new_case; smoke
check "no realm nidavellir-go: exit 2" [ "$rc" -eq 2 ]
check "no realm nidavellir-go: says where it looked" has "$U/nidavellir-go/pack.yaml"
check "no realm nidavellir-go: nothing made" nothing_made
realm "$U/nidavellir-go" $'  static: [/opt/ygg/checks/go-static.sh]\n'
new_case; smoke
check "a realm without accept: exit 2" [ "$rc" -eq 2 ]
check "a realm without accept: says the move runs it" has "has no accept check"
check "a realm without accept: nothing made" nothing_made
printf '  accept: [/opt/ygg/checks/accept-go.sh]\n' >>"$U/nidavellir-go/pack.yaml"
new_case; smoke
check "a realm with accept in its working tree only: exit 2" [ "$rc" -eq 2 ]
mv "$U/nidavellir-go" "$T/realm-noaccept"; mv "$T/realm-kept" "$U/nidavellir-go"
# The kit.
mv "$K/project/umbrella.yaml" "$T/umbrella.kept"
new_case; smoke
check "a kit without project/umbrella.yaml: exit 2" [ "$rc" -eq 2 ]
check "a kit without project/umbrella.yaml: names it" has "$K/project/umbrella.yaml is missing"
check "a kit without project/umbrella.yaml: nothing made" nothing_made
mv "$T/umbrella.kept" "$K/project/umbrella.yaml"
new_case; run "$S/ygg-smoke-change.sh" --folder "$C/it" --yggdrasil "$T/umbrella"
check "a YGG_CMD of one file without build facts: exit 2" [ "$rc" -eq 2 ]
check "and makes nothing" nothing_made
for bad in "a'b" 'a&b' 'a|b' 'a\b'; do
  new_case; mkdir -p "$C/it/$bad"; printf 'sandbox:\n  engine: unix://%s/engine.sock\n' "$C" >"$C/it/$bad/factory.yaml"
  run "$S/ygg-smoke-change.sh" --folder "$C/it/$bad" --yggdrasil "$T/umbrella" --any-ygg
  check "a folder named $bad is refused: exit 2" [ "$rc" -eq 2 ]
  check "a folder named $bad makes nothing" bash -c '[ -z "$(find "$1" -mindepth 1 -maxdepth 1 -name "smoke-change-*")" ] && [ ! -s "$2" ]' _ "$C/it/$bad" "$C/args"
done
voluspa_lib "$T/lib'quote"
new_case; smoke --library "$T/lib'quote"
check "a --library with a quote is refused: exit 2" [ "$rc" -eq 2 ]
for opt in --graph --design --nonsense; do
  new_case; smoke "$opt" x
  check "an option the smoke does not take ($opt): exit 2" [ "$rc" -eq 2 ]
  check "an option the smoke does not take ($opt): the usage" has "usage: ygg-smoke-change.sh [--folder DIR] [--yggdrasil DIR] [--library DIR] [--guard | --backlog | --leaf api|web|standalone [--at PATH] | --parts [--nested | --case squash|review|live|two]... [--jormungandr DIR]] [--no-build] [--any-ygg]"
done

fi

if [ -n "${SHARD:-}" ] && [ "$SHARD_MATCHED" -eq 0 ]; then echo "FAIL SHARD=$SHARD matches no section of this test"; fail=1; fi
hermetic_done
if [ "$fail" -ne 0 ]; then echo "ygg-smoke-change.test: FAILED (the folder $T is left)"; exit 1; fi
echo "ygg-smoke-change.test: ok"

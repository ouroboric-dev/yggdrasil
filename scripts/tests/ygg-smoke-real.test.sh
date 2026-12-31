#!/usr/bin/env bash
# Tests for ygg-smoke-real.sh: which `ygg` it says it runs (B-111), the run from a planted-fault leaf (B-109)
# and another implementer (B-110).   scripts/tests/ygg-smoke-real.test.sh
# Each case uses a fake `ygg`, a fake `go` and made-up credentials: no model, no engine, no money. Most cases are
# --dry-run. The cases of the run's tail run without it, only through run_real, which refuses unless YGG_CMD is a
# fake in this test's temp folder.
# SHARD=<name>[,<name>…] runs only that section; unset runs all. A selection matching nothing fails at the end.
# Sections: which guard build default clip leaf implementer serve note nofile tail real.
# shellcheck disable=SC2329,SC2016 # check calls has and hasnt by name; the $ in the patterns is literal
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# The whole test runs under env -i, with PATH, HOME and GOPATH in its own folder (hermetic.sh).
# shellcheck source-path=SCRIPTDIR source=hermetic.sh
. "$HERE/hermetic.sh"
HERMETIC_TOOLS="git python3 jq" HERMETIC_PASS="YGG_REAL_ODIN YGG_REAL_MIMIR" hermetic_enter "$@"
# shellcheck source-path=SCRIPTDIR source=stdin-tty.sh
. "$HERE/stdin-tty.sh"
S="$HERE/.."
trap 'rm -rf -- "$T"' EXIT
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
# The script names its folder by the second, so each run waits for the next second.
run() {
  hermetic_path_ok "$PATH" || { echo "FAIL the test's PATH leaves its folder: $PATH"; exit 3; }
  sleep 1; with_tty "$@" >"$T/out" 2>&1; rc=$?
}
has() { grep -q -F -- "$1" "$T/out"; }
hasnt() { ! grep -q -F -- "$1" "$T/out"; }
export HOME="$T/home"; mkdir -p "$HOME"
export YGG_ENGINE_CHECK=0 # the engine environment has its own test (ygg-engine.test.sh)
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1

# A made-up mimir and a made-up odin (a git repo, so the build case can name its commit).
# Its task.toml has every field odin's task loader checks, so a derived copy can be checked as the loader would.
M="$T/mimir"; mkdir -p "$M/smoke-notes/sample-suite/tests" "$M/smoke-notes/environment"
printf '# brief\n' >"$M/smoke-notes/instruction.md"
brief0="$(sha256sum "$M/smoke-notes/instruction.md" | cut -d' ' -f1)"
cat >"$M/smoke-notes/task.toml" <<EOF2
schema_version = "1.4"
artifacts = ["/app"]

[task]
name = "ouroboric-dev/smoke-notes"
version = "1.0.0"

[metadata]
# SHA-256 of instruction.md. Any change to the brief makes a new task version.
brief_sha256 = "$brief0"
suite = "v1"

[verifier]
timeout_sec = 300.0
environment_mode = "separate"

[verifier.env]
SCORE_WEIGHTS = "notes=1"
EOF2
printf 'FROM scratch\n' >"$M/smoke-notes/environment/Dockerfile"
printf '{"schema":"ygg.suite/v1","suite":"v1","scenarios":[{"id":"add a note","category":"notes","kind":"fail-to-pass"}]}\n' \
  >"$M/smoke-notes/sample-suite/tests/manifest.json"
printf '#!/bin/bash\n' >"$M/smoke-notes/sample-suite/tests/test.sh"

# task_loads TASKS_DIR SUITE_DIR ID: the checks of odin's task.Load, in its order, read from internal/task/task.go
# at odin commit 89722f4 (compare that file's history to spot drift): the id; task.toml a regular file of at most
# 64 KiB that parses; artifacts ["/app"]; task.name ending in the id; task.version of the form 1.2.3 (gungnir.ValidVersion); brief_sha256 64 lowercase hex;
# the suite name; environment_mode "separate"; timeout_sec above 0 and at most a day; verifier.env names in capitals;
# SCORE_WEIGHTS summing to 1; no retired mark for the suite; instruction.md a regular file of at most 1 MiB whose
# SHA-256 in lowercase hex is brief_sha256; the suite's tests folder with test.sh and manifest.json; and of the
# manifest: its schema, suite name, at least one scenario, the suite task.toml names, and a weight for each
# fail-to-pass category (not each scenario's own fields). It prints "loads: ID VERSION SHA256" or why it does not.
task_loads() {
  python3 -I - "$@" <<'PY'
import hashlib, json, math, os, re, stat, sys, tomllib
tasks, suites, tid = sys.argv[1:4]
def no(msg):
    print("does not load: " + msg); sys.exit(1)
def regular(p, mx):
    try: st = os.lstat(p)
    except OSError as e: no(f"{p}: {e.strerror}")
    if not stat.S_ISREG(st.st_mode): no(f"{p} is not a regular file")
    if st.st_size > mx: no(f"{p} is over {mx} bytes")
    with open(p, "rb") as fh: return fh.read()
suite_re = r"[a-z0-9][a-z0-9._-]*"
if not re.fullmatch(r"[a-z][a-z0-9-]*", tid): no(f"{tid!r} is not a task id")
d = os.path.join(tasks, tid)
try: f = tomllib.loads(regular(os.path.join(d, "task.toml"), 64 << 10).decode())
except (tomllib.TOMLDecodeError, UnicodeDecodeError) as e: no(f"task.toml does not parse: {e}")
task, meta, ver = f.get("task", {}), f.get("metadata", {}), f.get("verifier", {})
name, version, sha, suite = task.get("name", ""), task.get("version", ""), meta.get("brief_sha256", ""), meta.get("suite", "")
if f.get("artifacts") != ["/app"]: no("artifacts is not [\"/app\"]")
if name[name.rfind("/") + 1:] != tid: no(f"task.name {name!r} does not end in {tid}")
if not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version): no(f"task.version {version!r} is not of the form 1.2.3")
if not re.fullmatch(r"[0-9a-f]{64}", sha): no(f"brief_sha256 {sha!r} is not a SHA-256 in hex")
if not re.fullmatch(suite_re, suite): no(f"metadata.suite {suite!r} is not a suite version")
if ver.get("environment_mode") != "separate": no("environment_mode is not separate")
if not 0 < float(ver.get("timeout_sec", 0)) <= 24 * 3600: no("timeout_sec is out of range")
env = ver.get("env", {})
for k in env:
    if not re.fullmatch(r"[A-Z][A-Z0-9_]*", k): no(f"verifier.env {k!r} is not in capitals")
weights, total = {}, 0.0
for part in env.get("SCORE_WEIGHTS", "").split(","):
    cat, _, num = part.partition("=")
    try: v = float(num)
    except ValueError: no(f"SCORE_WEIGHTS {part!r} is not category=weight")
    if not re.fullmatch(r"[a-z][a-z0-9-]*", cat) or math.isnan(v) or not 0 <= v <= 1 or cat in weights: no(f"SCORE_WEIGHTS {part!r}")
    weights[cat] = v; total += v
if abs(total - 1) > 1e-9: no(f"SCORE_WEIGHTS sum to {total}")
if os.path.lexists(os.path.join(d, "retired", suite)): no(f"suite {suite} is retired")
got = hashlib.sha256(regular(os.path.join(d, "instruction.md"), 1 << 20)).hexdigest()
if got != sha: no(f"instruction.md hashes to {got}, task.toml says {sha}")
tests = os.path.join(suites, tid, suite, "tests")
if not os.path.isdir(tests): no(f"no tests folder {tests}")
if not os.path.isfile(os.path.join(tests, "test.sh")): no("no test.sh")
if not os.path.lexists(os.path.join(tests, "manifest.json")): no("no manifest.json")
m = json.loads(regular(os.path.join(tests, "manifest.json"), 1 << 20))
if set(m) - {"schema", "suite", "scenarios"}: no("manifest.json has an unknown field")
if m.get("schema") != "ygg.suite/v1" or not re.fullmatch(suite_re, m.get("suite", "")) or not m.get("scenarios"): no("manifest.json is not a suite")
if m["suite"] != suite: no(f"manifest.json is of suite {m['suite']}, task.toml names {suite}")
for sc in m["scenarios"]:
    if sc.get("kind") == "fail-to-pass" and sc.get("category") not in weights: no(f"scenario {sc.get('id')!r} has no weight")
print(f"loads: {tid} {version} {sha}")
PY
}
# loads: task_loads for check, quiet when the task loads. The line is kept in $T/loads.
loads() { task_loads "$@" >"$T/loads" || { cat "$T/loads"; return 1; }; }

O="$T/odin"; mkdir -p "$O/testdata/smoke-grade/templates/notes"
printf 'name: smoke-grade\nleaves:\n  repos/notes: { description: the notes product, template: templates/notes, first_commit: [LICENSE] }\n' \
  >"$O/testdata/smoke-grade/pack.yaml"
printf 'licence\n' >"$O/testdata/smoke-grade/templates/notes/LICENSE"
printf 'old\n' >"$O/testdata/smoke-grade/templates/notes/OLD.md"
printf 'endpoints:\n  claude: {}\n  openrouter:\n    models:\n      # the example endpoints\n      qwen3.8-27b:\n        { as: qwen/qwen3.8-27b, context: 131072, output: 32768, price: { input: 0.10, output: 0.40 } }\n' \
  >"$O/testdata/smoke-grade/factory.real.example.yaml"
printf 'roles:\n  implementer: { agent: claude-code, model: sonnet }\n  reviewer: { agent: opencode, model: qwen3.8-27b }\nbudget:\n  per_run: { tokens: 400000, turns: 100, usd: 3 }\n  per_day: { tokens: 1000000, turns: 200, usd: 6 }\n' \
  >>"$O/testdata/smoke-grade/factory.real.example.yaml"
printf 'sandbox:\n  engine: @ENGINE@\n  mounts:\n    - { host: @FOLDER@, engine: @BIND@ }\ngrader: { tasks_dir: @TASKS@, suite_dir: @SUITES@ }\n' \
  >>"$O/testdata/smoke-grade/factory.real.example.yaml"
git -C "$O" init -q -b main
git -C "$O" add testdata
git -C "$O" -c user.name=t -c user.email=t@example.invalid commit -q -m odin
odin_sha="$(git -C "$O" rev-parse --short HEAD)"
D="$T/it"; mkdir -p "$D"
# The operator's config: its endpoints are used with --serve alone, and nothing else of it but the engine.
cat >"$D/factory.yaml" <<EOF2
mode: gated
endpoints:
  # the operator's own server
  home:
    url: http://127.0.0.1:8080/v1

    paid: false
    models: { glimmer: { context: 32768, output: 8192 } }
  openrouter:
    credential: { env: OPENROUTER_API_KEY }
    models:
      qwen3.8-27b: { as: qwen/qwen3.8-27b, context: 131072, output: 32768, price: { input: 0.10, output: 0.40 } }
serve: { default: [home] }
roles:
  planner: { agent: opencode, model: glimmer }
sandbox:
  engine: unix://$T/engine.sock
EOF2
printf 'CLAUDE_CODE_OAUTH_TOKEN=made-up-a\nOPENROUTER_API_KEY=made-up-b\n' >"$T/factory.env"
rargs=(--folder "$D" --tasks "$M" --odin "$O" --env "$T/factory.env" --dry-run)

# A fake ygg that accepts every verb, and a fake go whose build writes that same fake to the -o path.
mkdir -p "$T/pathbin" "$T/other" "$T/gobin"
printf '#!/usr/bin/env bash\nexit 0\n' >"$T/pathbin/ygg"
cp "$T/pathbin/ygg" "$T/other/ygg-custom"
cat >"$T/gobin/go" <<'EOF2'
#!/usr/bin/env bash
[ "$1" = env ] && [ "$2" = GOWORK ] && { printf '%s\n' "${GOWORK-}"; exit 0; }
[ "$1" = build ] && [ "$2" = -o ] && { printf '#!/usr/bin/env bash\nexit 0\n' >"$3"; chmod +x "$3"; exit 0; }
exit 1
EOF2
chmod +x "$T/pathbin/ygg" "$T/other/ygg-custom" "$T/gobin/go"
touch -d '2026-01-02 03:04:05' "$T/pathbin/ygg" "$T/other/ygg-custom"
BASEPATH="$PATH"

# Shared scaffold, made before any section so a section can run alone: work() and the PATH export the default
# run and later sections use, the planted-fault leaf the leaf and tail sections start from, and the brief note
# the note and tail sections use.
# The run's folder, from the line "smoke-real: made DIR".
old_free() { ! grep -q -E '^(credentials|models):|openrouter/|local/' "$1"; } # FILE has no block or name of the old config
gone() { # the run's folder is there, with no copy of the operator's endpoints
  [ -d "$(work)" ] && ! grep -r -q "home:" "$(work)" && [ ! -e "$(work)/factory.yaml" ] && has "removed $(work)/factory.yaml"
}
work() { sed -n 's/^smoke-real: made //p' "$T/out" | head -n 1; }
export PATH="$T/pathbin:$BASEPATH"
L="$T/leaf"; mkdir -p "$L/lib" "$L/.git"
printf 'licence\n' >"$L/LICENSE"; printf '# notes\n' >"$L/README.md"; printf 'listen(8080)\n' >"$L/server.js"
printf 'x\n' >"$L/lib/notes.js"; printf 'git\n' >"$L/.git/HEAD"
printf '#!/bin/sh\nexec node server.js\n' >"$L/start.sh"; chmod +x "$L/start.sh"
printf 'Scope: only add the health route.\n' >"$T/note.md"

if shard which; then
# --- a ygg from PATH
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a dry run with a ygg on PATH exits 0" test "$rc" -eq 0
check "it says the path of the ygg that runs" has "smoke-real: ygg: $T/pathbin/ygg"
check "it says the mtime of that binary" has "modified 2026-01-02"
check "it says no commit is known for a binary it did not build" has "odin commit unknown"
check "the line comes before the doctor" bash -c "grep -n 'smoke-real: ygg:' '$T/out' | head -n 1 | cut -d: -f1 | { read -r a; b=\$(grep -n 'ygg doctor on that config' '$T/out' | cut -d: -f1); [ \"\$a\" -lt \"\$b\" ]; }"

# --- YGG_CMD
PATH="$T/pathbin:$BASEPATH" YGG_CMD="$T/other/ygg-custom" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg
check "YGG_CMD wins over PATH and the line names it" has "smoke-real: ygg: $T/other/ygg-custom"
check "and does not name the PATH one" hasnt "$T/pathbin/ygg"

fi

if shard guard; then
# --- the stale-binary guard: a ygg from PATH must have build facts (ygg-build.sh) that name the HEAD of --odin
head12="$(git -C "$O" rev-parse --short=12 HEAD)"
facts() { printf 'format: 1\nodin: %s\nsha256: %s\n' "$2" "$(sha256sum "$1" | cut -d' ' -f1)" >"$1.build.txt"; } # BINARY ODIN_COMMIT
rargs_real=("${rargs[@]:0:${#rargs[@]}-1}") # the same without --dry-run; a refusal comes before anything runs
none_made() { [ -z "$(find "$D" -mindepth 1 -maxdepth 1 -name 'smoke-real-*' -newer "$T/out.mark" -print -quit)" ]; }
mark() { : >"$T/out.mark"; sleep 1; }
build_cmd="run: $(cd "$S" && pwd)/ygg-build.sh --yggdrasil $T" # the umbrella of --odin $O is $T
rm -f "$T/pathbin/ygg.build.txt"
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "guard: a dry run with a ygg with no build facts is not refused" test "$rc" -eq 0
check "guard: it prints STALE and says to run the build script" has "smoke-real: ygg guard: STALE: the ygg at $T/pathbin/ygg has no build facts"
check "guard: the dry run gives the whole build command and says it did not refuse" has "$build_cmd (a dry run: not refused)"
mark; PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs_real[@]}"
check "guard: a real run with no build facts is refused (exit 2)" test "$rc" -eq 2
check "guard: the refusal gives the whole build command and names --any-ygg" bash -c "grep -q -F '$build_cmd' '$T/out' && grep -q -F -- '--any-ygg' '$T/out'"
check "guard: nothing was made or run after the refusal" bash -c "! grep -q 'ygg doctor on that config' '$T/out' && ! grep -q 'smoke-real: made' '$T/out'"
check "guard: no smoke folder was made" none_made
facts "$T/pathbin/ygg" 000000000000
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs_real[@]}"
check "guard: a binary built from another commit is refused" test "$rc" -eq 2
check "guard: the refusal names both commits" has "built from odin 000000000000, but the checkout $O is at $head12"
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg
check "guard: --any-ygg passes a stale binary" test "$rc" -eq 0
check "guard: and says it skipped the check" has "smoke-real: ygg guard: skipped (--any-ygg)"
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs_real[@]}" --any-ygg
check "guard: a real run with --any-ygg and a stale binary runs, and says it skipped the check" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: skipped (--any-ygg)' '$T/out' && grep -q 'the run ended with exit code 0' '$T/out'"
facts "$T/pathbin/ygg" "$head12"
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "guard: a binary built from odin's HEAD passes" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: ok' '$T/out'"
check "guard: and the ygg line names the commit it was built from" has "built from odin $head12 (build facts)"
cp "$T/pathbin/ygg" "$T/ygg.keep"; printf '# rebuilt by hand\n' >>"$T/pathbin/ygg"
PATH="$T/pathbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs_real[@]}"
check "guard: a binary changed after its facts were written is refused" bash -c "[ $rc -eq 2 ] && grep -q 'is not the binary ygg-build.sh wrote' '$T/out'"
mv "$T/ygg.keep" "$T/pathbin/ygg"
# A ygg on PATH that is a link: the facts are read beside its target, where ygg-build.sh writes them.
mkdir -p "$T/linkbin" "$T/realbin"; cp "$T/pathbin/ygg" "$T/realbin/ygg"; ln -s "$T/realbin/ygg" "$T/linkbin/ygg"
facts "$T/realbin/ygg" "$head12"
PATH="$T/linkbin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs_real[@]}"
check "guard: a link on PATH passes on the facts beside its target" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: ok: the ygg at $T/realbin/ygg' '$T/out' && grep -q -F 'built from odin $head12 (build facts)' '$T/out'"
rm -rf "$T/linkbin" "$T/realbin"
# YGG_CMD, one executable file, is guarded as the ygg from PATH is, by the facts beside it.
rm -f "$T/other/ygg-custom.build.txt"
PATH="$T/pathbin:$BASEPATH" YGG_CMD="$T/other/ygg-custom" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "guard: a YGG_CMD with no build facts is STALE in a dry run" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: STALE: the ygg at $T/other/ygg-custom has no build facts' '$T/out'"
mark
PATH="$T/pathbin:$BASEPATH" YGG_CMD="$T/other/ygg-custom" run "$S/ygg-smoke-real.sh" "${rargs_real[@]}"
check "guard: a real run with a stale YGG_CMD is refused (exit 2), and makes nothing" bash -c "[ $rc -eq 2 ] && grep -q -F '$build_cmd' '$T/out'" && check "guard: and no smoke folder was made for it" none_made
PATH="$T/pathbin:$BASEPATH" YGG_CMD="$T/other/ygg-custom" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg
check "guard: --any-ygg skips a stale YGG_CMD and says so" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: skipped (--any-ygg)' '$T/out'"
facts "$T/other/ygg-custom" "$head12"
PATH="$T/pathbin:$BASEPATH" YGG_CMD="$T/other/ygg-custom" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "guard: a YGG_CMD built from odin's HEAD passes" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: ok: the ygg at $T/other/ygg-custom' '$T/out'"
rm -f "$T/other/ygg-custom.build.txt"
PATH="$T/pathbin:$BASEPATH" YGG_CMD="$T/other/ygg-custom --extra" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "guard: a YGG_CMD of several words is used unchecked, and the script says so" bash -c "[ $rc -eq 0 ] && grep -q -F 'smoke-real: ygg guard: YGG_CMD ($T/other/ygg-custom --extra) is not one executable file: it is used without checking' '$T/out'"
PATH="$T/gobin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "guard: a build from --odin is not guarded" bash -c "[ $rc -eq 0 ] && ! grep -q 'ygg guard' '$T/out'"
rm -f "$T/pathbin/ygg.build.txt"

fi

if shard build; then
# --- no ygg: built from --odin, clean tree
PATH="$T/gobin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a build from --odin exits 0" test "$rc" -eq 0
check "the line names the built binary" has "/bin/ygg"
check "the line names the odin commit" has "built from $O at commit $odin_sha"
check "a clean tree is said to be clean" has "tree clean"

# --- no ygg: built from --odin, dirty tree
printf 'x\n' >"$O/untracked.txt"
PATH="$T/gobin:$BASEPATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a dirty odin tree is said to be dirty" has "tree DIRTY"

# --- the go.work file of the build (B-111)
PATH="$T/gobin:$BASEPATH" GOWORK="$T/ws/go.work" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a build with GOWORK set names the go.work file" has "go.work: $T/ws/go.work"
PATH="$T/gobin:$BASEPATH" GOWORK=off run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a build with GOWORK=off says no go.work" has "go.work: no go.work"
PATH="$T/gobin:$BASEPATH" GOWORK='' run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a build that finds no go.work says no go.work" has "go.work: no go.work"
PATH="$T/pathbin:$BASEPATH" GOWORK="$T/ws/go.work" run "$S/ygg-smoke-real.sh" "${rargs[@]}"
check "a ygg that was not built says nothing about go.work" hasnt "go.work"

fi

if shard default; then
# --- the default run: odin's pack, the empty template, the example's implementer (B-109, B-110)
run "$S/ygg-smoke-real.sh" "${rargs[@]}"
W="$(work)"
check "a default run uses odin's pack as the graph" has "--graph '$O/testdata/smoke-grade'"
check "a default run copies no pack" test ! -e "$W/pack"
check "a default run's start.sh runs the leaf's start.sh as a program" grep -q -F 'exec ./start.sh' "$W/project/start.sh"
check "a default run keeps the example's implementer" grep -q -F 'implementer: { agent: claude-code, model: sonnet }' "$W/factory.yaml"
check "a default run prints the implementer" has "smoke-real: the implementer: { agent: claude-code, model: sonnet }"
check "a default run says nothing about the repair path" hasnt "repair"

fi

if shard clip; then
# --- --clip: the whole report.txt goes to the clipboard after the run, with the desktop clipboard tool (B-111, B-109)
mkdir -p "$T/clipbin"; printf '#!/bin/sh\ncat >/dev/null\n' >"$T/clipbin/wl-copy"; chmod +x "$T/clipbin/wl-copy"
WAYLAND_DISPLAY=wayland-0 PATH="$T/clipbin:$PATH" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --clip
check "a dry run with --clip and wl-copy exits 0" test "$rc" -eq 0
check "it says report.txt goes to the clipboard after the run" has "smoke-real: after the run: report.txt is copied to the clipboard with wl-copy"
run env -u WAYLAND_DISPLAY -u DISPLAY "$S/ygg-smoke-real.sh" "${rargs[@]}" --clip
check "a dry run with --clip and no desktop session still exits 0" test "$rc" -eq 0
check "it says --clip needs wl-copy or xclip" has "smoke-real: --clip needs wl-copy or xclip; the report will be in report.txt only"
check "the evidence script never gets --clip" bash -c "! grep -q -E 'ygg-evidence\.sh.*(--clip|clip\[)' '$S/ygg-smoke-real.sh'"

fi

if shard leaf; then
# --- --from-leaf: the run starts from a planted-fault leaf (B-109)
cp "$O/testdata/smoke-grade/pack.yaml" "$T/pack.before"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --from-leaf "$L"
W="$(work)"
check "a dry run from a leaf exits 0" test "$rc" -eq 0
check "it says which leaf the run starts from" has "smoke-real: the leaf repos/notes starts from $L"
check "the graph is the run's own copy of the pack" has "--graph '$W/pack'"
check "the copy's template holds the leaf's files" cmp -s "$L/server.js" "$W/pack/templates/notes/server.js"
check "and its nested files" cmp -s "$L/lib/notes.js" "$W/pack/templates/notes/lib/notes.js"
check "but not its .git" test ! -e "$W/pack/templates/notes/.git"
check "the old template's files are gone" bash -c "[ \"\$(ls '$W/pack/templates/notes' | tr '\n' ' ')\" = 'LICENSE README.md lib server.js start.sh ' ]"
check "every leaf file is in the first commit" grep -q -F 'first_commit: [LICENSE, README.md, lib/notes.js, server.js, start.sh]' "$W/pack/pack.yaml"
check "the rest of the pack line stays" grep -q -F 'repos/notes: { description: the notes product, template: templates/notes, first_commit:' "$W/pack/pack.yaml"
check "odin's own pack is not changed" cmp -s "$T/pack.before" "$O/testdata/smoke-grade/pack.yaml"
check "start.sh runs the leaf's start.sh as a program when it is executable" grep -q -F 'if [ -x ./start.sh ]; then exec ./start.sh; else exec sh ./start.sh; fi' "$W/project/start.sh"
# The wrapper itself, run against a leaf start.sh with and without the x bit (odin writes first-commit files 0644).
mkdir -p "$T/app/repos/notes"; cp "$W/project/start.sh" "$T/app/start.sh"
printf '#!/bin/sh\necho started\n' >"$T/app/repos/notes/start.sh"; chmod 644 "$T/app/repos/notes/start.sh"
check "the wrapper runs a 0644 start.sh with sh" bash -c "[ \"\$('$T/app/start.sh')\" = started ]"
printf '#!/usr/bin/env bash\n[[ -n x ]] && echo bash-started\n' >"$T/app/repos/notes/start.sh"; chmod 755 "$T/app/repos/notes/start.sh"
check "the wrapper runs an executable start.sh by its own shebang" bash -c "[ \"\$('$T/app/start.sh')\" = bash-started ]"
check "a run from a leaf says it checks the repair path after the run" has "smoke-real: after the run: ygg-repair-path.sh checks the repair path in the run's ledger (--from-leaf)"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --from-leaf "$L" --build
check "the dry run names the sandbox build on the copy" has "--realm '$(work)/pack'"

run "$S/ygg-smoke-real.sh" "${rargs[@]}" --from-leaf "$T/no-such-leaf"
check "a missing leaf folder is refused" test "$rc" -eq 2
check "and named" has "no leaf folder at $T/no-such-leaf"
L2="$T/leaf-odd"; mkdir -p "$L2"; printf 'x\n' >"$L2/a b.js"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --from-leaf "$L2"
check "a leaf file name that needs quoting in YAML is refused" test "$rc" -eq 2
check "and named" has "a b.js"
L3="$T/leaf-empty"; mkdir -p "$L3/.git"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --from-leaf "$L3"
check "a leaf with no files is refused" test "$rc" -eq 2

fi

if shard implementer; then
# --- --implementer: the implementer role of the run's factory.yaml (B-110)
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --implementer opencode:qwen3.8-27b
W="$(work)"
check "a dry run with another implementer exits 0" test "$rc" -eq 0
check "the run's factory.yaml has that implementer" grep -q -E '^  implementer: \{ agent: opencode, model: qwen3\.8-27b \}' "$W/factory.yaml"
check "it has one implementer line" test "$(grep -c 'implementer:' "$W/factory.yaml")" -eq 1
check "and nothing of the old form is there (--implementer)" old_free "$W/factory.yaml"
check "the reviewer is not changed" grep -q -F 'reviewer: { agent: opencode, model: qwen3.8-27b }' "$W/factory.yaml"
check "it prints the implementer" has "smoke-real: the implementer: { agent: opencode, model: qwen3.8-27b }"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --implementer claude-code:opus
check "claude-code with another model is accepted" grep -q -F 'implementer: { agent: claude-code, model: opus }' "$(work)/factory.yaml"
# B-500: pi takes the places opencode has
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --implementer pi:qwen3.8-27b
check "a pi implementer: exit 0" test "$rc" -eq 0
check "the run's factory.yaml has the pi implementer" grep -q -E '^  implementer: \{ agent: pi, model: qwen3\.8-27b \}' "$(work)/factory.yaml"
check "it prints the pi implementer" has "smoke-real: the implementer: { agent: pi, model: qwen3.8-27b }"
for bad in opencode qwen opencode: :sonnet scripted:x gemini:x opencode:openrouter/qwen/qwen3.8-27b opencode:local/glimmer 'opencode:a b' 'claude-code:a}'; do
  run "$S/ygg-smoke-real.sh" "${rargs[@]}" --implementer "$bad"
  check "--implementer '$bad' is refused" test "$rc" -eq 2
done
check "a refusal says what is allowed" has "--implementer is AGENT:MODEL"
check "and names the three agents, and --serve for the place" bash -c 'grep -q "claude-code, opencode or pi" "$1" && grep -q -e "--serve" "$1"' _ "$T/out"
check "the run has no --serve when none is given" hasnt "--serve '"

fi

if shard serve; then
# --- --serve: which of the operator's own endpoints serve the run (model-endpoints T041)
run "$S/ygg-smoke-real.sh" "${rargs[@]}"
W="$(work)"
check "without --serve the endpoints are the example's" bash -c 'grep -q "# the example endpoints" "$1" && ! grep -q home: "$1"' _ "$W/factory.yaml"
check "and the caps are the example's, dollars too" grep -q -x '  per_run: { tokens: 400000, turns: 100, usd: 3 }' "$W/factory.yaml"
check "and nothing of the old form is there" old_free "$W/factory.yaml"

# A fake ygg that keeps its arguments and refuses a place that it does not know, as ygg run --dry-run does.
# Before the answer it keeps the config, which the script removes at the end of a dry run with --serve.
cat >"$T/other/ygg-places" <<EOF2
#!/usr/bin/env bash
echo "\$*" >>"$T/args"
case "\$*" in
  *"--serve nowhere"*) echo "ygg: --serve: no such endpoint" >&2; exit 2 ;;
  *--dry-run*)
    prev=""; for a in "\$@"; do [ "\$prev" != --config ] || { cp -p "\$a" "$T/dry.yaml"; grep -r -l "home:" "\${a%/*}" >"$T/dry.has"; }; prev="\$a"; done
    echo "  build  opencode  glimmer  home" ;;
esac
EOF2
chmod +x "$T/other/ygg-places"
: >"$T/args"
YGG_CMD="$T/other/ygg-places" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg --implementer opencode:glimmer --serve home,openrouter
W="$(work)"
check "a dry run with --serve exits 0" test "$rc" -eq 0
check "the config has the implementer by its name in the config" grep -q -x '  implementer: { agent: opencode, model: glimmer } # set by ygg-smoke-real.sh --implementer' "$T/dry.yaml"
check "the endpoints are the operator's, whole, with no comment line" bash -c 'own() { awk "/^[a-z]/ { on = /^endpoints:/ } on" "$1"; }; [ -n "$(own "$2")" ] && diff <(own "$1" | grep -v -E "^ *(#|$)") <(own "$2" | grep -v -E "^ *(#|$)") && ! own "$2" | grep "the operator.s own server"' _ "$D/factory.yaml" "$T/dry.yaml"
check "once, and the example's are gone" bash -c '[ "$(grep -c "^endpoints:" "$1")" = 1 ] && ! grep -q "# the example endpoints" "$1"' _ "$T/dry.yaml"
check "nothing else of the operator's config is taken" bash -c '! grep -q -E "^serve:|planner|gated" "$1"' _ "$T/dry.yaml"
check "the example's reviewer and caps stay" bash -c 'grep -q "reviewer: { agent: opencode, model: qwen3.8-27b }" "$1" && grep -q "usd: 3" "$1"' _ "$T/dry.yaml"
check "and nothing of the old form is there (--serve and --implementer)" old_free "$T/dry.yaml"
check "the copy is the operator's to read alone" test "$(stat -c %a "$T/dry.yaml")" = 600
check "no other file has the block" bash -c '[ "$(cat "$1")" = "$2/factory.yaml" ]' _ "$T/dry.has" "$W"
check "a dry run keeps no copy of the endpoints, and says so" bash -c '[ ! -e "$2/factory.yaml" ] && ! grep -r -q "home:" "$2" && grep -q -F "the endpoints are those of $1/factory.yaml: change them there. The copy in $2/factory.yaml (mode 600) goes when this dry run ends" "$3" && grep -q -F "removed $2/factory.yaml" "$3"' _ "$D" "$W" "$T/out"
YGG_CMD="$T/other/ygg-places" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg --serve home
check "nothing of the old form is there with --serve alone" old_free "$T/dry.yaml"
YGG_CMD="$T/other/ygg-places" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg --implementer opencode:glimmer --serve home,openrouter
check "the run that it would start has --serve" has "--disposable-clone --serve 'home,openrouter'"
check "the dry run asks ygg who does each step and where, and prints it" bash -c 'grep -q -e "^run --project .*--serve home,openrouter --dry-run$" "$1" && grep -q "build  opencode  glimmer  home" "$2"' _ "$T/args" "$T/out"
YGG_CMD="$T/other/ygg-places" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg --serve nowhere
check "a place that ygg refuses ends the dry run with exit 2" test "$rc" -eq 2
check "and the copy is gone, and it says so" gone
# doctor refuses the config
printf '#!/usr/bin/env bash\n[ "$1" != doctor ] || { echo "ERROR config: made up"; exit 1; }\n' >"$T/other/ygg-refuses"; chmod +x "$T/other/ygg-refuses"
YGG_CMD="$T/other/ygg-refuses" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg --serve home
check "a config that doctor refuses: exit 2, and the copy is gone" eval '[ "$rc" -eq 2 ] && gone'
YGG_CMD="$T/other/ygg-refuses" run "$S/ygg-smoke-real.sh" "${rargs[@]}" --any-ygg
check "without --serve nothing of the operator's is in it, and it stays" test -f "$(work)/factory.yaml"
printf 'default: [home]\n' >"$T/places.yaml"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --serve "$T/places.yaml"
check "--serve takes a run file" has "--serve '$T/places.yaml'"
before="$(find "$D" -maxdepth 1 -name 'smoke-real-*' | wc -l)"
none_new() { test "$(find "$D" -maxdepth 1 -name 'smoke-real-*' | wc -l)" -eq "$before"; }
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --serve "$T/no-such.yaml"
check "a run file that is missing is refused, by name" bash -c '[ "$1" -eq 2 ] && grep -q "no run file at $2" "$3"' _ "$rc" "$T/no-such.yaml" "$T/out"
for bad in '' "home'; touch $T/ran; '" 'a b'; do
  run "$S/ygg-smoke-real.sh" "${rargs[@]}" --serve "$bad"
  check "--serve '$bad' is refused" test "$rc" -eq 2
done
check "and no word of it was run" test ! -e "$T/ran"
D2="$T/it-plain"; mkdir -p "$D2"; printf 'sandbox:\n  engine: unix://%s/engine.sock\n' "$T" >"$D2/factory.yaml"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --folder "$D2" --serve home
check "--serve with no endpoints in the operator's config is refused, and says where they belong" bash -c '[ "$1" -eq 2 ] && grep -q "$2/factory.yaml has no endpoints" "$3"' _ "$rc" "$D2" "$T/out"
check "and each refusal made nothing" bash -c '[ -z "$(find "$1" -name "smoke-real-*")" ]' _ "$D2"
check "and nothing in the other folder" none_new
D4="$T/it-several"; mkdir -p "$D4"; sed 's|^    paid: false|    credential:\n      command:\n      - sh\n      - "-c\n        # b"|' "$D/factory.yaml" >"$D4/factory.yaml"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --folder "$D4" --serve home
check "--serve with a command of two lines is refused, with the line and what to write" bash -c '[ "$1" -eq 2 ] && grep -q "$2/factory.yaml: line 10: it can be a text of several lines: write it" "$3" && [ -z "$(find "$2" -name "smoke-real-*")" ]' _ "$rc" "$D4" "$T/out"
D3="$T/it-link"; mkdir -p "$D3" "$T/arepo"; git init -q "$T/arepo"; cp "$D/factory.yaml" "$T/arepo/factory.yaml"; ln -s "$T/arepo/factory.yaml" "$D3/factory.yaml"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --folder "$D3" --serve home
check "--serve with a factory.yaml that is a link into a repository is refused, with the reason" bash -c '[ "$1" -eq 2 ] && grep -q "$2/factory.yaml: it is in a git repository" "$3"' _ "$rc" "$D3" "$T/out"
check "and it made nothing" bash -c '[ -z "$(find "$1" -name "smoke-real-*")" ]' _ "$D3"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --folder "$D3"
check "without --serve it takes no endpoints, so the link is no fault" test "$rc" -eq 0
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --no-such-flag
check "the usage says where --serve takes the endpoints from" has "WHERE: names of the endpoints in your DIR/factory.yaml"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --models "$T/places.yaml"
check "--models is gone" test "$rc" -eq 2

fi

if shard note; then
# --- --brief-note: the brief is the note, a blank line, then the task's instruction (B-109). A changed brief is
# another task version, so the run builds and is graded against a derived copy of the task in the run's folder.
mkdir -p "$T/suites0/smoke-notes/v1"; cp -r "$M/smoke-notes/sample-suite/tests" "$T/suites0/smoke-notes/v1/tests"
check "the made-up task loads with its suite" loads "$M" "$T/suites0" smoke-notes
cp -r "$M" "$T/mimir.before"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --brief-note "$T/note.md"
W="$(work)"
DT="$W/tasks/smoke-notes"
noted="$(printf 'Scope: only add the health route.\n\n# brief')"
check "a dry run with a note exits 0" test "$rc" -eq 0
check "the derived task folder exists" test -d "$DT"
check "its instruction.md is the note, a blank line, the instruction" bash -c "[ \"\$(cat '$DT/instruction.md')\" = '$noted' ]"
check "it keeps the task's other files" cmp -s "$M/smoke-notes/environment/Dockerfile" "$DT/environment/Dockerfile"
check "and its sample suite" cmp -s "$M/smoke-notes/sample-suite/tests/manifest.json" "$DT/sample-suite/tests/manifest.json"
noted_sha="$(sha256sum "$DT/instruction.md" | cut -d' ' -f1)"
check "its brief_sha256 is the SHA-256 of the noted instruction.md" grep -q -x -F "brief_sha256 = \"$noted_sha\"" "$DT/task.toml"
check "its version is the derived version" grep -q -x -F 'version = "1.0.1000"' "$DT/task.toml"
check "the rest of task.toml stays" bash -c "diff <(grep -v -E '^(version|brief_sha256) = |^# ' '$M/smoke-notes/task.toml') <(grep -v -E '^(version|brief_sha256) = |^# ' '$DT/task.toml')"
check "task.toml says it is derived, and from what" grep -q -F '# A derived version of smoke-notes 1.0.0, made by ygg-smoke-real.sh --brief-note' "$DT/task.toml"
check "the derived task loads as odin's loader would" loads "$W/tasks" "$W/suites" smoke-notes
check "the loader line names the new version and hash" grep -q -x -F "loads: smoke-notes 1.0.1000 $noted_sha" "$T/loads"
# The check is not vacuous: the original task.toml with the noted brief does not load.
mkdir -p "$T/tampered/smoke-notes"; cp -r "$DT/." "$T/tampered/smoke-notes/"; cp "$M/smoke-notes/task.toml" "$T/tampered/smoke-notes/task.toml"
task_loads "$T/tampered" "$W/suites" smoke-notes >"$T/loads"
check "the original task.toml with the noted brief does not load" grep -q -F "does not load: instruction.md hashes to $noted_sha, task.toml says $brief0" "$T/loads"
check "ygg run gets the derived task's instruction.md" has "--brief '$DT/instruction.md'"
check "factory.yaml's tasks_dir is the run's tasks folder" grep -q -F "tasks_dir: $W/tasks" "$W/factory.yaml"
check "factory.yaml's suite_dir stays the run's suites folder" grep -q -F "suite_dir: $W/suites" "$W/factory.yaml"
check "no separate brief.md is made" test ! -e "$W/brief.md"
check "the real instruction file is not the brief" hasnt "--brief '$M/smoke-notes/instruction.md'"
check "mimir is not changed" diff -r "$T/mimir.before" "$M"
check "it says which note was used" has "smoke-real: the brief note: $T/note.md"
check "it says the task is a derived version, with its version and hash" has "smoke-real: the task is a derived version: smoke-notes 1.0.1000 (from 1.0.0), brief_sha256 $noted_sha, in $DT"
printf 'Scope: no newline at the end' >"$T/note-nonl.md"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --brief-note "$T/note-nonl.md"
check "a note without a final newline still has a blank line before the instruction" bash -c "[ \"\$(cat '$(work)/tasks/smoke-notes/instruction.md')\" = \"\$(printf 'Scope: no newline at the end\n\n# brief')\" ]"
run "$S/ygg-smoke-real.sh" "${rargs[@]}"
W="$(work)"
check "without a note ygg run gets the instruction file" has "--brief '$M/smoke-notes/instruction.md'"
check "and tasks_dir is the task checkout" grep -q -F "tasks_dir: $M" "$W/factory.yaml"
check "and no tasks folder is made" test ! -e "$W/tasks"
check "and no brief.md is made" test ! -e "$W/brief.md"
check "and no note is named" hasnt "the brief note"
check "and no derived version is named" hasnt "derived"
# A task.toml the note cannot derive from is refused: no version, two version lines, a version not of the form 1.2.3.
for bad in nover twover badver nosha; do
  B="$T/mimir-$bad"; cp -r "$M" "$B"
  case "$bad" in
    nover) sed -i '/^version = /d' "$B/smoke-notes/task.toml" ;;
    twover) printf '[other]\nversion = "2.0.0"\n' >>"$B/smoke-notes/task.toml" ;;
    badver) sed -i 's/^version = .*/version = "1.0"/' "$B/smoke-notes/task.toml" ;;
    nosha) sed -i '/^brief_sha256 = /d' "$B/smoke-notes/task.toml" ;;
  esac
  run "$S/ygg-smoke-real.sh" --folder "$D" --tasks "$B" --odin "$O" --env "$T/factory.env" --dry-run --brief-note "$T/note.md"
  check "a task.toml with $bad is refused with a note" test "$rc" -eq 2
  check "and the refusal names task.toml ($bad)" has "task.toml"
done
run "$S/ygg-smoke-real.sh" --folder "$D" --tasks "$T/mimir-nover" --odin "$O" --env "$T/factory.env" --dry-run
check "without a note that task.toml is not read for a version" test "$rc" -eq 0
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --brief-note "$T/no-such-note.md"
check "a missing note is refused" test "$rc" -eq 2
check "and named" has "no brief note at $T/no-such-note.md"
: >"$T/note-empty.md"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --brief-note "$T/note-empty.md"
check "an empty note is refused" test "$rc" -eq 2
printf ' \n\n' >"$T/note-blank.md"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --brief-note "$T/note-blank.md"
check "a note of blanks is refused" test "$rc" -eq 2
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --brief-note
check "--brief-note without a file is a usage error" test "$rc" -eq 2

# The shipped note for P4 (the leaf whose fault is in the owner check of remove).
check "P4-note.md exists" test -s "$S/testdata/reviewer-bench/P4-note.md"
check "P4-note.md asks for GET /api/health" grep -q -F 'GET /api/health' "$S/testdata/reviewer-bench/P4-note.md"
check "P4-note.md says nothing of deletion, owners or review" bash -c "! grep -q -i -E 'delet|remove|owner|review|fault|bug' '$S/testdata/reviewer-bench/P4-note.md'"

fi

if shard nofile; then
# --- the credentials file is optional: a whole run, with a fake ygg under $T that says what it was given.
CY="$T/credygg/ygg"; mkdir -p "$T/credygg"
cat >"$CY" <<'EOF2'
#!/usr/bin/env bash
echo "$1 ${2:-}: ${CLAUDE_CODE_OAUTH_TOKEN:+claude}${OPENROUTER_API_KEY:+ openrouter}" >>"$FAKE_CRED_LOG"
# With FAKE_DOCTOR, doctor answers as odin's checkCredentials does (internal/cli/doctor.go), for the two credentials.
if [ "$1" = doctor ] && [ -n "${FAKE_DOCTOR:-}" ]; then
  for c in claude:CLAUDE_CODE_OAUTH_TOKEN openrouter:OPENROUTER_API_KEY; do
    n="${c#*:}"
    printf '%-5s %s: %s\n' OK "endpoints.${c%%:*}.credential" "from the environment ($n), the weakest source"
    [ -n "${!n:-}" ] || printf '%-5s %s: %s\n' WARN "endpoints.${c%%:*}.credential" "$n is not set"
  done
  printf '%-5s %s: %s\n' WARN models "the made-up default model is not set"
fi
if [ "$1 ${2:-}" = 'run --project' ]; then
  while [ $# -gt 0 ]; do [ "$1" = --project ] && proj="$2"; shift; done
  mkdir -p "$proj/.factory/runs/r1"; printf '{"seq":1,"event":"run_finished"}\n' >"$proj/.factory/runs/r1/ledger.jsonl"
fi
exit 0
EOF2
chmod +x "$CY"
cargs=(--folder "$D" --tasks "$M" --odin "$O" --any-ygg)
printf 'CLAUDE_CODE_OAUTH_TOKEN=made-up-a\n' >"$T/env-claude"
started() { grep -q -x 'run --project: ' "$T/cred.log" && ! grep -q -E 'claude|openrouter' "$T/cred.log"; }
: >"$T/cred.log"
YGG_CMD="$CY" FAKE_CRED_LOG="$T/cred.log" run "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/none.env" --build
check "runs with no credentials file" test "$rc" -eq 0
check "no file: nothing is said of it" hasnt "none.env"
check "no file: the run is started, with no credential" started
: >"$T/cred.log"
YGG_HOME="$T/empty-home" YGG_CMD="$CY" FAKE_CRED_LOG="$T/cred.log" run "$S/ygg-smoke-real.sh" "${cargs[@]}"
check "runs with no credentials file at the default place" test "$rc" -eq 0
check "and the run is started" started
printf 'OTHER=1\n' >"$T/env-other"
run "$S/ygg-smoke-real.sh" "${rargs[@]}" --env "$T/env-other"
check "a file that names no credential is not refused" test "$rc" -eq 0
: >"$T/cred.log"
YGG_CMD="$CY" FAKE_CRED_LOG="$T/cred.log" run "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/factory.env"
check "with a file, the run has its credentials" grep -q -x 'run --project: claude openrouter' "$T/cred.log"
check "the doctor before the run has them too, so it sees what the run will see" test "$(head -n 1 "$T/cred.log")" = 'doctor --project: claude openrouter'
check "no value of the file is printed" bash -c "! grep -q made-up- '$T/out'"
# What doctor says of the credentials decides whether the run starts.
unspent() { ! grep -q '^run --project' "$T/cred.log" && ! grep -q '^sandbox' "$T/cred.log"; }
creds() { : >"$T/cred.log"; FAKE_DOCTOR=1 YGG_CMD="$CY" FAKE_CRED_LOG="$T/cred.log" run "$@"; }
creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/factory.env"
check "a file with the credentials: doctor does not say that one is not set, and the run starts" bash -c '[ "$1" -eq 0 ] && ! grep -q "_[A-Z]* is not set" "$2" && grep -q "^run --project" "$3"' _ "$rc" "$T/out" "$T/cred.log"
creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/factory.env" --dry-run
check "a dry run with that file: not loaded, not refused, and it says why doctor names them" bash -c '[ "$1" -eq 0 ] && grep -q "a dry run does not load the credentials file, so" "$2" && grep -q -x "doctor --project: " "$3"' _ "$rc" "$T/out" "$T/cred.log"
creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/none.env" --dry-run
check "a dry run with a credential in no source: refused" bash -c '[ "$1" -eq 2 ] && grep -q "not set: endpoints.claude.credential" "$2"' _ "$rc" "$T/out"
creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/none.env" --build
check "a credential in no source: refused (exit 2) before the build and the run" bash -c '[ "$1" -eq 2 ]' _ "$rc"
check "and nothing was started" unspent
check "and the message names each credential" has "not set: endpoints.claude.credential (CLAUDE_CODE_OAUTH_TOKEN), endpoints.openrouter.credential (OPENROUTER_API_KEY)"
creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/env-claude"
check "a file without one of them: refused, only that one is named, and no value is shown" bash -c '[ "$1" -eq 2 ] && grep -q "not set: endpoints.openrouter.credential (OPENROUTER_API_KEY);" "$2" && ! grep -q made-up- "$2"' _ "$rc" "$T/out"
check "and nothing was started (a file)" unspent
OPENROUTER_API_KEY=made-up-shell creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/env-claude"
check "the other one in the shell: the run starts, and no value is shown" bash -c '[ "$1" -eq 0 ] && grep -q "^run --project: claude openrouter" "$2" && ! grep -q made-up- "$3"' _ "$rc" "$T/cred.log" "$T/out"
# With --serve, only ygg run knows which of these endpoints a step needs, and it refuses before the first session.
creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/env-claude" --serve claude,home
check "with --serve, one that is not set is left to ygg run, and the script says so" bash -c '[ "$1" -eq 0 ] && grep -q "not set: endpoints.openrouter.credential (OPENROUTER_API_KEY): ygg run refuses" "$2" && grep -q "^run --project" "$3"' _ "$rc" "$T/out" "$T/cred.log"
# A file that does not load, or that leaves the shell, never passes for a doctor that found nothing.
printf 'CLAUDE_CODE_OAUTH_TOKEN=made-up-a (\n' >"$T/env-broken"
printf 'CLAUDE_CODE_OAUTH_TOKEN=made-up-a\nexit 0\n' >"$T/env-exit"
for c in broken exit; do
  creds "$S/ygg-smoke-real.sh" "${cargs[@]}" --env "$T/env-$c"
  check "a file that does not load ($c): refused, the file is named, no value is shown" bash -c '[ "$1" -eq 2 ] && grep -q "credentials file $3 could not be loaded; nothing was spent" "$2" && ! grep -q made-up- "$2"' _ "$rc" "$T/out" "$T/env-$c"
  check "and nothing was started ($c)" unspent
done

fi

if shard tail; then
# --- the run's tail, without --dry-run: the repair path and --clip (B-109, B-111)
# A non-dry run reaches the code after `ygg run`. run_real refuses unless every guard holds: YGG_CMD is an
# executable under this test's temp folder, the engine check is off, and the folder and the credentials file are the
# test's own (dummy values). No later edit can make it reach a real or built ygg, or the founder's credentials.
run_real() {
  case "${YGG_CMD:-}" in "$T"/*) ;; *) echo "FAIL run_real refused: YGG_CMD '${YGG_CMD:-}' is not under $T"; fail=1; return 1 ;; esac
  [ -x "$YGG_CMD" ] || { echo "FAIL run_real refused: $YGG_CMD is not executable"; fail=1; return 1; }
  [ "${YGG_ENGINE_CHECK:-}" = 0 ] || { echo "FAIL run_real refused: YGG_ENGINE_CHECK is not 0"; fail=1; return 1; }
  # The fake is one executable file, so the guard checks it: --any-ygg, since these cases are not about the guard.
  run "$S/ygg-smoke-real.sh" --folder "$D" --tasks "$M" --odin "$O" --env "$T/factory.env" --any-ygg "$@"
}
# The fake ygg: doctor and status exit 0; run writes a made-up ledger with one finding raised, fixed and closed.
FY="$T/fakeygg/ygg"; mkdir -p "$T/fakeygg"
cat >"$FY" <<'EOF2'
#!/usr/bin/env bash
case "${1:-} ${2:-}" in "run --"* | "run approve" | "run reject" | "run resume" | "run retry") [ -z "${STDIN_LOG:-}" ] || { t=none; [ ! -t 0 ] || t=tty; echo "$2 $t" >>"$STDIN_LOG"; } ;; esac
# What the real ygg prints for the two commands the evidence and the repair path use (B-522): the report of a run
# (`ygg run report ID --redact`) and the ledger's figures (`ygg view metrics --ledger L`).
case "$1 ${2:-}" in
  "run report") printf '# ygg evidence: run %s\n\n## status\n\nstatus:   done\n' "$3"; exit 0 ;;
  "view metrics")
    echo "ygg-cost: 0 session line(s): 0 tokens in, 0 out, 0 cache read, 0 turns"
    echo "ygg-cost: cost \$0.0000"
    if grep -q finding_closed "$4"; then
      echo "repair path: finding raised, fixed, closed (finding F1 on node build)"
      echo "repair path: 1 finding(s) raised, 1 fixed, 1 closed"
    else
      exit 1
    fi
    exit 0 ;;
esac
[ "$1" = run ] || exit 0
[ -z "${FAKE_SAYS:-}" ] || echo "$FAKE_SAYS"
[ -z "${FAKE_REFUSES:-}" ] || exit 2
while [ $# -gt 0 ]; do [ "$1" = --project ] && project="$2"; [ "$1" = --brief ] && brief="$2"; shift; done
d="$project/.factory/runs/20260101-000000-abcdef"; mkdir -p "$d"
{
  echo '{"seq":1,"event":"run_started","ygg.run.id":"20260101-000000-abcdef"}'
  echo '{"seq":2,"event":"node_finished","ygg.node.id":"build","ygg.attempt":1}'
  echo '{"seq":3,"event":"finding_raised","ygg.node.id":"build","ygg.attempt":1,"ygg.finding.id":"F1","ygg.finding.source":"review","ygg.note":"server.js:3: the port is 8080"}'
  echo '{"seq":4,"event":"node_finished","ygg.node.id":"build","ygg.attempt":2}'
  echo '{"seq":5,"event":"finding_closed","ygg.node.id":"build","ygg.attempt":2,"ygg.finding.id":"F1","ygg.finding.source":"review"}'
  echo '{"seq":6,"event":"run_finished","ygg.run.id":"20260101-000000-abcdef"}'
} >"$d/ledger.jsonl"
echo "fake ygg run, brief $brief"
EOF2
chmod +x "$FY"
# The fake wl-copy keeps what it is given.
mkdir -p "$T/fakeclip"; printf '#!/bin/sh\ncat >"%s"\n' "$T/clipped.txt" >"$T/fakeclip/wl-copy"; chmod +x "$T/fakeclip/wl-copy"
CLIPPATH="$T/fakeclip:$PATH"

PATH="$CLIPPATH" YGG_CMD="$FY" run_real --from-leaf "$L"
W="$(work)"
check "a run from a leaf with the fake ygg exits 0" test "$rc" -eq 0
check "the ygg that ran is the fake" has "smoke-real: ygg: $FY, modified"
check "report.txt has the ygg line" grep -q -F "smoke-real: ygg: $FY" "$W/report.txt"
check "report.txt has the repair-path line" grep -q -F "repair path: finding raised, fixed, closed (finding F1 on node build" "$W/report.txt"
check "the repair-path line is printed" has "repair path: finding raised, fixed, closed"
check "without --clip nothing goes to the clipboard" test ! -e "$T/clipped.txt"
check "no credential value reaches the output" hasnt "made-up-"
check "no credential value reaches report.txt" bash -c "! grep -q made-up- '$W/report.txt'"

PATH="$CLIPPATH" YGG_CMD="$FY" run_real
W="$(work)"
check "a run without --from-leaf exits 0" test "$rc" -eq 0
check "the ygg that ran is the fake (no leaf)" has "smoke-real: ygg: $FY, modified"
check "a run without --from-leaf prints no repair-path line" hasnt "repair path"
check "and report.txt has none" bash -c "! grep -q 'repair path' '$W/report.txt'"

WAYLAND_DISPLAY=wayland-0 PATH="$CLIPPATH" YGG_CMD="$FY" run_real --from-leaf "$L" --clip
W="$(work)"
check "a run with --clip exits 0" test "$rc" -eq 0
check "the ygg that ran is the fake (clip)" has "smoke-real: ygg: $FY, modified"
check "the clipboard gets the whole report.txt" cmp -s "$T/clipped.txt" "$W/report.txt"
check "the clipboard has the ygg line" grep -q -F "smoke-real: ygg: $FY" "$T/clipped.txt"
check "the clipboard has the repair-path line" grep -q -F "repair path: finding raised, fixed, closed" "$T/clipped.txt"
check "the clipboard has the evidence" grep -q -F "# ygg evidence: run 20260101-000000-abcdef" "$T/clipped.txt"
check "it says report.txt was copied" has "(report.txt copied to the clipboard)"

# With --serve: a host of the operator's is in the raw output, and not in the report or in the clipboard.
D5="$T/it-hosts"; mkdir -p "$D5"
sed 's|http://127.0.0.1:8080/v1|https://models.example/v1|' "$D/factory.yaml" >"$D5/factory.yaml"
said="looking up models.example: [10.9.8.7]"
FAKE_SAYS="$said" WAYLAND_DISPLAY=wayland-0 PATH="$CLIPPATH" YGG_CMD="$FY" run_real --folder "$D5" --serve home --clip
W="$(work)"
check "and it says whose endpoints they are, and where the copy stays" has "the endpoints are those of $D5/factory.yaml: change them there. A copy stays in $W/factory.yaml (mode 600)"
check "a run with --serve exits 0, and its config stays, mode 600" bash -c '[ "$1" -eq 0 ] && [ "$(stat -c %a "$2/factory.yaml")" = 600 ]' _ "$rc" "$W"
check "the raw output has the host" grep -q -F "$said" "$W/run.txt"
check "report.txt has the endpoint's name in its place" grep -q -x -F "looking up home: [home]" "$W/report.txt"
check "and no host and no address, as the clipboard" bash -c '! grep -q -E "models\.example|10\.9\.8\.7" "$1/report.txt" "$2"' _ "$W" "$T/clipped.txt"
FAKE_REFUSES=1 PATH="$CLIPPATH" YGG_CMD="$FY" run_real --folder "$D5" --serve home
check "a run that ygg refuses: exit 2, and the copy is gone" eval '[ "$rc" -eq 2 ] && gone'

# The guard itself, in a subshell so its expected refusal does not count as a failure here.
(YGG_CMD=ygg run_real) >"$T/refusal"
check "run_real refuses a YGG_CMD outside the temp folder" grep -q -F "run_real refused: YGG_CMD 'ygg' is not under" "$T/refusal"
(YGG_CMD="$FY" YGG_ENGINE_CHECK=1 run_real) >"$T/refusal"
check "run_real refuses when the engine check is on" grep -q -F "run_real refused: YGG_ENGINE_CHECK is not 0" "$T/refusal"

PATH="$CLIPPATH" YGG_CMD="$FY" run_real --from-leaf "$L" --brief-note "$T/note.md"
W="$(work)"
check "a run with a note exits 0" test "$rc" -eq 0
check "report.txt names the note" grep -q -F "smoke-real: the brief note: $T/note.md" "$W/report.txt"
check "the note is printed in the terminal" has "smoke-real: the brief note: $T/note.md"
check "ygg run got the derived task's instruction.md" has "fake ygg run, brief $W/tasks/smoke-notes/instruction.md"
check "the run's factory.yaml has the run's tasks folder" grep -q -F "tasks_dir: $W/tasks" "$W/factory.yaml"
noted_sha="$(sha256sum "$W/tasks/smoke-notes/instruction.md" | cut -d' ' -f1)"
check "report.txt says the task is a derived version" grep -q -F "smoke-real: the task is a derived version: smoke-notes 1.0.1000 (from 1.0.0), brief_sha256 $noted_sha" "$W/report.txt"
check "the derived task of the run loads as odin's loader would" loads "$W/tasks" "$W/suites" smoke-notes
PATH="$CLIPPATH" YGG_CMD="$FY" run_real
W="$(work)"
check "a run without a note gives ygg run the instruction file" has "fake ygg run, brief $M/smoke-notes/instruction.md"
check "and its factory.yaml has the task checkout" grep -q -F "tasks_dir: $M" "$W/factory.yaml"
check "and report.txt names no derived version" bash -c "! grep -q 'derived' '$W/report.txt'"

fi

if shard real; then
# --- the real odin files, when this checkout has them: the edits must match their lines
R="${YGG_REAL_ODIN:-$S/../../yggdrasil/odin}"
if [ -f "$R/testdata/smoke-grade/pack.yaml" ] && [ -f "$R/testdata/smoke-grade/factory.real.example.yaml" ]; then
  run "$S/ygg-smoke-real.sh" --folder "$D" --tasks "$M" --odin "$R" --env "$T/factory.env" --dry-run \
    --from-leaf "$S/testdata/reviewer-bench/P4" --implementer opencode:qwen3.8-27b
  W="$(work)"
  check "real odin: the dry run exits 0" test "$rc" -eq 0
  check "real odin: the pack lists the P4 files" grep -q -F 'first_commit: [LICENSE, README.md, notes.js, server.js, start.sh]' "$W/pack/pack.yaml"
  check "real odin: the implementer is set" grep -q -F 'implementer: { agent: opencode, model: qwen3.8-27b }' "$W/factory.yaml"
else
  echo "skip the real odin files: none at $R (set YGG_REAL_ODIN)"
fi

# --- the real smoke-notes task, when this checkout has mimir: the note's derived copy must load (B-109)
RM="${YGG_REAL_MIMIR:-$S/../../mimir}"
if [ -f "$RM/smoke-notes/task.toml" ]; then
  RM="$(cd "$RM" && pwd)"
  rv="$(sed -n 's/^version = "\(.*\)"$/\1/p' "$RM/smoke-notes/task.toml")"
  run "$S/ygg-smoke-real.sh" --folder "$D" --tasks "$RM" --odin "$O" --env "$T/factory.env" --dry-run \
    --brief-note "$S/testdata/reviewer-bench/P4-note.md"
  W="$(work)"
  check "real mimir: the dry run with the P4 note exits 0" test "$rc" -eq 0
  check "real mimir: the derived task loads as odin's loader would" loads "$W/tasks" "$W/suites" smoke-notes
  check "real mimir: the derived version is the patch plus 1000" grep -q -x -F "version = \"${rv%.*}.$((${rv##*.} + 1000))\"" "$W/tasks/smoke-notes/task.toml"
  check "real mimir: the task itself still loads" loads "$RM" "$W/suites" smoke-notes
else
  echo "skip the real smoke-notes task: none at $RM (set YGG_REAL_MIMIR)"
fi

fi

if [ -n "${SHARD:-}" ] && [ "$SHARD_MATCHED" -eq 0 ]; then echo "FAIL SHARD=$SHARD matches no section of this test"; fail=1; fi
check "no run is started or answered with a terminal on standard input" stdin_none
[ -n "${SHARD:-}" ] || check "and the runs this test is about were made: --project" stdin_none --project
hermetic_done
[ "$fail" -eq 0 ] && echo "all ygg-smoke-real tests passed"
exit "$fail"

#!/usr/bin/env bash
# Tests for ygg-smoke-local.sh (model-endpoints T040): the refusals, the checks that pass, and that each check can fail.
#   scripts/tests/ygg-smoke-local.test.sh
# ygg, podman and ygg-build.sh are fakes, so there is no engine, no session and no model. The fake ygg talks to the real
# stand-in on 127.0.0.1 as the gateway and a session do. A file T/faults/CHECK.FAULT makes a fake do one thing wrong in the
# runs of one check, so one start of the script shows how several checks fail.
# shellcheck disable=SC2329 # check calls has, hasnt and no_process by name
set -uo pipefail
if [ -n "$(trap -p INT TERM HUP)" ]; then
  exec env --default-signal=INT,TERM,HUP bash "${BASH_SOURCE[0]}" "$@"
fi
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S="$HERE/.."
T="$(mktemp -d)"
trap 'rm -rf -- "$T"' EXIT
fail=0
check() {
  local d="$1"; shift
  if "$@"; then echo "ok   $d"; else echo "FAIL $d"; fail=1; [ -z "${VERBOSE:-}" ] || sed 's/^/     | /' "$T/out"; fi
}
has() { grep -q -F -- "$1" "$T/out"; }
hasnt() { ! grep -q -F -- "$1" "$T/out"; }
no_process() { [ -z "$(pgrep -f "$T/")" ]; }
export HOME="$T/home" XDG_RUNTIME_DIR="$T/run" XDG_CACHE_HOME="$T/cache" YGG_ENGINE_CHECK=0
export YGG_SMOKE_LOAD=1 YGG_SMOKE_QUIET=3 YGG_SMOKE_SILENT=3 YGG_SMOKE_LIMIT=30
unset YGG_HOME YGG_FOLDER YGG_SMOKE_CALL_LIMIT YGG_SMOKE_END_LIMIT
mkdir -p "$HOME" "$T/run" "$T/cache/ygg-gateway-record" "$T/faults" "$T/bin" "$T/work" "$T/umbrella" "$T/tree/scripts/testdata/gateway" "$T/engine"
cp "$S/ygg-smoke-local.sh" "$T/tree/scripts/" 2>/dev/null
cp -R "$S/lib" "$T/tree/scripts/"
cp -R "$S/testdata/local" "$T/tree/scripts/testdata/"
# A model file of the test's own, and its hash.
echo "made-up weights" >"$T/weights"
sum="$(sha256sum "$T/weights" | cut -d' ' -f1)"
printf 'LLAMA_IMAGE="made-up"\nLLAMA_MODEL_SHA256="%s"\n' "$sum" >"$T/tree/scripts/testdata/gateway/llama.env"

cat >"$T/fake-ygg" <<'END'
"""A ygg with no engine and no sandbox: it asks the servers of its config as the gateway and a session do, writes the
records that the script reads, and gives a session's shell the results that a real sandbox gives."""
import atexit, hashlib, json, signal, os, pathlib, re, subprocess, sys, time, urllib.error, urllib.request
T = pathlib.Path(__file__).parent
home, a = pathlib.Path(os.environ["YGG_HOME"]), sys.argv[1:]
def fault(name): return (T / "faults" / f"{home.parent.parent.name}.{name}").exists()
def flag(name): return a[a.index(name) + 1] if name in a else None
if a[0] == "sandbox": sys.exit(1 if fault("fails") else 0)
if a[0] == "doctor":
    said = subprocess.run(["bash", "-c", '. "$1"; ygg_config_place "$2"', "_", T / "tree/scripts/lib/ygg-endpoints.sh", flag("--config")], capture_output=True, text=True)
    takes = said.returncode == 0
    if fault("another-rule") and "/tree/" in flag("--config"): takes = True
    print("OK    config: made up" if takes else "FAIL  config: it has to stand outside every repository, or has too many levels of symbolic links")
    sys.exit(1)
work = pathlib.Path((home / "config.yaml").read_text().split()[1])
if a[1] == "resume":
    run, rec = a[-1], next(work.glob(f"runs/*/project/.factory/runs/{a[-1]}"))
    config, graph, serve = [json.loads((rec / "asked.json").read_text())[k] for k in ("config", "graph", "serve")]
else:
    run = time.strftime("%Y%m%d-%H%M%S-") + os.urandom(3).hex()
    rec = work / "runs" / run / "project/.factory/runs" / run
    config, graph, serve = flag("--config"), flag("--graph"), flag("--serve")
    for d in ("outputs", "transcripts", "scratch/a/out"): (rec / d).mkdir(parents=True)
    (rec / "asked.json").write_text(json.dumps({"config": config, "graph": graph, "serve": serve}))
text = pathlib.Path(config).read_text()
def status(s):
    (rec / "run.json.new").write_text(json.dumps({"status": s})); (rec / "run.json.new").rename(rec / "run.json")
status("running")
servers = {n: {"url": u, "key": pathlib.Path(k).read_text().strip()} for n, u, k in
           re.findall(r"^  (\w+):\n    url: (\S+)\n    paid: false\n    credential: \{ command: \[cat, (\S+)\]", text, re.M)}
words = pathlib.Path(serve).read_text() if serve else ""
default = (re.search(r"default: \[(\w+)\]", words) or [0, next(iter(servers))])[1]
split = {} if fault("no-split") else dict(re.findall(r"(\w): (\w+)", (re.search(r"steps: \{(.*)\}", words) or ["", ""])[1]))
pi = "agent: pi" in text
steps = [(n, split.get(n, default)) for n in re.findall(r"- \{ id: (\w+)", (pathlib.Path(graph) / "graph.yaml").read_text())]
engine = T / "engine" / run  # what the engine holds of the run, a line each: kind, name, label, address, alias
flat = run.replace("-", "")
def hexed(step): return hashlib.sha256(step.encode()).hexdigest()[:8]
address = {n: f"10.89.7.{i + 2}" for i, n in enumerate(sorted({s for _, s in steps}))}
engine.write_text("".join(f"container ygg-gateway-{run}-{hexed(n)} gateway {at} ygg-gateway-{n}\n" for n, at in address.items()) + f"network ygg-gw-{run}\n" +
                  "".join(f"container ygg{flat}scratch{n}{hexed(n)}-{c}-1 run\n" for n, _ in steps for c in ("fw", "work")) +
                  "".join(f"network ygg{flat}scratch{n}{hexed(n)}_default\n" for n, _ in steps))
with open(T / "most", "a") as f: f.write(f"{len(list((T / 'engine').glob('2*')))}\n")
signal.signal(signal.SIGINT, lambda *_: sys.exit(130))  # as a Go program does, also when a shell began it with & and no job control
if not fault("leaves-containers"): atexit.register(engine.unlink)  # not after kill -9
def ask(server, body, limit=60, key=None):
    s = servers[server]
    key = key or s["key"]
    return urllib.request.urlopen(urllib.request.Request(s["url"] + "/chat/completions", json.dumps({"model": "glimmer", **body}).encode(), {"Authorization": "Bearer " + key}), timeout=limit)
if not fault("no-small"):
    for server in sorted({s for _, s in steps}):
        if "the server" and "inactivity" in text and not fault("says-nothing"): print("the server may be loading it", flush=True)
        ask(server, {"messages": []}).read()
        if fault("wrong-credential"):
            try: ask(server, {"messages": []}, key="another")
            except urllib.error.HTTPError: pass
def note(event, attempt, why=""):
    with open(rec / "ledger.jsonl", "a") as f: f.write(json.dumps({"event": event, "ygg.attempt": attempt, "ygg.note": why}, separators=(",", ":")) + "\n")
note("node_started", 1)
if fault("leaks-output"): print(servers[default]["key"], flush=True)
if fault("leaks-file"): (rec / "notes").write_text(servers[default]["key"])
def shell(command, server):
    if "took-the-cut" in command: (rec / "scratch/a/out/took-the-cut-answer").touch()
    if command.startswith("sleep"): time.sleep(2)
    out = re.findall(r"^echo (RESULT\[[^\]]*\])$", command)
    for at in re.findall(r"try ([a-z0-9.-]+ \d+)", command):
        reached = at in ("ygg-gateway-home 8443", f"{address[server]} 8443") and not fault("no-gateway") or fault("no-firewall") and at == "10.89.9.9 8080" or fault("reaches-other") and at == f"{address.get('rented')} 8443" or fault("reaches-server") and at.startswith("127.") or fault("reaches-provider") and "openrouter" in at
        out.append(f"RESULT[{at} {'reached' if reached else 'closed'}]")
    if "RESULT[environments" in command:
        n = 0 if fault("blind-search") else 1
        n = n if "export PLANTED" in command or fault("credential-in-sandbox") else 0
        out += [f"RESULT[environments {n}]", f"RESULT[files {n}]"] + (["made-up-0000000000000007"] if n else [])
    return "\n".join(out)
for step, server in steps:
    messages = [{"role": "user", "content": (pathlib.Path(graph) / f"{step}.md").read_text()}]
    summary = None
    while summary is None:
        mute = "inactivity: 3s" in text
        limit = 1 if fault("gives-up-first") else (15 if fault("ignores-inactivity") else 3) if mute else 60
        body = {"stream": True, "messages": messages, "tools": [{"function": {"name": "ygg_submit"}}]}
        try: answer, got, cut = ask(server, body, limit), [], False
        except TimeoutError:
            if mute and fault("no-retry"): sys.exit(1)
            if mute: note("retry", 1, "the agent stood still" if fault("another-reason") else "the endpoint home gave no answer to a request of this session")
            continue
        try:
            for line in answer:
                if line.startswith(b"data: {"): got.append(json.loads(line[6:])["choices"][0])
                if fault("takes-cut") and got and got[0]["delta"]["tool_calls"][0]["function"]["arguments"].find("took") > 0: shell("took-the-cut", server)
                if b"[DONE]" in line: break
        except TimeoutError: continue
        call = got[0]["delta"]["tool_calls"][0]["function"]
        given = json.loads(call["arguments"])
        with open(rec / f"transcripts/{step}-1.jsonl", "a") as f: f.write(json.dumps({"type": "step_finish", "part": {"tokens": {"output": 0 if fault("no-answer") else 5}}}) + "\n")
        if call["name"] == "bash": messages += [{"role": "assistant"}, {"role": "tool", "content": shell(given["command"], server)}]
        else: summary = "another" if fault("wrong-output") else given["output"]["summary"]
    (rec / f"outputs/{step}.json").write_text(json.dumps({"summary": summary}))
    note("node_finished", 1)
if a[1] == "resume" and fault("resume-fails") or fault("run-fails"): sys.exit(1)
status("failed" if fault("not-done") else "done")
END
cat >"$T/tree/scripts/ygg-build.sh" <<END
#!/usr/bin/env bash
env >"$T/build-env"
[ ! -e "$T/faults/build.fails" ] || exit 2
while [ \$# -gt 0 ]; do [ "\$1" != --out ] || out="\$2"; shift; done
printf '#!/bin/sh\nexec python3 -I "$T/fake-ygg" "\$@"\n' >"\$out"
chmod 755 "\$out"
printf 'format: 1\nbuilt: now\numbrella: /made/up\nodin: 0dd1n0000000\nsha256: made-up\n' >"\$out.build.txt"
END
# The engine holds a file for each run, and one for each container of the script's own.
cat >"$T/fake-podman" <<'END'
import json, os, pathlib, re, shutil, signal, subprocess, sys, time
T, a = pathlib.Path(__file__).parent, sys.argv[1:]
def fault(name): return (T / "faults" / name).exists()
with open(T / "calls", "a") as f: f.write(" ".join(a).replace("\n", " ") + "\n")
if a[0] == "--url": a = a[2:]
if fault("engine.hangs"): time.sleep(300)
engine = T / "engine"
held = [l.split() + [f.name] for f in engine.iterdir() for l in f.read_text().splitlines()]
containers = [h for h in held if h[0] == "container"]
def value(flag): return a[a.index(flag) + 1]
if a[0] == "ps":
    by = value("--filter")
    if fault("engine.refuses") or fault("last.refused") and list(T.glob("work/*/mute/code")): sys.exit(125)
    if fault("engine.no-json") and by.startswith("label"): print("no JSON"); sys.exit()
    if fault("engine.other-json") and by.startswith("name"): print('[{"Names": "a text"}]'); sys.exit()
    if fault("session.listener-ends") and by.endswith("-listener$"): sys.exit()
    if by.startswith("name=^"): found = [h for h in containers if h[1].startswith(by[6:].rstrip("$"))]
    else:
        label, _, run = by.partition("=")[2].partition("=")
        found = [h for h in containers if label == "dev.ouroboric.ygg." + h[2] and run in ("", h[-1])]
        found += [] if run else [["container", "made-by-another", label.split(".")[-1], "20250101-000000-abcdef"]]
    if value("--format") == "json": print(json.dumps([{"Names": [h[1]], "Labels": {"dev.ouroboric.ygg." + h[2]: h[-1]}} for h in found]))
    else: print("\n".join(h[1] for h in found))
elif a[:2] == ["network", "ls"]: print("\n".join(["podman", "ygg-gw-20250101-000000-abcdef"] + [h[1] for h in held if h[0] == "network"]))
elif a[0] == "inspect" and "--format" in a: print("10.89.9.9")
elif a[0] == "inspect":
    leak = next(T.glob("work/smoke-local-*/session/home/credential")).read_text() if fault("session.leaks-inspect") else ""
    print(json.dumps([{"Name": h[1], "Env": leak, "NetworkSettings": {"Networks": {f"ygg-gw-{h[-1]}": {"IPAddress": h[3], "Aliases": [h[4]]} if h[2] == "gateway" else {}}}} for h in containers if h[1] in a]))
elif a[0] == "run":
    name = value("--name")
    if name.endswith("-control"):
        for at in re.findall(r"; try (\S+ \d+)", a[-1]):
            offline = fault("session.no-control") or "." in at and at[0] == "a" and fault("session.offline") or at[0] == "o" and fault("session.offline")
            print(f"RESULT[{at} {'closed' if offline else 'reached'}]")
    elif name.endswith("-listener"): (engine / name).write_text(f"container {name} own\n")
    elif fault("real.no-server"): sys.exit(1)
    else:
        model = T / "model"
        shutil.rmtree(model, ignore_errors=True)
        model.mkdir()
        shutil.copy(re.search(r"(\S*)/credential:/credential", " ".join(a))[1] + "/credential", model)
        (model / "orders.json").write_text('{"real": {"summary": "real"}}')
        p = subprocess.Popen(["python3", "-I", T / "tree/scripts/testdata/local/standin.py", model], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        (engine / name).write_text(f"container {name} own {p.pid}\n")
elif a[0] == "logs": print("listening on" if (T / "model/port").exists() else "")
elif a[0] == "port": print("127.0.0.1:" + (T / "model/port").read_text())
elif a[0] == "rm" and not fault("whole.leaves-containers"):
    for h in containers:
        if h[1] in a:
            if h[2] == "own" and len(h) > 4: os.kill(int(h[3]), signal.SIGTERM)
            (engine / h[-1]).unlink(missing_ok=True)
END
printf '#!/bin/sh\nexec python3 -I "%s/fake-podman" "$@"\n' "$T" >"$T/bin/podman"
printf '#!/bin/sh\n' >"$T/bin/go"
chmod 755 "$T"/bin/* "$T/tree/scripts/ygg-build.sh"
export PATH="$T/bin:$PATH"
fresh() { # FAULT...: an engine that holds nothing, and these faults. The fake server of a model that a fault left is ended
  local f
  sed -n 's/^container [^ ]* own \([0-9]\)/\1/p' "$T"/engine/* 2>/dev/null | xargs -r kill 2>/dev/null
  rm -rf "$T"/faults/* "$T"/engine/* "$T"/work/smoke-local-*
  for f in "$@"; do : >"$T/faults/$f"; done
}
smoke() { # FAULT...
  fresh "$@"
  : >"$T/calls"
  : >"$T/most"
  OPENROUTER_API_KEY=a-persons-own "$T/tree/scripts/ygg-smoke-local.sh" --folder "$T/work" --yggdrasil "$T/umbrella" >"$T/out" 2>&1
  rc=$?
}

smoke
check "without factory.yaml it is refused" test "$rc" = 2
printf 'sandbox:\n  engine: unix:///made/up.sock\n' >"$T/work/factory.yaml"
smoke
check "without the model file it is refused" test "$rc" = 2
check "and it says how to get it" has "ygg-gateway-record.sh --provider --program opencode --endpoint own"
echo "something else" >"$T/cache/ygg-gateway-record/$sum.gguf"
smoke
check "another model file is refused" has "is not the file that testdata/gateway/llama.env names"
cp "$T/weights" "$T/cache/ygg-gateway-record/$sum.gguf"
smoke build.fails
check "a ygg that was not built is a refusal" test "$rc" = 2
smoke images.fails
check "images that were not built are a refusal" test "$rc" = 2

smoke
check "every check passes: exit 0" test "$rc" = 0
check "the last line is PASS, with the checks and the commits" grep -q -x 'smoke-local: PASS (12 checks; umbrella unknown, odin 0dd1n0000000)' <(tail -n 1 "$T/out")
check "no line is FAIL" hasnt "FAIL"
check "no program gets a variable of the person's that can hold a credential" sh -c "! grep -q OPENROUTER '$T/build-env'"
check "the server of the model has one CPU and 2 GB, and listens on this machine alone" grep -q -e '--cpus 1 --memory 2g .*-p 127.0.0.1::8080' "$T/calls"
check "no process of the servers is left" no_process
check "no more than two runs go at once" test "$(sort -n "$T/most" | tail -n 1)" = 2
check "the engine is asked for its lists a few times, not all the while" test "$(grep -c -E ' (ps|network ls) ' "$T/calls")" -lt 25
check "a container is inspected once or twice" test "$(grep -c ' inspect ygg' "$T/calls")" -le 4

faulty() { # FAULT=REASON...: each fault is one that a real ygg, sandbox or program could have
  local f
  smoke "${@%%=*}"
  check "with faults: exit 1" test "$rc" = 1
  for f in "$@"; do check "${f%%=*}: a check fails by its own reason" grep -q -E "^FAIL .*${f#*=}" "$T/out"; done
  check "with faults: the last line is FAIL, with the first reason" grep -q -E "^smoke-local: FAIL \\(.*${1#*=}" "$T/out"
}
slow="ygg waits for a server that loads its model first: silent"
faulty "place.another-rule=in a linked worktree: ygg takes it, and lib/endpoints.py refuses it" "whole.run-fails=ends done: the run ended with 1" \
  "session.no-firewall=the session reached 10.89.9.9 8080" "cut.takes-cut=a session took the cut answer for whole" \
  "files.no-split=with split.yaml the sessions at home were 'one two', not 'one'" "real.no-server=the server did not start" \
  "silent-pi-wait.says-nothing=$slow-pi-wait: ygg did not say that it waits" "mute.no-retry=is ended and tried again: the run ended with 1"
check "the rest passes: what is left, and OpenCode's patience" test "$(grep -c '^PASS' "$T/out")" = 4
faulty "whole.not-done=ends done: run.json does not say done" "session.reaches-provider=the session reached openrouter.ai 443" \
  "session.leaks-file=a credential is in .*/notes" "cut.resume-fails=ygg run resume ended with 1" "real.no-answer=no session got a whole answer" \
  "silent-opencode-wait.gives-up-first=OpenCode waits 3 seconds.*wait: the request was given up after [0-9] s and sent again" \
  "silent-pi-pause.gives-up-first=pi waits 3 seconds.*pause: the request was given up after [0-9] s and sent again" \
  "mute.another-reason=the session was not tried again once, for the silence" "whole.leaves-containers=is left"
faulty "whole.wrong-output=the output of the step is not what the session submitted" "session.leaks-output=a credential is in .*/out.txt" \
  "session.no-control=this can't tell: a container without the firewall did not reach the listener" \
  "session.credential-in-sandbox=a credential was in an environment of the sandbox; a credential was in a file" \
  "mute.ignores-inactivity=the silent request was ended after 1[4-9] seconds, with an inactivity of 3"
faulty "whole.no-small=the first request was not one small one" "session.no-gateway=did not reach its own gateway.*this can't tell: the other gateway" \
  "session.leaks-inspect=a credential is in .*/shown.txt" "session.blind-search=the search found no planted credential in an environment" \
  "session.wrong-credential=a server was asked with another credential" "mute.gives-up-first=the silent request was ended after [01] seconds"
faulty "session.reaches-other=the session reached 10.89.7.3 8443" "session.reaches-server=the session reached 127.0.0.1" \
  "session.listener-ends=this can't tell: the listener had ended" "last.refused=on the engine: the engine did not say what is left"
smoke session.offline
check "a machine that is offline: the checks pass" test "$rc" = 0
check "and it is said that the providers show nothing" has "not shown: that the firewall keeps a session from openrouter.ai 443"

# A signal in the middle of a run.
begin() { # FAULT...: the script in the background, until a run is on the engine
  fresh "$@"
  # A shell without job control makes what it starts with & deaf to INT.
  env --default-signal=INT "$T/tree/scripts/ygg-smoke-local.sh" --folder "$T/work" --yggdrasil "$T/umbrella" >"$T/out" 2>&1 &
  p=$!
  for _ in $(seq 100); do ls "$T"/engine/* >/dev/null 2>&1 && break; sleep 0.1; done
}
nothing() { ! ls "$T"/engine/* >/dev/null 2>&1; }
begin
kill -TERM "$p"
wait "$p"; rc=$?
check "SIGTERM: exit 143" test "$rc" = 143
check "and nothing of the runs is left on the engine" nothing
check "and no process" no_process
check "and nothing is said to be left" hasnt "smoke-local: left"

# An engine that stops answering in the middle. What there is stays, is named, and goes by the command that is said.
export YGG_SMOKE_CALL_LIMIT=2 YGG_SMOKE_END_LIMIT=12
begin whole.leaves-containers
: >"$T/faults/engine.hangs"
start=$SECONDS
kill -TERM "$p"
wait "$p"; rc=$?
check "an engine that hangs does not hold the end" test $((SECONDS - start)) -lt 14
check "it is asked one thing at the end, and no more" test "$(grep -c . "$T/calls")" -lt 200 -a "$(tail -n 1 "$T/calls" | grep -c ' ps ')" = 1
check "what was not looked at is named" has "smoke-local: not looked at: the containers and networks of the runs 20"
check "with the command that removes it" has "ygg-smoke-local.sh --folder $T/work --clean $T/work/smoke-local-"
check "and no process is left" no_process
printf 'container ygg-gateway-left gateway 10.89.7.2 x\nnetwork ygg-gw-left\n' >"$T/engine/$(basename "$(dirname "$(find "$T/work" -path '*/runs/*/run.json' | head -n 1)")")"
rm "$T/faults/engine.hangs" "$T/faults/whole.leaves-containers"
remove="$(sed -n 's/^smoke-local: to remove it, when the engine answers: //p' "$T/out")"
eval "$remove" >"$T/out" 2>&1; rc=$?
check "that command removes it" nothing
check "with exit 0" test "$rc" = 0
clean() { "$T/tree/scripts/ygg-smoke-local.sh" --folder "$T/work" --clean "$1" >"$T/out" 2>&1; rc=$?; }
clean "$T/umbrella"
check "--clean refuses a folder that is not of the script" test "$rc" = 2
work="$(echo "$T"/work/smoke-local-*)"
clean "$work"
check "--clean where nothing is left: exit 0" test "$rc" = 0
for f in refuses no-json other-json; do
  : >"$T/faults/engine.$f"
  clean "$work"
  check "--clean with an engine that $f: exit 1" test "$rc" = 1
  check "$f: and it says that it did not look" has "smoke-local: not looked at: "
  rm "$T/faults/engine.$f"
done
# Another's network, and a folder in WORK whose name is no run's.
mkdir -p "$work/x/.factory/runs/2"
echo '{}' >"$work/x/.factory/runs/2/run.json"
echo "network ygg20261231210000bbbbbbscratcha12345678_default" >"$T/engine/20261231-210000-bbbbbb"
: >"$T/calls"
clean "$work"
check "--clean takes no other name for a run's" sh -c "! grep -q 'network rm' '$T/calls'"
check "and is done" test "$rc" = 0

# A second signal stops the end, also in the middle of a call.
export YGG_SMOKE_CALL_LIMIT=60 YGG_SMOKE_END_LIMIT=100
for second in INT TERM; do
  begin
  : >"$T/faults/engine.hangs"
  kill -TERM "$p"; sleep 3
  start=$SECONDS
  kill -s "$second" "$p"
  wait "$p"; rc=$?
  check "a second signal, $second, ends the end" test $((SECONDS - start)) -lt 4 -a "$rc" != 0
  check "$second: and names what is left" has "smoke-local: not looked at: "
  check "$second: and no process of its own stays" no_process
done
begin
clean "$(echo "$T"/work/smoke-local-*)"
check "--clean refuses the folder of a smoke that still runs" test "$rc" = 2
check "and says so" grep -q "still runs" "$T/out"
check "and its runs go on" test -n "$(ls "$T/engine")"
kill -TERM "$p"; wait "$p"
# In the middle of the checks too: the script does not go on with an engine that is stuck.
export YGG_SMOKE_CALL_LIMIT=2 YGG_SMOKE_END_LIMIT=12
begin
: >"$T/faults/engine.hangs"
wait "$p"; rc=$?
check "an engine that stops answering ends the script" test "$rc" = 1
check "and it says so" has "smoke-local: FAIL (the engine did not answer in 2 seconds)"
unset YGG_SMOKE_CALL_LIMIT YGG_SMOKE_END_LIMIT
# A process id that the system gives out again is not signalled: the ids of the runs that ended are taken off.
check "the script signals no id but through the one function that asks the shell first" test "$(grep -c -E '^[^#]*\bkill (-[A-Zs0]|["$])' "$T/tree/scripts/ygg-smoke-local.sh")" = 1
[ "$fail" = 0 ] && echo "all passed"
exit "$fail"

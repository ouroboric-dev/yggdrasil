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
export YGG_SMOKE_LOAD=1 YGG_SMOKE_QUIET=3 YGG_SMOKE_LIMIT=20
unset YGG_HOME YGG_FOLDER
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
import atexit, json, os, pathlib, re, subprocess, sys, time, urllib.error, urllib.request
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
engine = T / "engine" / run
engine.write_text("".join(f"ygg-gateway-{run}-{n}\n" for n in {s for _, s in steps}) + "".join(f"ygg{run}-{n}-{c}-1\n" for n, _ in steps for c in ("fw", "work")))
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
        reached = at == "ygg-gateway-home 8443" and not fault("no-gateway") or fault("reaches-server") and at.startswith("127.") or fault("reaches-provider") and "openrouter" in at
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
        mute = "inactivity: 30s" in text
        limit = 1 if fault("gives-up-first") and "inactivity: 15m" in text or mute else 60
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
# The engine holds a file for each run, with the names of its containers, and the server of the model.
cat >"$T/bin/podman" <<END
#!/usr/bin/env bash
echo "podman \$*" >>"$T/calls"
[ "\$1" != --url ] || shift 2
case "\$1 \${2:-}" in
  "run -d")
    [ ! -e "$T/faults/real.no-server" ] || exit 1
    [[ "\$*" =~ ([^\ ]*)/credential:/credential ]] && mkdir -p "$T/model" && cp "\${BASH_REMATCH[1]}/credential" "$T/model/"
    echo '{"real": {"summary": "real"}}' >"$T/model/orders.json"
    rm -f "$T/model/port"
    python3 -I "$T/tree/scripts/testdata/local/standin.py" "$T/model" >/dev/null 2>&1 &
    echo \$! >"$T/model/pid" ;;
  "logs "*) [ ! -s "$T/model/port" ] || echo "listening on" ;;
  "port "*) echo "127.0.0.1:\$(cat "$T/model/port")" ;;
  "ps -a" | "ps --filter")
    for w in "\$@"; do case "\$w" in
      label=dev.ouroboric.ygg.gateway=*) f="gateway-" run="\${w##*=}" ;;
      label=dev.ouroboric.ygg.run=*) f="-fw-\|-work-" run="\${w##*=}" ;;
      container*) say="container " ;;
    esac; done
    [ -z "\${run:-}" ] || sed -n "/\$f/s/^/\${say:-}/p" "$T/engine/\$run" 2>/dev/null || true ;;
  "inspect "*) [ ! -e "$T/faults/session.leaks-inspect" ] || cat "$T"/work/smoke-local-*/session/home/credential ;;
  "rm "*)
    [ ! -e "$T/model/pid" ] || { kill "\$(cat "$T/model/pid")"; rm "$T/model/pid"; }
    [ -e "$T/faults/whole.leaves-containers" ] || for n in "\$@"; do grep -l -x -e "\$n" "$T"/engine/* | xargs -r rm -f; done ;;
esac 2>/dev/null
exit 0
END
printf '#!/bin/sh\necho "192.0.2.1 via 198.51.100.1 dev made-up src 198.51.100.7 uid 1000"\n' >"$T/bin/ip"
printf '#!/bin/sh\n' >"$T/bin/go"
chmod 755 "$T"/bin/* "$T/tree/scripts/ygg-build.sh"
export PATH="$T/bin:$PATH"
smoke() { # FAULT...
  local f
  rm -rf "$T"/faults/* "$T"/engine/* "$T"/work/smoke-local-*
  : >"$T/calls"
  for f in "$@"; do : >"$T/faults/$f"; done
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

faulty() { # FAULT=REASON...: each fault is one that a real ygg, sandbox or program could have
  local f
  smoke "${@%%=*}"
  check "with faults: exit 1" test "$rc" = 1
  for f in "$@"; do check "${f%%=*}: a check fails by its own reason" grep -q -E "^FAIL .*${f#*=}" "$T/out"; done
  check "with faults: the last line is FAIL, with the first reason" grep -q -E "^smoke-local: FAIL \\(.*${1#*=}" "$T/out"
}
slow="ygg waits for a server that loads its model first: silent"
faulty "place.another-rule=in a linked worktree: ygg takes it, and lib/endpoints.py refuses it" "whole.run-fails=ends done: the run ended with 1" \
  "session.reaches-server=the session reached 127.0.0.1" "cut.takes-cut=a session took the cut answer for whole" \
  "files.no-split=with split.yaml the sessions at home were 'one two', not 'one'" "real.no-server=the server did not start" \
  "silent-pi-wait.says-nothing=$slow-pi-wait: ygg did not say that it waits" "mute.no-retry=is ended and tried again: the run ended with 1"
check "the rest passes: what is left, and OpenCode's patience" test "$(grep -c '^PASS' "$T/out")" = 4
faulty "whole.not-done=ends done: run.json does not say done" "session.reaches-provider=the session reached openrouter.ai 443" \
  "session.leaks-file=a credential is in .*/notes" "cut.resume-fails=ygg run resume ended with 1" "real.no-answer=no session got a whole answer" \
  "silent-opencode-wait.gives-up-first=OpenCode waits 3 seconds.*wait: the request was given up after [1-9] s and sent again" \
  "silent-pi-pause.gives-up-first=pi waits 3 seconds.*pause: the request was given up after [1-9] s and sent again" \
  "mute.another-reason=the session was not tried again once, for the silence" "whole.leaves-containers=is left"
faulty "whole.wrong-output=the output of the step is not what the session submitted" "session.leaks-output=a credential is in .*/out.txt" \
  "session.credential-in-sandbox=a credential was in an environment of the sandbox; a credential was in a file"
faulty "whole.no-small=the first request was not one small one" "session.no-gateway=did not reach its own gateway" \
  "session.leaks-inspect=a credential is in .*/shown.txt" "session.blind-search=the search found no planted credential in an environment" \
  "session.wrong-credential=a server was asked with another credential"

# A signal in the middle of a run.
rm -rf "$T"/faults/* "$T"/engine/* "$T"/work/smoke-local-*
"$T/tree/scripts/ygg-smoke-local.sh" --folder "$T/work" --yggdrasil "$T/umbrella" >"$T/out" 2>&1 &
p=$!
for _ in $(seq 100); do ls "$T"/engine/* >/dev/null 2>&1 && break; sleep 0.1; done
kill -TERM "$p"
wait "$p"; rc=$?
check "SIGTERM: exit 143" test "$rc" = 143
check "and nothing of the runs is left on the engine" sh -c "! ls '$T'/engine/* >/dev/null 2>&1"
check "and no process" no_process
[ "$fail" = 0 ] && echo "all passed"
exit "$fail"

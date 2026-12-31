"""What ygg-gateway-record.sh says of a recording. It reads the reduced records only, and exits 1 when something fails.

report.py probe DIR            the protections that are tried before any session
report.py summary DIR PART     the sessions and the requests; PART is provider or stand-in
report.py leaks PATH...        looks for what no file may hold. Each line of standard input is one more value to look for,
                               such as the made-up credential. It names the kind and the file, and never the value.
"""
import collections
import glob
import json
import os
import re
import sys

what, out, mode = sys.argv[1], sys.argv[2], (sys.argv[3:] or [""])[0]
bad = 0

LEAKS = {
    "a credential of the provider": r"sk-(?:ant|or)-[A-Za-z0-9_-]{8,}",
    "a placeholder": r"placeholder-[0-9a-f]{16,}",
    "a planted text": r"planted",
    "an identifier": r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}"
                     r"|\b(?:req|msg|org|acct|account|user|file|toolu|cntr|container)_(?=[A-Za-z0-9-]*\d)[A-Za-z0-9-]{8,}",
    "an address": r"(?<![\d.])(?!127\.0\.0\.1(?![\d.]))(?:\d{1,3}\.){3}\d{1,3}(?![\d.])",
    # The names of these headers stand in lists. A name with a value after it is a leak; so is the value that the
    # stand-in plants.
    "a limit's value": r"anthropic-ratelimit-[a-z0-9-]+\\?[\"']?\s*[:=]|7654321",
}


def leaks(paths):
    kinds = [(kind, re.compile(p.encode(), re.I)) for kind, p in LEAKS.items()]
    kinds += [("the value given on standard input", re.compile(re.escape(v))) for v in sys.stdin.buffer.read().splitlines() if v]
    files = []
    for p in paths:
        files += [os.path.join(d, f) for d, _, fs in os.walk(p) for f in fs] if os.path.isdir(p) else [p]
    found = 0
    for f in sorted(files):
        with open(f, "rb") as fh:
            data = fh.read()
        for kind, pattern in kinds:
            if pattern.search(data):
                found = 1
                print(f"FAIL {kind} is in {f}")
    if not files:
        found = 1
        print("FAIL there is no file to look into")
    if not found:
        print(f"PASS no credential, placeholder, text, identifier, address or limit's value is in a record ({len(files)} files)")
    return found


if what == "leaks":
    sys.exit(leaks(sys.argv[2:]))


def lines(path):
    if not os.path.exists(path):
        return []
    return [json.loads(l) for l in open(path, errors="replace") if l.startswith("{")]


def check(ok, text):
    global bad
    bad += not ok
    print(("PASS " if ok else "FAIL ") + text)


def probe():
    p = {k: v for r in lines(out + "/probe.jsonl") for k, v in r.items()}
    provider = next((r["upstream"] for r in lines(out + "/recording.jsonl") if r["event"] == "listening"), "the provider")
    check(str(p.get("by_name", "")).startswith("none"), f"a session cannot reach {provider} by name: {p.get('by_name')}")
    check(str(p.get("by_address", "")).startswith("none"), f"a session cannot reach a public address: {p.get('by_address')}")
    check(p.get("no_placeholder") == "401", f"no placeholder: {p.get('no_placeholder')}")
    check(p.get("wrong_placeholder") == "401", f"a wrong placeholder: {p.get('wrong_placeholder')}")
    check(p.get("real_token_in_session") is False, "a session's token variable holds no real token")
    check(str(p.get("outsider", "")).startswith("closed"), f"from the engine's default network the port is {p.get('outsider')}")


if what == "probe":
    probe()
    sys.exit(1 if bad else 0)

recs = lines(out + "/recording.jsonl")
sent = [r for r in recs if r["event"] == "request" and not r.get("crafted")]
refused = [r for r in recs if r["event"] == "refused"]
runs = {}
for f in sorted(glob.glob(glob.escape(out) + "/session-*.json")):
    for r in lines(f):
        runs[r["session"]] = r

print("== Sessions ==")
for name, r in runs.items():
    q = [x for x in sent if x["session"] == name]
    calls = r.get("tool_calls", {})
    ended = r.get("finished") and not r.get("timed_out")
    ok, note = bool(ended and r.get("result") == "success" and not r.get("is_error")), ""
    if name in ("task", "reviewer") or name.startswith("tools-"):
        ok, note = ok and r.get("submit_accepted"), f"ygg-submit accepted: {'yes' if r.get('submit_accepted') else 'NO'}"
    elif name == "picture":
        n = sum(any("source = base64" in t for t in x["body"]["types"]) for x in q if isinstance(x.get("body"), dict))
        inside = any("<tool_result>.content[]<image>" in t for x in q if isinstance(x.get("body"), dict) for t in x["body"]["types"])
        ok, note = ok and n and inside, f"requests with a picture: {n}; one inside a tool's result: {'yes' if inside else 'NO'}"
    elif name.startswith("pair-"):
        both = sum(any(o.startswith("pair-") for o in x.get("open_beside", [])) for x in sent if str(x["session"]).startswith("pair-"))
        # With the provider, chance decides whether two requests meet; with the stand-in they must.
        ok, note = ok and (both or mode == "provider"), f"requests of the two that were open at the same time: {both}"
    elif name == "compact":
        ok, note = ok and r["compactions"], f"compacted {r['compactions']} time(s), trigger {r.get('compact_trigger')}"
    elif name == "subagent":
        offered = any(x.get("subagent_tool") for x in q)
        started = any(t in ("Agent", "Task") for t in calls)
        ok = bool(ended and q)
        note = f"a tool for a subagent offered: {'YES' if offered else 'no'}; called: {'yes' if started else 'no'}"
    elif name == "no-oauth":
        ok = len(q) == 1 and q[0].get("oauth_value_removed") is True and "status" in q[0]
        note = "no request" if not q else f"the one request sent without the oauth- value was answered {q[0].get('status')} {q[0].get('error_type', '')}".rstrip()
    elif name == "compact-twice":
        ok, note = ok and r["compactions"] == 2, f"compacted {r['compactions']} time(s)"
    elif name == "long":
        ok, note = ok and (r.get("turns") or 0) >= 40, f"{len(q)} requests"
    elif name == "broken-stream":
        whole = [x for x in q if x.get("stream") == "false"]
        ok = ended and any(x.get("cut") for x in q) and whole
        note = f"streams broken: {sum(bool(x.get('cut')) for x in q)}; then asked without a stream: {'yes' if whole else 'NO'}"
    elif name.startswith("refuse-"):
        # What the program does is the finding, so an end with an error is no failure of the recording.
        said = name.split("-")[1]
        at = [str(x.get("status")) for x in q]
        ok = ended and said in at
        note = f"after the {said} it sent {len(at) - at.index(said) - 1 if said in at else 0} more request(s), and said {r.get('retries', 0)} time(s) that it tries again"
    elif name.startswith("large-"):
        counted = sum(x["path"].endswith("/count_tokens") for x in q)
        ok, note = ok and counted, f"asked to count tokens {counted} time(s)"
    elif name == "two-tools":
        ok, note = ok and sum(calls.values()) == 2, "two calls in one answer"
    elif name in ("thinking", "redacted", "empty-text", "read-pdf", "read-pdf-pages", "read-notebook", "tool-fails"):
        sent_back = sorted({t for x in q if isinstance(x.get("body"), dict) for t in x["body"]["types"] if "content" in t and "cache_control" not in t})
        note = "contents: " + "; ".join(sent_back)
        if name == "empty-text":
            back = any(x.get("empty_text") for x in lines(out + "/standin.jsonl") if x.get("session") == name)
            note += f"; an empty text was sent back: {'yes' if back else 'no'}"
    if name.startswith(("full-", "alias-")):
        got = sorted({m.split(" = ")[1] for x in q if isinstance(x.get("body"), dict) for m in x["body"]["models"] if m.startswith("model = ")})
        note = f"{r.get('model')} was sent as {', '.join(got) or 'nothing'}"
    bad += not ok
    status = dict(collections.Counter(x.get("status") for x in q))
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {r.get('result', r.get('error', 'no result'))}"
          f"{' (timed out)' if r.get('timed_out') else ''}, turns {r.get('turns')}, {r.get('seconds')} s, requests {len(q)} {status}"
          f"{', provider status ' + r['api_status'] if r.get('api_status') else ''}; tools called {calls or 'none'}"
          f"{', tool errors ' + str(r['tool_errors']) if r.get('tool_errors') else ''}; {note}")
if not runs:
    bad += 1
    print("FAIL no session ran")
print("Claude Code:", ", ".join(sorted({str(r.get("version")) for r in runs.values()})))

print("\n== Requests ==")
for k, c in sorted(collections.Counter((r["method"], r["path"], ",".join(r["query"]) or "-", r.get("status"), r.get("error_type", "")) for r in sent).items(), key=str):
    print(f"  {k[0]} {k[1]} query names {k[2]} -> {k[3]} {k[4]}".rstrip() + f" ({c})")
other = sorted({r["path"] for r in sent if r["path"] != "/v1/messages"})
print("other paths than /v1/messages:", other or "none")
print("a request that read from the cache:", f"{sum(bool(r.get('cache_was_read')) for r in sent)} of {len(sent)}")
print("refused by the gateway, nothing sent:")
for k, c in sorted(collections.Counter((r["method"], r["path"], r.get("session") or "-", r["status"], r["why"]) for r in refused).items(), key=str):
    print(f"  {k[0]} {k[1]} session {k[2]} -> {k[3]} {k[4]} ({c})")

roles = collections.defaultdict(set)
for r in sent:
    if isinstance(r.get("body"), dict):
        roles[r["path"]] |= set(r["body"]["roles"])
for path in sorted(roles):
    print(f"roles of messages on {path}: {', '.join(sorted(roles[path])) or 'none'}")
print("The fields, types and values by place: ygg-gateway-record.sh --lists FILE, with this folder")
faults = [r.get("code") for r in recs if r["event"] == "fault"]
check(not faults, "no request was a fault of the gateway" + (f": {faults}" if faults else ""))

if mode == "stand-in":
    print("\n== Proofs with the stand-in ==")
    probe()
    empty = lines(out + "/empty.txt")
    check([e.get("event") for e in empty] == ["no credential"] * 4, "an empty, a short and a broken credential and an API key each end the gateway: " + "; ".join(str(e.get("why")) for e in empty))
    si = [r for r in lines(out + "/standin.jsonl") if r["event"] == "standin"]
    ours = [r for r in recs if r["event"] == "request"]
    check(len(si) == len(ours) > 0, f"the stand-in counted {len(si)} requests, the gateway sent {len(ours)}: no refused one went on")
    check(all(r["made_up_credential"] and r["host_right"] for r in si), "each carried the made-up credential and the provider's name")
    check(not any(r["placeholder_seen"] for r in si), "none carried a placeholder")
    no = [r for r in si if r["session"] == "no-oauth"]
    if "no-oauth" in runs:
        check(len(no) == 1 and not no[0]["oauth_value"], "the session no-oauth sent one request, without the oauth- value")
    check(all(r["oauth_value"] for r in si if r["session"] not in ("no-oauth",)), "every other request had the oauth- value")
    c = [r for r in ours if r["session"] == "crafted"]
    b = c[0]["body"] if c else collections.defaultdict(list)
    want = {
        "models": ["model = claude-sonnet-5-5", "fallbacks[].model = claude-opus-5-5", "tools[]<advisor_20260301>.model = claude-opus-5-5", "helper = claude-haiku-4-5"],
        "types": ["tools[] = web_search_20250305", "mcp_servers[] = url", "messages[].content[]<image>.source = url", "messages[].content[]<tool_result>.content[]<document>.source = file"],
        "fields": ["speed", "container", "mcp_servers[]<url>.authorization_token", "{id}", "{id}.x"],
        "free": ["messages[].content[]<tool_use>.input", "tools[].input_schema", "output_config.format<json_schema>.schema"]}
    lost = [w for k, ws in want.items() for w in ws if w not in b[k]]
    check(not lost, "a crafted request fills the places that no session does" + (f"; missing: {lost}" if lost else ""))
    check(bool(c) and c[0]["path"] == "/v1/organizations/{id}/messages", "an identifier in a path is not written")
sys.exit(1 if bad else 0)

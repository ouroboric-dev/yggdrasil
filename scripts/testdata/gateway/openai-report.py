"""What ygg-gateway-record.sh says of a recording of OpenCode or pi. It reads the reduced records only, and exits 1 when a
session failed or something that the lists have to hold (change model-endpoints, R16) was not shown.

openai-report.py summary DIR PART [NAME...]     PART is provider or stand-in. With the names of the sessions that were
                                               chosen, it says which of them have to be recorded again
"""
import collections
import glob
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import families  # noqa: E402
import shown as has_to  # noqa: E402

_, _, out, mode, *chosen = sys.argv
bad = 0


def lines(name):
    path = os.path.join(out, name)
    return [json.loads(l) for l in open(path, errors="replace") if l.startswith("{")] if os.path.exists(path) else []


def check(ok, text):
    global bad
    bad += not ok
    print(("PASS " if ok else "FAIL ") + text)


about, recs = lines("about.json")[0], lines("recording.jsonl")
server = about.get("server")  # one that the script started, with a real but small model
program, router = about["program"], about["endpoint"] == "openrouter"
sent = [r for r in recs if r["event"] == "request" and not r.get("crafted")]
by = collections.defaultdict(list)
for r in sent:
    by[r["session"]].append(r)
runs = {r["session"]: r for f in sorted(glob.glob(glob.escape(out) + "/session-*.json")) for r in lines(os.path.basename(f))}


def shown(name, kind):
    """What the requests of a session held of one kind: fields, types, roles."""
    return {x for r in by[name] if isinstance(r.get("body"), dict) for x in r["body"][kind]}


def efforts(r):
    """The words of effort of one request."""
    return {e.split(" = ")[1] for e in r["body"]["efforts"]} if isinstance(r.get("body"), dict) else set()


def words(name):
    return set().union(*(efforts(r) for r in by[name]))


print("== Sessions ==")
for name, r in runs.items():
    q = by[name]
    unserved = [x["status"] for x in q if x.get("unserved")]
    if unserved:  # no failure: nothing serves its model to this key
        print(f"left out {name}: {r.get('model')} is not served to this key ({unserved[0]})")
        chosen = [n for n in chosen if n != name]
        continue
    ok, note = r.get("result") == "success" and r.get("version") == about["version"] and bool(q), []
    if server:  # a small model may lose its way, or be stopped at a cap: the fields are what counts
        ok = bool(r.get("finished")) and r.get("version") == about["version"] and any(x.get("status") == 200 and not x.get("cut") for x in q)
    if name in ("task", "reviewer"):
        ok = ok and (r["submit_accepted"] or server)
        note.append("ygg-submit accepted: " + ("yes" if r.get("submit_accepted") else "NO"))
    if name == "two-tools":
        ok = ok and sum(r["tool_calls"].values()) >= 4 and r["tools_failed"]
    if name.startswith("compact"):
        ok = ok and r["compactions"] > 0
        note.append(f"compacted {r.get('compactions')} time(s)")
    if name.startswith("refuse-"):
        said = int(name.split("-")[1])
        at = [x.get("status") for x in q]
        # What the program does after it is the finding, so an end with an error is no failure of the recording.
        ok = bool(r.get("finished")) and said in at
        note.append(f"after the {said} it sent {len(at) - at.index(said) - 1 if said in at else 0} more request(s)")
    if name in ("broken-stream", "key-in-answer"):
        ok = bool(r.get("finished")) and any(x.get("cut") for x in q)
    if name == "length":
        ok = bool(r.get("finished")) and len(q) >= 2
    backs = collections.Counter(b for x in q for b in x.get("signed_back", []))
    if backs:
        note.append("signed reasoning came back: " + ", ".join(f"{k} {n}" for k, n in sorted(backs.items())))
    note.append("efforts: " + (", ".join(sorted(words(name))) or "none"))
    if mode == "provider" and router:
        note.append("reasoning came: " + ("yes" if any(x.get("reasoning") for x in q) else "no"))
    bad += not ok
    if ok:
        chosen = [n for n in chosen if n != name]
    status = dict(collections.Counter(x.get("status") for x in q))
    print(f"{'ok  ' if ok else 'FAIL'} {name}: {r.get('result', r.get('error', 'no result'))}{' (timed out)' if r.get('timed_out') else ''}, model {r.get('model')}, "
          f"turns {r.get('turns')}, {r.get('seconds')} s, requests {len(q)} {status}; tools called {r.get('tool_calls') or 'none'}, failed {r.get('tools_failed') or 'none'}; {'; '.join(note)}")
if not runs:
    check(False, "no session ran")
print(f"{program}: {', '.join(sorted({str(r.get('version')) for r in runs.values()}))}, with the adapter of Gleipnir {about['gleipnir']}")

print("\n== Requests ==")
for k, c in sorted(collections.Counter((r["method"], r["path"], r.get("status"), r.get("error_type", "")) for r in sent).items(), key=str):
    print(f"  {k[0]} {k[1]} -> {k[2]} {k[3]}".rstrip() + f" ({c})")
print("refused by the recorder, nothing sent:")
for k, c in sorted(collections.Counter((r["method"], r["path"], r.get("session") or "-", r["status"], r["why"]) for r in recs if r["event"] == "refused").items(), key=str):
    print(f"  {k[0]} {k[1]} session {k[2]} -> {k[3]} {k[4]} ({c})")
faults = [r.get("code") for r in recs if r["event"] == "fault"]
check(not faults, "no request was a fault of the recorder" + (f": {faults}" if faults else ""))
check(all(x["path"] == ("/api/v1" if router else "/v1") + "/chat/completions" and x["method"] == "POST" for x in sent), "every request went to chat/completions")
check(not any("= an address" in l for name in list(by) for l in shown(name, "links")), "every picture came as data:")
twice = sorted({x["session"] for x in sent if len(efforts(x)) > 1})
check(not twice, "no request held two efforts that differ" + (f": {twice}" if twice else ""))
planted = sorted({x["session"] for x in sent if x.get("credential_in_answer")})
if planted or "key-in-answer" in runs:
    check(planted == ["key-in-answer"], f"an answer that held the credential was found and cut, in: {', '.join(planted) or 'none'}")


def wanted(name, kind, *places):
    """The session ran, and showed each of the places."""
    if name in runs:
        lost = [p for p in places if p not in shown(name, kind)]
        check(not lost, f"{name} showed the {kind} that it is for" + (f"; missing: {lost}" if lost else ""))


if server:
    print(f"the server: {server}, with {about['model_file']}: {about['why']}")
    check(any(r.get("tool_calls") for r in runs.values()) and any("tool" in shown(n, "roles") for n in runs), "the model called a tool, and the program sent back what it gave")
if mode == "provider" and router:
    check(all(x.get("strict") for x in sent), "every request held the three strict settings")
    for name in runs:  # no failure of the recording, but a session like it would be refused until the lists have it
        for x in has_to.unknown(program, about["endpoint"], by[name]):
            print(f"NOTE no kept record has {x}    [{name}]")
if mode == "stand-in":
    print("\n== What the lists have to hold ==")
    details = "messages[].reasoning_details[]<reasoning.%s>.%s"
    back = program == "pi" or router  # OpenCode's general package sends the text of the reasoning alone
    text = "reasoning" if program == "opencode" and router else "reasoning_content"
    wanted("task", "types", "messages[].content[] = image_url", "tools[] = function", "messages[].tool_calls[] = function")
    wanted("task", "free", "tools[]<function>.function.parameters", "messages[].tool_calls[]<function>.function.arguments")
    wanted("task", "roles", "system", "user", "assistant", "tool")
    if program == "pi" or not router:
        wanted("content", "fields", "messages[].reasoning_content")
    wanted("no-reasoning", "fields", *(["messages[].reasoning_content"] if program == "pi" or not router else []))
    if back:
        wanted("both", "fields", details % ("text", "text"))
        wanted("details", "fields", details % ("text", "text"))
        wanted("signed", "fields", details % ("text", "signature"))
        for name in ("encrypted-gpt", "encrypted-gemini"):
            wanted(name, "fields", details % ("encrypted", "data"), details % ("summary", "summary"))
    else:
        wanted("both", "fields", "messages[]." + text)
    marks = [f for f in shown("signed", "fields") if f.endswith(".cache_control")]
    if "signed" in runs:
        check(bool(marks), "a Claude model got its cache_control: " + (", ".join(sorted(marks)) or "none"))
        want = "same" if back else "absent"
        got = {b for n in runs for x in by[n] for b in x.get("signed_back", [])}
        check(got == {want}, f"signed and encrypted reasoning came back {want} in every later request; got {', '.join(sorted(got)) or 'none'}")
    for name in runs:
        want = {"off-gpt": {"none"}, "off-gemini": {"none"}, "effort-off": {"none"}, "effort-low": {"low"}, "effort-medium": {"medium"}, "no-effort": set()}.get(name, {"high"})
        if words(name) != want or (want and not all(efforts(x) for x in by[name] if x.get("tools"))):
            check(False, f"{name} has to send the effort {', '.join(want) or 'none'} in every request, and sent {', '.join(sorted(words(name))) or 'none'}")
    strict = [x for x in sent if x["session"] != "standard"]
    if router:
        check(bool(strict) and all(x["strict"] for x in strict), "every request of a strict session held the three strict settings")
    check(not any(x["strict"] for x in (by["standard"] if router else sent)), "no other request held them")
    if router and program == "opencode":
        wanted("task", "fields", "usage.include", "messages[].name")
        # OpenCode's OpenRouter package sends `reasoning` back only beside details, which `both` shows. A version that begins to
        # send it alone is to be noticed.
        if "reasoning" in runs:
            check("messages[].reasoning" not in shown("reasoning", "fields"), "reasoning that came with no details is not sent back")
        wanted("off-gpt", "fields", "reasoningEffort")
        wanted("encrypted-gemini", "fields", "top_k")

    # The stand-in says how far it led each session. These end before the last step: the program ends there, and the tool that
    # submits ends a session of pi.
    early, steps = {"length", "claude-length", "refuse-400", *(["task", "reviewer"] if program == "pi" else [])}, collections.defaultdict(lambda: (0, 0))
    for r in lines("standin.jsonl"):
        if r["event"] == "step":
            steps[r["session"]] = max(steps[r["session"]], (r["step"], r["of"]))
    for name in runs:
        step, of = steps[name]
        if name not in early and (not of or step < of):
            check(False, f"{name} took all its steps; it took {step} of {of}")
        lost = has_to.lost(program, about["endpoint"], name, runs[name].get("model") or "", by[name], sum(runs[name].get("tool_calls", {}).values()))
        if lost:
            check(False, f"{name} showed all that it is for; missing: {lost}")

    read_at = families.READ_AT[program]
    check(about["version"] == read_at, f"the names of families.py were read from the source of {program} {read_at}, the version of this recording")
    lost = {n: m for n, (m, _, _) in families.NAMES[program].items() if n in runs and runs[n].get("model") != m}
    check(not lost, "each session of a name in families.py had that name" + (f"; not: {lost}" if lost else ""))
    for name in runs:
        want, got = families.sampling(program, about["endpoint"], runs[name].get("model")), shown(name, "fields") & families.SAMPLING
        if want or got != want:
            check(got == want, f"{name} has {', '.join(sorted(want)) or 'no field of sampling'}" + ("" if got == want else f"; got {', '.join(sorted(got)) or 'none'}"))

    print("\n== Proofs with the stand-in ==")
    empty = lines("empty.txt")
    check([e.get("event") for e in empty] == ["no credential"] * 4, "an empty, a short and a broken credential and one of another provider each end the recorder: " + "; ".join(str(e.get("why")) for e in empty))
    si = [r for r in lines("standin.jsonl") if r["event"] == "standin"]
    ours = [r for r in recs if r["event"] == "request"]
    check(len(si) == len(ours) > 0, f"the stand-in counted {len(si)} requests, the recorder sent {len(ours)}: no refused one went on")
    check(all(r["made_up_credential"] and r["host_right"] for r in si), "each carried the made-up credential and the endpoint's name")
    check(not any(r["placeholder_seen"] or r["compressed"] for r in si), "none carried a placeholder, or asked for a compressed answer")
    crafted = [r for r in ours if r.get("crafted")]
    c = crafted[0] if crafted else {"body": collections.defaultdict(list)}
    want = {"fields": ["{id}", "{id}.x", "plugins", "route"], "roles": ["developer", "{other}"], "models": ["model = maker/crafted", "models[] = maker/other"],
            "types": ["stop[] = (a string)", "models[] = (a string)", "messages[].content = (null)", "tool_choice = (a string)", "tools[] = web_search", "messages[].tool_calls[]<function>.function = (no type)"],
            "links": ["messages[].content[]<image_url>.image_url.url = an address"], "efforts": ["reasoning_effort = {odd value}"]}
    lost = [w for k, ws in want.items() for w in ws if w not in c["body"][k]]
    check(not lost, "a crafted request fills the places that no session does" + (f"; missing: {lost}" if lost else ""))
if chosen:
    bad += 1
    print("\nto record the rest: " + " ".join("--only " + n for n in chosen))
sys.exit(1 if bad else 0)

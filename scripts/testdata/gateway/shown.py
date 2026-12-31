"""What each session of the free part has to show (change model-endpoints, R16). ygg-gateway-record.sh asks it of a new
recording and the test asks it of the records that are kept, so that no session passes that did less than it was for.

Where a cache mark, a reasoning field or a picture stands depends on the last messages. The sources of the versions in
families.py say so:
- OpenCode marks, for a name with claude, the last part of the last two messages: a text, a call, a result or a picture. Its
  general package drops the mark of an answer's text, its package for OpenRouter that of a call too. A picture that a tool read
  comes as a last user message, so there the picture has it.
- pi marks, for Claude, the last message that has a text, and in it the text, never the picture.
"""
import glob
import json
import os

MARK, IMAGE, CALL = "cache_control", "messages[].content[]<image_url>", "messages[].tool_calls[]<function>"
PICTURE = "messages[].content[] = image_url"
DETAIL = "messages[].reasoning_details[]<reasoning.%s>.%s"
# The fewest requests of a session. Most read two files, one after the other, and end.
LEAST = {"task": 8, "reviewer": 3, "read-picture": 2, "name-mistral": 2, "two-tools": 2, "claude-several": 2, "turn-cap": 4, "claude-turn-cap": 4,
         "deepseek-turn-cap": 4, "length": 2, "claude-length": 2, "claude-pdf": 2, "claude-picture": 5, "deepseek-picture": 5, "refuse-400": 2,
         "no-call": 4, "claude-no-call": 4, "deepseek-no-call": 4}  # the last one follows an answer with reasoning alone
LEAST_OF = {"opencode": {"task": 9, "reviewer": 4}}  # it goes on after the tool that submits, and pi does not
STRICT = ["provider.data_collection", "provider.zdr", "provider.allow_fallbacks"]


def back(program, endpoint, style):
    """The fields in which reasoning of a style comes back with a later request."""
    if program == "opencode" and endpoint == "own":  # its general package reads and sends the text alone
        return [] if style == "details" else ["messages[].reasoning_content"]
    kinds = {"signed": [("text", "text"), ("text", "signature")], "encrypted": [("summary", "summary"), ("encrypted", "data")]}.get(style, [("text", "text")])
    return [DETAIL % k for k in kinds] + (["messages[].reasoning"] if program == "opencode" and style != "details" else [])


def places(program, endpoint, name, model):
    """Yields the kind and the place of all that the session has to show."""
    claude, style = "claude" in model, ""
    yield "roles", "tool"
    if name.startswith(("details", "encrypted")):
        style = name.split("-")[0]
    elif name in ("both", "read-picture", "two-tools") or name.startswith(("name-", "signed", "claude-")) and name != "claude-plain":
        style = "signed" if claude else "both"
    for f in back(program, endpoint, style) if style else []:
        yield "fields", f
    if name in ("task", "signed-picture", "read-picture", "claude-picture", "deepseek-picture", "name-mistral"):
        yield "types", PICTURE
    if name.startswith("deepseek-") and (program == "pi" or endpoint == "own"):
        yield "fields", "messages[].reasoning_content"
    if name == "details-id" and (program == "pi" or endpoint == "openrouter"):
        yield "fields", DETAIL % ("text", "id")
    if name == "details-null" and (program == "pi" or endpoint == "openrouter"):
        yield "types", DETAIL % ("text", "id") + " = (null)"
    if name in ("reasoning-text", "reasoning-opaque"):
        yield "fields", "messages[]." + name.replace("-", "_")
    if not claude:
        return
    if program == "pi":
        yield "fields", "tools[]<function>." + MARK
        yield "fields", "messages[].content[]<text>." + MARK
        return
    yield "fields", "messages[]." + MARK  # a tool's result
    # In these three a message comes after the result, so the call is not one of the last two.
    if endpoint == "own" and name not in ("claude-turn-cap", "claude-pdf", "compact-picture"):
        yield "fields", CALL + "." + MARK
    if name == "claude-pdf":  # no model of the config takes one, so a text stands in its place
        yield "fields", "messages[].content[]<text>." + MARK
    if name in ("claude-picture", "compact-picture"):
        yield "fields", IMAGE + "." + MARK
        yield "fields", IMAGE + "." + MARK + "<ephemeral>.type"


def unknown(program, endpoint, requests):
    """The fields and types of reasoning details that no kept record of the program there has. Both programs send back a
    detail from openrouter with any key, and the gateway refuses what is on no list."""
    def details(rs):
        return {x for r in rs if isinstance(r.get("body"), dict) for kind in ("fields", "types") for x in r["body"][kind] if "reasoning_details[]" in x}

    kept = set()
    for f in glob.glob(os.path.join(glob.escape(os.path.dirname(os.path.abspath(__file__))), "records", "*", "about.json")):
        with open(f) as about:
            a = json.load(about)
        if (a.get("program"), a.get("endpoint")) == (program, endpoint):
            with open(os.path.join(os.path.dirname(f), "recording.jsonl")) as recording:
                kept |= details(r for r in map(json.loads, recording) if r["event"] == "request" and not r.get("crafted"))
    return sorted(details(requests) - kept)


def lost(program, endpoint, name, model, requests, calls):
    """What the requests of a session did not show, in words. CALLS is how many calls of tools it had."""
    bodies = [r["body"] for r in requests if isinstance(r.get("body"), dict)]
    out = [f"{kind}: {p}" for kind, p in places(program, endpoint, name, model) if not any(p in b[kind] for b in bodies)]
    if endpoint == "openrouter" and name != "standard":
        out += [f"in every request: {p}" for p in STRICT if not all(p in b["fields"] for b in bodies)]
        if not all(r["strict"] for r in requests):
            out.append("the three strict settings in every request")
    if name in ("two-tools", "claude-several") and calls < len(requests):  # the last answer has none
        out.append("several calls in one answer")
    if len(requests) < LEAST_OF.get(program, {}).get(name, LEAST.get(name, 5 if name.startswith("compact") else 3)):
        out.append(f"only {len(requests)} request(s)")
    if name.startswith("compact"):  # the summary is asked for with no tools, and the session goes on after it
        tools = [bool(r.get("tools")) for r in requests]
        if False not in tools[1:-1] or not tools[-1]:
            out.append("a summary, and a request after it")
    return out

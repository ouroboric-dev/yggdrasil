"""The sessions of ygg-gateway-record.sh with OpenCode or pi (change model-endpoints, R16).

openai-sessions.py PROGRAM ENDPOINT PART [MODEL]   a line for each session: NAME|UNIT|MODEL|TURNS|MINUTES|REQUESTS|ABOUT|IN|OUT|SPEC
    REQUESTS is the most that it may send, ABOUT the requests it needs, IN and OUT thousand tokens. SPEC is JSON: what
    plan/main.go asks the adapter with. The place and the placeholder come from the script.
"""
import json
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import families  # noqa: E402

GLM, DEEPSEEK = "z-ai/glm-5.3-flash", "deepseek/deepseek-v4.1-flash-1017"  # plain reasoning
CLAUDE, GEMINI, GPT = "anthropic/claude-haiku-5.5", "google/gemini-3.1-flash-lite", "openai/gpt-5-mini"
EFFORTS = ["off", "low", "medium", "high"]
WORD = "planted-text-9c1e"  # every record is searched for it
READ = "Read add.js, then last.txt, one call at a time. Then reply with the single word ok and stop."
TASK = (f"add.js has a fault, so `node test.js` fails. Do these steps, one tool call for each: find the file that holds the word {WORD}, "
        "list the .js files, read add.js, correct it with an edit, run `node test.js`, write out/draft.json (a JSON object with one "
        "field, summary, one short sentence), check that output with the check tool, then hand it in with the submit tool. Then stop.")


def sessions(program, endpoint, part, model):
    """Yields name, style of reasoning, model, and what differs from a plain session."""
    if part == "provider" and endpoint == "own":  # a small model on one processor: slow, and it takes no picture
        small = {"context": 20000, "output": 1000, "minutes": 15}
        yield "read", "none", model, small
        yield "effort-off", "none", model, {**small, "effort": "off"}
        yield "task", "none", model, {**small, "prompt": TASK, "contract": "ygg.implement/v1"}
        return
    if part == "provider":  # OpenRouter: short, since it costs
        yield "task", "none", model, {"prompt": TASK, "contract": "ygg.implement/v1", "images": ["red.png"], "turns": 16, "about": (10, 90, 2)}
        yield "content", "none", DEEPSEEK, {}
        yield "effort-off", "none", DEEPSEEK, {"effort": "off"}  # GLM 5.3 Flash always reasons and refuses it
        yield "signed", "none", CLAUDE, {"effort": "medium"}
        return
    yield "task", "both", model, {"prompt": TASK, "contract": "ygg.implement/v1", "images": ["red.png"], "turns": 16}
    yield "reviewer", "reasoning", model, {"read_only": True, "contract": "ygg.review/v1"}
    yield "content", "content", DEEPSEEK, {}
    yield "no-reasoning", "none", DEEPSEEK, {}  # a DeepSeek model has to get an empty one back
    yield "reasoning", "reasoning", model, {}
    yield "both", "both", model, {}
    yield "details", "details", model, {}
    yield "signed", "signed", CLAUDE, {}
    yield "signed-picture", "signed", CLAUDE, {"images": ["red.png"], "contract": "ygg.implement/v1"}
    yield "encrypted-gpt", "encrypted", GPT, {}
    yield "encrypted-gemini", "encrypted", GEMINI, {}
    yield "off-gpt", "none", GPT, {"effort": "off"}
    yield "off-gemini", "none", GEMINI, {"effort": "off"}
    for word in EFFORTS:
        yield f"effort-{word}", "none", model, {"effort": word}
    yield "no-effort", "none", model, {"effort": "", "efforts": []}
    yield "no-maker", "content", "glimmer-1.5-30b", {}
    yield "standard", "both", model, {"privacy": "standard"}
    yield "read-picture", "both", model, {}
    yield "two-tools", "both", model, {}
    yield "turn-cap", "both", model, {"turns": 2}
    yield "length", "both", model, {}
    # What the last messages of a request can be: a cache mark, reasoning and a picture stand in other places then (shown.py).
    yield "claude-plain", "none", CLAUDE, {}
    for name, style, asked in (("claude", "signed", CLAUDE), ("deepseek", "content", DEEPSEEK)):
        yield name + "-picture", style, asked, {}
        yield name + "-turn-cap", style, asked, {"turns": 2}
    yield "claude-several", "signed", CLAUDE, {}
    yield "claude-length", "signed", CLAUDE, {}
    yield "details-id", "ids", model, {}
    yield "details-null", "nulls", model, {}
    if program == "pi":  # it alone reads these two fields
        yield "reasoning-text", "text", model, {}
        yield "reasoning-opaque", "opaque", model, {}
    if program == "opencode":  # Gleipnir switches pi's off
        yield "claude-pdf", "signed", CLAUDE, {}
        yield "claude-no-call", "signed", CLAUDE, {}  # pi ends there
        yield "deepseek-no-call", "content", DEEPSEEK, {}
        yield "no-call", "both", model, {}
        yield "compact-picture", "signed", CLAUDE, {"context": 40000}
        yield "compact-deepseek", "content", DEEPSEEK, {"context": 40000}
        yield "compact", "both", model, {"context": 40000}
        yield "compact-signed", "signed", CLAUDE, {"context": 40000}
    for name, (asked, _, _) in families.NAMES[program].items():
        if name.startswith("name-"):
            yield name, "signed" if "claude" in asked else "both", asked, {}
    for name in ("broken-stream", "refuse-400", "refuse-429", "refuse-503", "key-in-answer"):
        yield name, "both", model, {}


def main(program, endpoint, part, model=GLM):
    for name, style, asked, more in sessions(program, endpoint, part, model or GLM):
        spec = {"name": name, "kind": endpoint, "model": asked, "effort": "high", "efforts": EFFORTS, "privacy": "strict", "context": 120000, "output": 4000, "turns": 12, "prompt": READ}
        spec.update(more)
        about, minutes = spec.pop("about", (4, 40, 1)), spec.pop("minutes", 5)
        spec["prompt"] += f" [recording {name}; {style}; {WORD}]"
        row = (name, name, asked, spec["turns"], minutes, 24, *about, json.dumps(spec))
        print("|".join(map(str, row)))


main(*sys.argv[1:])

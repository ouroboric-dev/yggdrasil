"""The names of models for which OpenCode or pi changes a request (change model-endpoints, R16). A field that no recording
holds is refused at the first request of a real run, so each name has a session at each kind of endpoint.

They were read from the source of the version in READ_AT, and the report fails for another version. When a pin moves, read
these places again, correct the table and its version, and record:
- OpenCode, packages/opencode/src: provider/transform.ts (normalizeMessages, message, temperature, topP, topK, options,
  schema), session/system.ts (the prompt), tool/registry.ts (which tools), session/message-v2.ts and provider/provider.ts
  (parsedModel, whose temperature is false unless the config says otherwise, so no name gets a temperature today).
  Gleipnir's adapter switches the variants and the title off.
- pi, @earendil-works/pi-ai, dist/api/openai-completions.js (detectCompat, buildParams): it goes by the provider and the
  address. The names come from modelfacts of Gleipnir, by which the adapter writes pi's config.
"""
READ_AT = {"opencode": "1.18.32", "pi": "1.10.0"}

SAMPLING = {"temperature", "top_p", "top_k"}
P, PK = {"top_p"}, {"top_p", "top_k"}  # top_k goes to OpenRouter alone: the general package drops it

# Session: model, the fields of SAMPLING that it gets, and what else the name does. Sessions with no comment here have
# their steps for another reason too (openai-sessions.py).
OPENCODE = {
    "signed": ("anthropic/claude-haiku-5.5", set(), "cache marks, identifiers of calls, prompt"),
    "encrypted-gemini": ("google/gemini-3.1-flash-lite", PK, "schemas of tools, prompt, an effort of its own at OpenRouter"),
    "encrypted-gpt": ("openai/gpt-5-mini", set(), "reasoningEffort, apply_patch for edit and write, prompt"),
    "content": ("deepseek/deepseek-v4.1-flash-1017", set(), "reasoning in every answer"),
    "name-claude": ("claude-haiku-5-5", set(), "as signed, with no maker in the name"),
    "name-gemini-2.5": ("google/gemini-2.5-pro", PK, "as Gemini above, with no effort of its own"),
    "name-gemini-3": ("google/gemini-3-flash-preview", PK, "as Gemini above"),
    "name-gemini-3.5": ("google/gemini-3.5-flash", PK, "as Gemini above"),
    "name-gemini-lite": ("google/gemini-3.5-flash-lite", set(), "a Gemini that is not on the list for sampling"),
    "name-gpt-4": ("openai/gpt-4.1", set(), "edit and write, prompt"),
    "name-gpt-oss": ("openai/gpt-oss-120b", set(), "edit and write"),
    "name-gpt-5-pro": ("openai/gpt-5-pro", set(), "apply_patch, and no reasoningEffort"),
    "name-minimax-m2": ("minimax/minimax-m2", PK, "temperature"),
    "name-minimax-m2.5": ("minimax/minimax-m2.5", PK, "temperature, another top_k"),
    "name-kimi-k2": ("moonshotai/kimi-k2", set(), "temperature, schemas of tools, prompt"),
    "name-kimi-k2-thinking": ("moonshotai/kimi-k2-thinking", set(), "another temperature"),
    "name-kimi-k2.5": ("moonshotai/kimi-k2.5", P, "temperature, schemas of tools"),
    "name-deepseek-0731": ("deepseek/deepseek-v4-flash-0731", P, "reasoning in every answer"),
    "name-mistral": ("mistralai/devstral-2512", set(), "identifiers of calls, and an answer between a tool and the user"),
    "name-glm-4.6": ("z-ai/glm-4.6", set(), "temperature"),
    "name-glm-4.7": ("z-ai/glm-4.7", set(), "temperature"),
    "name-north": ("north-mini-code", set(), "temperature"),
    "name-trinity": ("arcee-ai/trinity-large", set(), "prompt"),
    "name-muse": ("meta/muse-spark", set(), "prompt"),
    "name-muse-glimmer": ("meta/muse-glimmer", set(), "another name in the prompt"),
    "name-gpt-6": ("openai/gpt-6", set(), "apply_patch, prompt"),
    "name-gpt-5-chat": ("openai/gpt-5-chat", set(), "apply_patch, and no reasoningEffort"),
    "name-codex": ("openai/gpt-5.2-codex", set(), "as GPT above, another prompt"),
    "name-o1": ("openai/o1", set(), "prompt"),
    "name-o3": ("openai/o3", set(), "prompt"),
}
PI = {
    "signed": ("anthropic/claude-haiku-5.5", set(), "cache marks"),
    "content": ("deepseek/deepseek-v4.1-flash-1017", set(), "reasoning in every answer"),
    "name-claude": ("claude-haiku-5-5", set(), "as signed, with no maker in the name"),
    "name-deepseek": ("deepseek-v4-pro", set(), "as content, with no maker in the name"),
}
NAMES = {"opencode": OPENCODE, "pi": PI}


def sampling(program, endpoint, model):
    """The fields of sampling that a session with this model has to show."""
    fields = set().union(*(f for m, f, _ in NAMES[program].values() if m == model))
    return fields if endpoint == "openrouter" else fields - {"top_k"}

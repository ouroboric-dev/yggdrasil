"""The lists of the gateway, from the records of ygg-gateway-record.sh (change credential-gateway-claude-code, R5, R17).

lists.py FILE RECORDS...   RECORDS is a folder of a recording: about.json (its part), recording.jsonl, session-*.json

It reads only the requests of the program's own sessions. FILE is written when it can be; when it is there already it is
read first. A part that is not among RECORDS keeps what FILE says of it. An entry that the provider's part alone showed,
and that a new provider's part did not show again, stays until a person takes it out. Any other entry that no part shows
goes. Each entry is printed: new, same, changed (its origin), kept or gone, with the sessions that showed it.

Records of OpenCode or pi (change model-endpoints, R16) say in about.json which program and which kind of endpoint they
are of. One file is for one program at one kind, and has the form that the gateway reads for the protocol of openai. It
also says whether the program sends signed reasoning back there, which the records of the stand-in show.

Exit: 0 written, 1 something needs a person's decision and nothing was written, 2 refused.
"""
import collections
import glob
import json
import os
import re
import sys

PARTS = ("provider", "stand-in")
ORIGINS = {"provider": {"provider"}, "stand-in": {"stand-in"}, "both": set(PARTS)}
KINDS = ("query", "headers", "beta", "fields", "types", "free")
PATHS = ("/v1/messages", "/v1/messages/count_tokens")
CHAT = "/chat/completions"  # the one path of the protocol of openai, below the endpoint's own
CHAT_KINDS = ("roles", "headers", "fields", "types", "free")
CHAT_AT = {"openrouter": "/api/v1", "own": "/v1"}  # where the recording has the endpoint
QUIET = ("HEAD", "/api/hello")  # refused by the gateway, and no session needs it


class Refused(Exception):
    pass


def once(pairs):
    d = dict(pairs)
    if len(d) != len(pairs):
        raise ValueError("a key is there twice")
    return d


def read_json(text, name):
    try:
        return json.loads(text, object_pairs_hook=once)
    except ValueError as e:
        raise Refused(f"{name} is not the JSON it should be: {e}") from None


def read(path):
    try:
        with open(path, encoding="utf-8") as f:
            return f.read()
    except (OSError, UnicodeDecodeError) as e:
        raise Refused(f"{path} cannot be read: {getattr(e, 'strerror', None) or 'not UTF-8'}") from None


def entry_of(kind, name):
    """The key of an entry: a type is kept as its place and its value."""
    return tuple(name.split(" = ", 1)) if kind == "types" else (name,)


def odd(name):
    return "{" in name


def way_out(kind, key):
    """The words for one of the five ways out through the provider, else None. KEY is a key of the lists."""
    plain = re.sub(r"<[^>]*>|\[\]", "", key[0])
    names = plain.split(".")
    if kind in ("fields", "free", "types"):
        for name in ("container", "mcp_servers"):
            if name in names:
                return f"the field {name}"
    if kind == "types":
        place, value = names[-1], key[1].lower()
        if place == "tools" and value not in ("(no type)", "custom"):
            return "a tool that the provider runs"
        if place == "source" and value in ("url", "file"):
            return f"a source of type {value}"
    return None


def chat_way_out(kind, key):
    """The same for the protocol of openai: what the gateway refuses whatever the lists say."""
    plain = re.sub(r"<[^>]*>|\[\]", "", key[0])
    if kind in ("fields", "free", "types") and plain not in ("model", "provider.allow_fallbacks"):  # the second forbids them
        for name in plain.split("."):
            bare = re.sub(r"[_-]", "", name.lower())
            if re.search(r"model|fallback|plugin|websearch|^(route|preset|container|mcpservers|searchparameters|extrabody)s?$", bare):
                return f"the field {name}"
    if kind == "types" and re.search(r"(^|\.)(tools|tool_calls)\[\]$", key[0]) and key[1] != "function":
        return "a tool that is no function"
    return None


class Recording:
    """What the program's own sessions of one folder showed."""

    def __init__(self, folder):
        about = read_json(read(os.path.join(folder, "about.json")), f"{folder}/about.json")
        self.part = about.get("part") if isinstance(about, dict) else None
        if self.part not in PARTS:
            raise Refused(f"{folder}/about.json does not say which part this is: provider or stand-in")
        self.of = (about["program"], about.get("endpoint")) if "program" in about else None
        if self.of and (self.of[0] not in ("opencode", "pi") or self.of[1] not in CHAT_AT):
            raise Refused(f"{folder}/about.json names no program at a kind of endpoint")
        self.signed = set()  # what became of signed reasoning in later requests: same, changed or absent
        sessions = {}
        for f in sorted(glob.glob(os.path.join(glob.escape(folder), "session-*.json"))):
            for line in read(f).splitlines():
                s = read_json(line, f)
                sessions[s.get("session")] = s
        self.entries = collections.defaultdict(set)  # (path, kind, *key) -> sessions
        self.models = {}  # what a session asked for -> (what was sent, sessions)
        self.stops, self.versions = [], set()
        self.unread = collections.Counter()  # requests over a limit of the recorder
        self.cut = set()  # sessions that were stopped before their end
        sent_models = collections.defaultdict(set)
        file = os.path.join(folder, "recording.jsonl")
        for line in read(file).splitlines():
            r = read_json(line, file)
            if r.get("event") not in ("request", "refused") or r.get("session") is None:
                continue
            if r.get("crafted") or r["session"] == "crafted" or (r["method"], r["path"]) == QUIET:
                continue
            name = r["session"]
            if r["event"] == "refused":  # by the recorder, for a limit: it read no body
                self.unread[name] += 1
                continue
            version = sessions.get(name, {}).get("version")
            if not version and self.of and self.part == "provider":  # it cost money, so one that was stopped spoils no other
                self.cut.add(name)
                continue
            if not version:
                raise Refused(f"{file} has a request of {name}, and no session-{name}.json says which program sent it")
            self.versions.add(version)
            (self.read_chat if self.of else self.read_request)(name, r, sent_models)
        for name, sent in sorted(sent_models.items()):
            asked = sessions[name].get("model")
            if len(sent) != 1:
                self.stops.append((f"another model: one session sent {', '.join(sorted(sent))}", name))
            elif not isinstance(asked, str):
                raise Refused(f"{folder}/session-{name}.json does not say which model was asked for")
            else:
                model = next(iter(sent))
                if self.of:
                    if asked != model:
                        self.stops.append((f"another model: {asked} was sent as {model}", name))
                    continue
                before = self.models.setdefault(asked, (model, set()))
                if before[0] != model:
                    self.stops.append((f"another model: {asked} was sent as {before[0]} and as {model}", name))
                before[1].add(name)
        if not self.versions:
            raise Refused(f"{folder} holds no request of a session of the program")

    def read_request(self, name, r, sent_models):
        path, body = r["path"], r.get("body")
        if r["method"] != "POST" or path not in PATHS:
            self.stops.append((f"another path: {r['method']} {path}", name))
            return
        # The recordings of 2026-12-25 hold no values of the query.
        if r.get("query_values", {"beta": "true"}) != {"beta": "true"}:
            self.stops.append((f"a value of the query that is not beta=true, on {path}", name))
        if not isinstance(body, dict):
            self.stops.append((f"a body that is not JSON, on {path}", name))
            return
        for m in body["models"]:
            place, _, model = m.partition(" = ")
            if place == "model" and not odd(model):
                sent_models[name].add(model)
            else:
                self.stops.append((f"a model that is named in another place, on {path}: {m}", name))
        found = [(k, n) for k in ("fields", "types", "free") for n in body[k]]
        found += [(k, n) for k in ("query", "headers", "beta") for n in r[k]]
        for kind, n in found:
            key = entry_of(kind, n)
            why = way_out(kind, key)
            if why:
                self.stops.append((f"a way out, {why}, on {path}: {n}", name))
            elif odd(n):
                self.stops.append((f"a name that was not written out, on {path}: {kind} {n}", name))
            self.entries[(path, kind) + key].add(name)


    def read_chat(self, name, r, sent_models):
        body = r.get("body")
        if r["method"] != "POST" or r["path"] != CHAT_AT[self.of[1]] + CHAT:
            self.stops.append((f"another path: {r['method']} {r['path']}", name))
            return
        if r["query"]:
            self.stops.append((f"a query: {', '.join(r['query'])}", name))
        if not isinstance(body, dict):
            self.stops.append(("a body that is not JSON", name))
            return
        for m in body["models"]:
            place, _, model = m.partition(" = ")
            if place == "model" and not odd(model):
                sent_models[name].add(model)
            else:
                self.stops.append((f"a model that is named in another place: {m}", name))
        self.stops += [(f"a picture or a file that is not data: {n}", name) for n in body["links"] if not n.endswith(" = data")]
        if len({e.partition(" = ")[2] for e in body["efforts"]}) > 1:
            self.stops.append((f"two efforts that differ: {', '.join(body['efforts'])}", name))
        self.signed |= set(r["signed_back"])
        for kind in CHAT_KINDS:
            for n in r["headers"] if kind == "headers" else body[kind]:
                key = entry_of(kind, n)
                why = chat_way_out(kind, key)
                if why:
                    self.stops.append((f"a way out, {why}: {n}", name))
                elif odd(n):
                    self.stops.append((f"a name that was not written out: {kind} {n}", name))
                self.entries[(CHAT, kind) + key].add(name)


def is_alias(name):
    return re.fullmatch(r"[a-z]+", name) is not None


def flatten(lists, name, of):
    """The entries of a file of lists, as {key: set of parts}, and the file."""
    def need(ok, what):
        if not ok:
            raise Refused(f"{name} is not a file of lists: {what}")

    def origin(v, where):
        need(isinstance(v, str) and v in ORIGINS, f"no origin at {where}")
        return ORIGINS[v]

    if of:
        need(isinstance(lists, dict) and set(lists) == {"version", "program", "endpoint", "parts", "signed_reasoning", *CHAT_KINDS}, "its top-level keys")
        need((lists["program"], lists["endpoint"]) == of, "it is for another program or endpoint")
        need(isinstance(lists["signed_reasoning"], bool), "signed_reasoning")
        lists = {**lists, "aliases": {}, "models": {}, "paths": {CHAT: {k: lists[k] for k in CHAT_KINDS}}}
    else:
        need(isinstance(lists, dict) and set(lists) == {"version", "parts", "aliases", "models", "paths"}, "its top-level keys")
    need(all(isinstance(lists[k], dict) for k in ("parts", "aliases", "models", "paths")), "a part that is no object")
    need(isinstance(lists["version"], str) and set(lists["parts"]) <= set(PARTS), "its versions")
    old = {}
    for alias, v in lists["aliases"].items():
        need(isinstance(v, dict) and set(v) == {"model", "origin"}, f"the alias {alias}")
        old[("aliases", alias, v["model"])] = origin(v["origin"], alias)
    for model, v in lists["models"].items():
        old[("models", model)] = origin(v, model)
    for path, kinds in lists["paths"].items():
        need(path in (CHAT, *PATHS) and isinstance(kinds, dict) and set(kinds) == set(CHAT_KINDS if of else KINDS), f"the path {path}")
        for kind, entries in kinds.items():
            need(isinstance(entries, dict), f"{path} {kind}")
            for k, v in entries.items():
                if kind == "types":
                    need(isinstance(v, dict), f"{path} {kind} {k}")
                    for t, o in v.items():
                        old[(path, kind, k, t)] = origin(o, f"{path} {kind} {k}")
                else:
                    old[(path, kind, k)] = origin(v, f"{path} {kind} {k}")
    return old, lists


def word(parts):
    return "both" if len(parts) == 2 else next(iter(parts))


def build(version, versions, entries, of, signed):
    lists = {"version": version, "parts": versions, "aliases": {}, "models": {}, "paths": {}}
    kinds = CHAT_KINDS if of else KINDS
    for key, parts in entries.items():
        o = word(parts)
        if key[0] == "aliases":
            lists["aliases"][key[1]] = {"model": key[2], "origin": o}
        elif key[0] == "models":
            lists["models"][key[1]] = o
        else:
            at = lists["paths"].setdefault(key[0], {k: {} for k in kinds})[key[1]]
            if key[1] == "types":
                at.setdefault(key[2], {})[key[3]] = o
            else:
                at[key[2]] = o
    if of:
        lists = {"version": version, "program": of[0], "endpoint": of[1], "parts": versions, "signed_reasoning": signed, **lists["paths"][CHAT]}
    return json.dumps(lists, indent=2, sort_keys=True, ensure_ascii=True) + "\n"


def show(key):
    if key[0] == "aliases":
        return f"alias {key[1]} = {key[2]}"
    if key[0] == "models":
        return f"full name {key[1]}"
    return f"{key[0]} {key[1]} " + " = ".join(key[2:])


def main(file, folders):
    recordings = [Recording(f) for f in folders]
    if len({r.of for r in recordings}) != 1:
        raise Refused("the records are of more than one program or kind of endpoint")
    of = recordings[0].of
    versions = set().union(*(r.versions for r in recordings))
    if len(versions) != 1:
        raise Refused(f"the records are of more than one version of the program: {', '.join(sorted(versions))}")
    version = next(iter(versions))
    given = {r.part for r in recordings}
    shown = collections.defaultdict(lambda: collections.defaultdict(set))  # key -> part -> sessions
    stops, changed_names = [], {}
    aliases = {}
    for r in recordings:
        stops += [(what, r.part, s) for what, s in r.stops]
        for key, names in r.entries.items():
            shown[key][r.part] |= names
        for asked, (sent, names) in r.models.items():
            if is_alias(asked):
                if aliases.setdefault(asked, sent) != sent:
                    stops.append((f"another model: {asked} was sent as {aliases[asked]} and as {sent}", r.part, min(names)))
                shown[("aliases", asked, sent)][r.part] |= names
            elif asked == sent:
                shown[("models", asked)][r.part] |= names
            else:
                changed_names[asked] = sent
    old, before = flatten(read_json(read(file), file), file, of) if os.path.lexists(file) else ({}, None)

    signed = None
    if of:
        seen = set().union(*(r.signed for r in recordings))
        signed = before["signed_reasoning"] if before and not seen else seen == {"same"}
        if not (seen in ({"same"}, {"absent"}) or not seen and before):
            stops.append((f"signed reasoning came back {' and '.join(sorted(seen)) or 'in no session, so nothing says whether it does'}", "all", "all"))

    result, marks = {}, {}
    for key in set(old) | set(shown):
        now, was = set(shown.get(key, ())), old.get(key, set())
        parts = now | (was - given)
        if not now and was == {"provider"}:
            parts = was
        # An alias has one full name: the one that was seen now wins.
        if key[0] == "aliases" and not now and key[1] in aliases:
            parts = set()
        if parts:
            result[key] = parts
        marks[key] = "gone" if not parts else "new" if not was else "kept" if not now else "same" if parts == was else "changed"
        why = (chat_way_out if of else way_out)(key[1], key[2:]) if key[0] in (CHAT, *PATHS) and not now else None
        if parts and why:
            stops.append((f"a way out, {why}, on {key[0]}: {' = '.join(key[2:])}", file, "no session"))

    if stops:
        by = collections.defaultdict(set)
        for what, part, session in stops:
            by[what].add(f"{part}: {session}")
        for what, who in sorted(by.items()):
            print(f"STOP {what}    [{', '.join(sorted(who))}]")
        print("The lists were not written. A person decides about each line above.")
        return 1

    parts_versions = dict(before["parts"]) if before else {}
    parts_versions.update({p: version for p in given})
    print(f"the lists for {f'{of[0]} {version} at {of[1]}' if of else f'Claude Code {version}'}, from the part with " + " and the part with ".join(f"the {p}" for p in PARTS if p in given))
    if before and before["version"] != version:
        print(f"they were for {before['version']}")
    for p in PARTS:
        if parts_versions.get(p) != version:
            print(f"NOTE the part with the {p} was not made for {version}: the lists do not load until it is")
    senders = collections.defaultdict(set)  # (part, path) -> the sessions that sent anything there
    for key, by_part in shown.items():
        for p, names in by_part.items():
            senders[(p, key[0])] |= names
    for key in sorted(marks):
        who = "; ".join(f"{p}: " + ("all" if key[0] in (CHAT, *PATHS) and shown[key][p] == senders[(p, key[0])] else ", ".join(sorted(shown[key][p])))
                        for p in PARTS if key in shown and shown[key][p])
        print(f"{marks[key]:8}{word(result[key]) if key in result else '-':9} {show(key)}    [{who or 'no session'}]")
    if of:
        print(f"signed reasoning is sent back there: {'yes' if signed else 'no'}")
    for asked, sent in sorted(changed_names.items()):
        print(f"NOTE {asked} was sent as {sent}: a name that the program changes is not on the lists")
    for r in recordings:
        for name, n in sorted(r.unread.items()):
            print(f"NOTE {r.part}: {n} requests of {name} were over its limit and were not read")
        for name in sorted(r.cut):
            print(f"NOTE {r.part}: {name} was stopped before its end, so its requests are left out")
    kept = [k for k, m in marks.items() if m == "kept" and "provider" in given and old[k] == {"provider"}]
    if kept:
        print(f"NOTE {len(kept)} kept: the provider's part showed them before and not now. They stay until a person takes them out")
    count = collections.Counter(marks.values())
    print(", ".join(f"{m} {count[m]}" for m in ("new", "same", "changed", "kept", "gone")))
    temp = f"{file}.new-{os.getpid()}"
    try:
        with open(temp, "x", encoding="utf-8") as f:
            f.write(build(version, parts_versions, result, of, signed))
        os.replace(temp, file)
    except OSError as e:
        raise Refused(f"{file} cannot be written: {e.strerror}") from None
    print(f"written: {file}")
    return 0


if __name__ == "__main__":
    if len(sys.argv) < 3:
        sys.exit("usage: lists.py FILE RECORDS...")
    try:
        sys.exit(main(sys.argv[1], sys.argv[2:]))
    except Refused as e:
        print(f"ygg-gateway-record: {e}", file=sys.stderr)
        sys.exit(2)

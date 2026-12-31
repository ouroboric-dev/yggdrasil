"""The work of ygg-endpoints.sh, which says what each function does.

The rule on the place of a config is that of ygg (CheckPlace in odin, internal/credentials/place.go). ygg itself can't be
asked: it judges the place only of a config that is whole, and it never sees the file that a script copies from.

No YAML is understood here. The place looks for words, hiding looks for urls, and the copy takes a form so plain that a
line can be judged by itself, and refuses the rest.
"""
import ipaddress
import os
import re
import signal
import stat
import sys

KNOWN = [("api.anthropic.com", "claude"), ("openrouter.ai", "openrouter")]


class Refused(Exception):
    pass


def resolve(path):
    """The file that path ends at, with no link in it, and why nothing secret may be named there, or None. It walks one
    name at a time, and judges each folder that holds a link."""
    if not path:
        raise Refused("no file is named")
    if not os.path.isabs(path):
        here = os.environ.get("PWD", "")  # the folder as the caller named it, which can be through a link
        if not (os.path.isabs(here) and os.path.isdir(here) and os.path.samefile(here, ".")):
            here = os.getcwd()
        path = here + "/" + path
    names, folder, links, why = path.split("/"), "/", 0, None
    while names:
        name = names.pop(0)
        if name in ("", "."):
            continue
        if name == "..":
            folder = os.path.dirname(folder)
            continue
        there = os.path.join(folder, name)
        if not stat.S_ISLNK(os.lstat(there).st_mode):
            folder = there
            continue
        why = why or outside(folder)
        links += 1
        if links > 40:
            raise Refused("too many links")
        target = os.readlink(there)
        if target.startswith("/"):
            folder = "/"
        names = target.split("/") + names
    return folder, why or outside(os.path.dirname(folder))


def outside(folder):
    while True:
        try:
            os.lstat(os.path.join(folder, ".git"))
            return ("it is in a git repository, or a link in one leads to it, so an agent can edit it: a config that names "
                    "endpoints or the command of a credential has to stand outside every repository")
        except FileNotFoundError:
            pass
        except OSError as e:  # a place that can't be told is not outside
            return f"its place can't be told: {e.strerror}"
        if folder == "/":
            return None
        folder = os.path.dirname(folder)


def read(path):
    """The bytes of path, and why nothing secret may be named there. The file that is read is the one that was judged."""
    file, why = resolve(path)
    fd = os.open(file, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK)
    with open(fd, "rb") as f:
        if not stat.S_ISREG(os.fstat(fd).st_mode):
            raise Refused("it is not a regular file")
        return f.read(), why


def needs_place(data):
    """Whether the config can name endpoints or a credential's command. When in doubt, yes: a word in a comment counts, and
    a backslash can hide a key."""
    try:
        return bool(re.search(r"\\|\x00|endpoints|credentials|\btoken\b", data.decode()))
    except UnicodeDecodeError:
        return True


ONE_LINE = "write it on the line of its key, in quotes; put a long program in a file, and name the file"
SEVERAL = f"it can be a text of several lines: {ONE_LINE}"
REFERS = "it has an anchor, an alias or a tag: write the value itself, in quotes when it begins with & * or !"
UNCLOSED = "a bracket or a quote does not close on its line: write one `key: value` or one `- value` a line, with no bracket around them"
SIGN = "a value in brackets has a quote or a # within it: put the whole value in quotes"
STRANGE = "it is no plain `key: value` or `- value`: write it so, with a text that has other signs in quotes"
UNSEEN = "it has a tab, or a sign that can't be seen: write spaces"
MARK = "it begins with a byte order mark: save the file without one"
END_OF_ONE = "it ends the document: take the line out"
FIRST = "it begins in the first column and is no plain `key:`: write the config as one document, with each key of the top on a line of its own"
QUOTED = re.compile(r""""(?:[^"\\]|\\.)*"|'(?:[^']|'')*'""")
KEY = re.compile(r"""(?:\w[\w./:@+~-]*?|"[^"\\]*"|'[^']*'):(?= |$)""")
END = re.compile(r" *$| +#.*$")
WORD = re.compile(r"""(?:[^\s\[\]{},"'#:]|:(?![\s\[\]{},]|$))+""")


def flow_end(line, at):
    """Where the brackets that open at `at` have closed."""
    open_, begins = [], False
    while at < len(line):
        c = line[at]
        if c == " ":
            at += 1
            continue
        if c in "[{":
            open_.append("]" if c == "[" else "}")
            begins = True
        elif c in "]}":
            if open_.pop() != c:
                raise Refused(UNCLOSED)
            if not open_:
                return at + 1
            begins = False
        elif c in ",:":
            begins = True
        elif c in "&*!":
            raise Refused(REFERS)
        else:
            m = QUOTED.match(line, at) if begins else None
            m = m or WORD.match(line, at)
            if not m:
                raise Refused(UNCLOSED if begins and c != "#" or line[at - 1 : at + 1] == " #" else SIGN)
            at, begins = m.end(), False
            continue
        at += 1
    raise Refused(UNCLOSED)


def has_value(line, at):
    """Whether a value stands at `at`, which then ends on this line."""
    c = line[at : at + 1]
    if c in ("", "#"):
        return False
    if c in "&*!":
        raise Refused(REFERS)
    if c in "|>":
        raise Refused(SEVERAL)
    if c in "[{":
        at = flow_end(line, at)
    elif c in "\"'":
        m = QUOTED.match(line, at)
        if not m:
            raise Refused(SEVERAL)
        at = m.end()
    else:
        text = re.split(" +#", line[at:])[0].rstrip()
        if c in "]},%@`" or re.match(r"[-?:]( |$)", text) or ": " in text or text.endswith(":"):
            raise Refused(STRANGE)
        return True
    if not END.match(line, at):
        raise Refused(STRANGE)
    return True


def plain(line, before):
    """Judge one line of the block. `before` and the result are the column of the innermost key or dash, and whether it has
    its value: a line that is deeper than one that has its value would be more of that value."""
    if not line.isprintable():
        raise Refused(UNSEEN)
    at = indent = len(line) - len(line.lstrip(" "))
    if before and before[1] and indent > before[0]:
        raise Refused(SEVERAL)
    column = None
    while re.match(r"-( |$)", line[at:]):
        column, at = at, at + 1
        at += len(line[at:]) - len(line[at:].lstrip(" "))
    key = KEY.match(line, at)
    if key:
        column, at = at, key.end()
        at += len(line[at:]) - len(line[at:].lstrip(" "))
    if line.startswith("<<:", at):
        raise Refused(REFERS)
    if column is None:  # { ... } or [ ... ] on the line below its key
        if not (before and indent > before[0] and line[at] in "[{"):
            raise Refused(SEVERAL if before and indent > before[0] and line[at] not in "&*!?" else REFERS if line[at] in "&*!" else STRANGE)
        column = before[0]
    return column, has_value(line, at)


def block_of(data):
    """The lines of the endpoints block, as they are, without those that are empty or a comment. None: there is no such
    block. Any form in which a line can't be judged by itself is refused."""
    try:
        text = data.decode()
    except UnicodeDecodeError:
        raise Refused("it is not UTF-8 text") from None
    taken, before, on, seen, begun = [], None, False, 0, False
    for n, whole in enumerate(text.split("\n"), 1):
        line = whole.removesuffix("\r")
        try:
            if line[:1] == "\ufeff":
                raise Refused(MARK)
            if re.search("[\x00-\x08\x0b-\x1f\x7f-\x9f\u2028\u2029\ufeff]", line):
                raise Refused(UNSEEN)
            if re.match(" *(#|$)", line):
                continue
            if line[0] not in " \t":
                if re.match("---( +#.*| *)$", line) and not begun:
                    begun = True
                    continue
                if re.match("\\.\\.\\.( |$)", line):
                    raise Refused(END_OF_ONE)
                key = KEY.match(line)
                # below a key that is not endpoints, a list and a closing bracket can stand there
                if not (key and "\\" not in line[: key.end()]) and not (begun and not on and re.match(r"- |-$|[\]}]", line)):
                    raise Refused(FIRST)
                begun = True
                if key:
                    on = key[0].strip("\"':") == "endpoints"
                    seen += on
                    if on and key[0] != "endpoints:":
                        raise Refused("the key has quotes: write `endpoints:`")
                    if seen > 1 and on:
                        raise Refused("it is a second `endpoints`: write one")
                    before = None
            elif not begun:
                raise Refused(FIRST)
            if on:
                before = plain(line, before)
                taken.append(whole)
        except Refused as e:
            raise Refused(f"line {n}: {e}") from None
    return taken or None


def write_new(path, text):
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
    try:
        with open(fd, "w", encoding="utf-8") as f:
            os.fchmod(fd, 0o600)
            f.write(text)
    except BaseException:
        os.unlink(path)
        raise


URL = re.compile(r"""https?://(?:[^\s/"'@]*@)?(\[[^\]\s]*\]|[^\s:/,"'}?#\[\]\\]+)""", re.I)


def hosts_of(text):
    """{host: name} of each url in the whole config. The name is that of its entry in the block, as far as a line shows it."""
    on, name, indent, found, others = False, "", None, {}, {}
    for line in text.splitlines():
        if re.match(r"""(["']?)endpoints\1\s*:""", line):
            on = True
        elif line[:1] not in ("", " ", "\t", "#", "}"):
            on = False
        note = line.lstrip().startswith("#")
        key = re.match(r"""( +)["']?([a-z][a-z0-9-]*)["']?\s*:""", line) if on else None
        if key and (indent is None or len(key[1]) <= indent):
            indent, name = len(key[1]), key[2]
        for url in URL.finditer(line):
            before = re.findall(r"""([a-z][a-z0-9-]*)["']?\s*:\s*\{[^{}]*$""", line[: url.start()])
            host = url[1].strip("[]").lower()
            if on and not note and (before or name):
                found.setdefault(host, before[-1] if before else name)
            else:
                others.setdefault(host, "[host]")
    return {**others, **dict(KNOWN), **found}


def unread(data):
    """Why a url of the config can have been missed, or None."""
    try:
        text = data.decode()
    except UnicodeDecodeError:
        return "it is not UTF-8 text"
    if "\x00" in text:
        return "it is not UTF-8 text"
    hidden = re.search(r"\\(?:[xuU/]|\r?$)", text, re.M)  # a sign by its number, or a line that goes on in the next
    if hidden:
        return f"line {text.count(chr(10), 0, hidden.start()) + 1} has a \\ that can hide a url"
    for m in re.finditer(r"""^(?![ \t]*#).*?(?<![\w-])url["']?[ \t]*:(?=\s)""", text, re.M):
        rest = text[m.end() :]
        value = re.match(r"""\s*(?:[&!]\S*\s+)*["']?""", rest)
        if not re.match(r"\s*\*\w", rest) and not (URL.match(rest, value.end())):
            return f"the url in line {text.count(chr(10), 0, m.end()) + 1} is no plain http:// or https:// one"
    return None


def address(word):
    try:
        ip = ipaddress.ip_address(word)
    except ValueError:
        return None
    return getattr(ip, "ipv4_mapped", None) or ip


PORT = r"(?::\d{1,5}(?!\d))?"
# What stands before a word and is no part of it: the colours of a terminal, and an escape in a string of JSON.
BETWEEN = re.compile(r"(\x1b\[[0-9;?]*[ -/]*[@-~]|\\u[0-9A-Fa-f]{4}(?:\[[0-9;]*m)?|\\[nrt])")
IPV4 = r"\d{1,3}(?:\.\d{1,3}){3}"
IPV6 = r"(?:(?:[0-9A-Fa-f]{0,4}:){2,}" + IPV4 + r"|[0-9A-Fa-f]{0,4}(?::[0-9A-Fa-f]{0,4}){2,})"
ADDRESS = re.compile(rf"\[(?P<in>{IPV6})(?:%[\w.-]+)?\]{PORT}"
                     rf"|(?<![\w:.])(?P<key>[A-Za-z_]\w*:)??(?P<six>{IPV6})(?:%[\w.-]*\w)?(?!\w)"
                     rf"|(?<![\d.])(?P<four>{IPV4})(?!\.?\d){PORT}")
# A line with one of these speaks of the network, so four numbers are an address there. Elsewhere they can be a version.
NETWORK = re.compile(r"://|->|\b(?:dial|look(?:ing|ed)?[ -]?up|resolv\w*|connect\w*|address\w*|addr|ip|host|refused|unreachable|"
                     r"time(?:d )?out)\b", re.I)


def hide(text, found):
    by_ip = {address(h): n for h, n in found.items() if address(h)}
    rules = []
    for host, name in sorted(found.items(), key=lambda p: (-len(p[0]), p)):
        if address(host) or host == "localhost":
            continue
        word = re.escape(host)
        if "." in host:  # a name below it, or with the domain of this network after it, says as much
            rule = rf"(?<![\w.-])(?:[\w-]+\.)*{word}(?:\.[\w-]+)*(?![\w-]){PORT}"
        else:  # a common word, perhaps: not a part of a path or of a longer name, but for the domain of this network
            rule = (rf"(?:(?<=//)|(?<=lookup )|(?<=looking up )){word}(?:\.[\w-]+)*(?![\w-]){PORT}"
                    rf"|(?<![\w.-])(?<!(?<!/)/){word}(?![\w-]|\.\w){PORT}")
        rules.append((re.compile(rule, re.I), name))
    out = []
    for line in text.splitlines(keepends=True):
        parts, named, network = BETWEEN.split(line), set(), NETWORK.search(line)
        for rule, name in rules:
            for i in range(0, len(parts), 2):
                parts[i], n = rule.subn(name, parts[i])
                if n:
                    named.add(name)

        def other(m, named=named, network=network):
            word, tail = m["in"] or m["six"] or m["four"], ""
            ip = address(word)
            if ip is None and m["six"] and word.endswith(":"):  # as in "dial fd00::1: refused"
                word, tail = word[:-1], ":"
                ip = address(word)
            if ip is None or ip.is_loopback or ip.is_unspecified:
                return m[0]
            if m["four"] and ip not in by_ip and ip.is_global and not (named or network or m[0] != m["four"]):
                return m[0]
            return (m["key"] or "") + (by_ip.get(ip) or (next(iter(named)) if len(named) == 1 else "[address]")) + tail

        out.append("".join(p if i % 2 else ADDRESS.sub(other, p) for i, p in enumerate(parts)))
    return "".join(out)


def main(args):
    what, files = (args[0], args[1:]) if args else ("", [])
    try:
        if what == "place" and len(files) == 1:
            data, why = read(files[0])
            if why and needs_place(data):
                raise Refused(why)
        elif what == "copy" and len(files) in (1, 2):
            data, why = read(files[0])
            lines = block_of(data)
            if not lines:
                return 3
            if why:
                raise Refused(why)
            if len(files) == 2:
                try:
                    write_new(files[1], "\n".join(lines) + "\n")
                except OSError as e:
                    raise Refused(f"its endpoints can't be written to {files[1]}: {e.strerror}") from None
        elif what == "hide":
            found = dict(KNOWN)
            for file in files:
                with open(file, "rb") as f:
                    data = f.read()
                for host, name in hosts_of(data.decode(errors="replace")).items():
                    if found.get(host, "[host]") == "[host]" or (file == files[0] and host in dict(KNOWN)):
                        found[host] = name
                why = unread(data)
                if why:
                    print(f"{file}: {why}, so the host of an endpoint can still be in the text: read it before you paste it",
                          file=sys.stderr)
            text = sys.stdin.buffer.read().decode(errors="surrogateescape")
            sys.stdout.buffer.write(hide(text, found).encode(errors="surrogateescape"))
        else:
            print("usage: ygg_config_place FILE | ygg_endpoints_copy FROM [TO] | ygg_endpoints_hide [FILE...]", file=sys.stderr)
            return 2
    except (Refused, OSError) as e:
        file = getattr(e, "filename", None) if what == "hide" else None
        print(f"{file or (files[0] if files else what)}: {e.strerror if isinstance(e, OSError) else e}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    for sig in (signal.SIGTERM, signal.SIGHUP):  # so that write_new takes its file away
        if signal.getsignal(sig) != signal.SIG_IGN:  # nohup
            signal.signal(sig, lambda n, _: sys.exit(128 + n))
    sys.exit(main(sys.argv[1:]))

"""A made-up server of the OpenAI protocol on 127.0.0.1, for ygg-smoke-local.sh. No model: what a session is answered
stands in the file of orders, by the word NAME of `[session NAME]` in its prompt.
  python3 -I standin.py FOLDER
FOLDER holds `credential` (the one that the server takes) and `orders.json`, read again at each request. The server writes
`port` when it listens, and a line for each request, and for the end of each answer, to `log.jsonl`. No line holds a
credential: it says whether the request had the right one, and whether what the tools gave the session shows any.
An order: {"steps": [COMMAND, ...]  what the session's shell is told to run, one an answer
           "summary": TEXT          what it then submits
           "cut": COMMAND           the session's first answer breaks off: the call of the shell with COMMAND is there, the end
                                    of the answer is not, and the line stays open. A session that takes it for whole runs it
           "wait": SECONDS          no byte of the session's first answer for so long
           "pause": SECONDS         nothing between the two pieces of the session's first answer for so long
           "hold": NUMBER}          a request that has the results of so many commands, or more, waits until a new file of
                                    orders has no such hold: the session stands still meanwhile, with its sandbox up
and "load": SECONDS beside the sessions: a model that is loaded by the first request, which waits for it, as does each
that comes meanwhile.
"""
import http.server
import json
import pathlib
import re
import select
import sys
import threading
import time

folder = pathlib.Path(sys.argv[1])
credential = (folder / "credential").read_text().strip()
lock, asked, first = threading.Lock(), set(), []
MADE_UP = re.compile(r"made-up-[0-9a-f]{16}")  # the form of every credential of the smoke


def note(**line):
    with lock, open(folder / "log.jsonl", "a", encoding="utf-8") as f:
        f.write(json.dumps({"at": round(time.time(), 1), **line}) + "\n")


def text_of(message):
    said = message.get("content") or ""
    return said if isinstance(said, str) else "".join(p.get("text", "") for p in said)


class Server(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *_):
        pass

    def answer(self, status, body):
        data = json.dumps(body).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def chunk(self, data):
        self.wfile.write(b"%x\r\n%s\r\n" % (len(data), data))
        self.wfile.flush()

    def do_POST(self):
        raw = self.rfile.read(int(self.headers.get("Content-Length") or 0)).decode()
        given = self.headers.get("Authorization") or ""
        body = json.loads(raw)
        orders = json.loads((folder / "orders.json").read_text())
        messages, stream = body.get("messages", []), bool(body.get("stream"))
        found = re.search(r"\[session ([a-z-]+)\]", raw)
        name = found.group(1) if found else ""
        results = [text_of(m) for m in messages if m.get("role") == "tool"]
        right = given == "Bearer " + credential
        note(event="request", small=not stream, path=self.path, model=body.get("model"), session=name, given=len(results), credential="right" if right else "wrong" if given else "none",
             shown=bool(MADE_UP.search("".join(results))), results=re.findall(r"RESULT\[[^\]]*\]", "".join(results)))
        if not right:
            return self.answer(401, {"error": {"message": "made up", "code": 401}})
        with lock:
            first.append(time.time())
        time.sleep(max(0, first[0] + orders.get("load", 0) - time.time()))
        base = {"id": "made-up", "created": 1, "model": body.get("model")}
        if not stream:
            self.answer(200, {**base, "object": "chat.completion", "choices": [{"index": 0, "finish_reason": "length", "message": {"role": "assistant", "content": "ok"}}],
                              "usage": {"prompt_tokens": 7, "completion_tokens": 1, "total_tokens": 8}})
            return note(event="end", session=name, small=True, how="whole")
        while (order := json.loads((folder / "orders.json").read_text()).get(name, {})).get("hold", len(results) + 1) <= len(results) and body.get("tools"):
            if self.gone(0.3):
                return note(event="end", session=name, small=False, how="closed")
        with lock:
            begins = name not in asked
            asked.add(name)
        if begins and self.gone(order.get("wait", 0)):
            return note(event="end", session=name, small=False, how="closed")
        steps, cut, finish = order.get("steps", []), begins and "cut" in order, "tool_calls"
        if not body.get("tools") or len(results) > len(steps):
            delta, finish = {"content": "ok"}, "stop"
        elif cut or len(results) < len(steps):
            delta = self.call("bash", {"command": order["cut"] if cut else steps[len(results)], "description": "made up"})
        else:
            tool = next(t["function"]["name"] for t in body["tools"] if t["function"]["name"].endswith("ygg_submit"))
            delta = self.call(tool, {"output": {"summary": order.get("summary", "made up")}})
        how = "closed"
        try:
            self.send_response(200)
            self.send_header("Content-Type", "text/event-stream")
            self.send_header("Transfer-Encoding", "chunked")
            self.end_headers()
            self.say(base, {"role": "assistant", **delta}, None)
            if cut:
                note(event="half", session=name)
            if self.gone(600 if cut else order.get("pause", 0) if begins else 0) or cut:
                self.close_connection = True
            else:
                self.say(base, {}, finish)
                self.chunk(b"data: [DONE]\n\n")
                self.wfile.write(b"0\r\n\r\n")
                how = "whole"
        except OSError:
            self.close_connection = True
        note(event="end", session=name, small=False, how=how)

    def gone(self, seconds):
        """Waits, and says whether the other side left meanwhile."""
        if seconds and select.select([self.connection], [], [], seconds)[0]:
            self.close_connection = True
            return True
        return False

    def call(self, tool, arguments):
        return {"tool_calls": [{"index": 0, "id": f"call_{time.time_ns()}", "type": "function", "function": {"name": tool, "arguments": json.dumps(arguments)}}]}

    def say(self, base, delta, finish):
        usage = {"prompt_tokens": 7, "completion_tokens": 5, "total_tokens": 12}
        self.chunk(b"data: " + json.dumps({**base, "object": "chat.completion.chunk", "choices": [{"index": 0, "delta": delta, "finish_reason": finish}], "usage": usage}).encode() + b"\n\n")


server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Server)
server.daemon_threads = True
(folder / "port.new").write_text(str(server.server_address[1]))
(folder / "port.new").rename(folder / "port")
server.serve_forever()

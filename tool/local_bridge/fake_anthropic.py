#!/usr/bin/env python3
"""Scripted Anthropic API for Claude Code. Usage: fake_anthropic.py <port> <requests.jsonl to write>

A marker in the newest user message decides what the turn does; anything else is answered "Scripted answer."
  SAY <text>          answer with that text
  CALL <tool> <json>  call that tool once with those arguments, then give the default answer
  PLAN <json list>    each model request of that session's main agent takes the next step, across turns:
                        {"text": s}                answer after s seconds, which ends the turn
                        {"bash": s}                a shell call of s seconds
                        {"bgbash": s}              the same in the background
                        {"agent": [n, s]}          a background sub-agent that makes n shell calls of s seconds each
                      "usage": n on a step reports n input tokens; 990000 makes Claude Code compact by itself"""
import json
import re
import sys
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

plans = {}
lock = threading.Lock()


def texts(message):
    content = message["content"]
    return [content] if isinstance(content, str) else [b["text"] for b in content if b.get("type") == "text"]


def shell(seconds, **extra):
    # perl, because Claude Code refuses a plain foreground sleep.
    return "Bash", dict(command=f"perl -e 'sleep {seconds}; print q(slept)'", description="wait", **extra)


def decide(request, session):
    """What to answer: (kind, plan step, text or (tool name, arguments))."""
    messages = request["messages"]
    newest = []
    for message in reversed(messages):
        if message["role"] == "assistant":
            break
        newest.insert(0, message)
    text = "\n".join(t for m in newest for t in texts(m))
    first = "\n".join(texts(messages[0]))
    results = json.dumps(messages).count('"tool_result"')
    answered = '"tool_result"' in json.dumps(newest)

    if "detailed summary of" in text:
        return "compact", {}, "<summary>Earlier work, summarised.</summary>"
    if not request.get("tools"):
        return "side", {}, "Scripted answer."
    if work := re.search(r"SUBWORK (\d+) (\d+)", first):
        return "sub", {}, shell(int(work[2])) if results < int(work[1]) else "subdone"
    if (plan := re.search(r"PLAN (\[.*\])", text)) and not answered:
        plans[session] = plans.get(session) or json.loads(plan[1])
    if plans.get(session):
        step = plans[session].pop(0)
        if "agent" in step:
            work = "SUBWORK {} {}".format(*step["agent"])
            sub = dict(description="sub", prompt=work, subagent_type="general-purpose", run_in_background=True)
            return "plan", step, ("Agent", sub)
        if "bash" in step:
            return "plan", step, shell(step["bash"], timeout=600000)
        if "bgbash" in step:
            return "plan", step, shell(step["bgbash"], run_in_background=True)
        return "plan", step, "step done"  # the handler waits step["text"] seconds first
    if (call := re.search(r"CALL (\S+) (\{.*\})", text)) and not answered:
        return "call", {}, (call[1], json.loads(call[2]))
    if say := re.search(r"SAY (.+)", text):
        return "say", {}, say[1]
    return "main", {}, "Scripted answer."


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        self.send_response(200 if self.path == "/health" else 404)
        self.end_headers()

    def do_HEAD(self):
        self.do_GET()

    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers["content-length"])))
        if "count_tokens" in self.path or "/messages" not in self.path:
            self.send_response(200 if "count_tokens" in self.path else 404)
            self.end_headers()
            self.wfile.write(b'{"input_tokens":10}')
            return
        session = self.headers.get("x-claude-code-session-id")
        with lock:
            kind, step, content = decide(request, session)
            summary = dict(t=time.time(), session=session, kind=kind, step=step, answer=content)
            print(json.dumps(summary), file=out, flush=True)
        time.sleep(step.get("text", 0))

        def event(name, **data):
            self.wfile.write(f"event: {name}\ndata: {json.dumps(dict(type=name, **data))}\n\n".encode())
            self.wfile.flush()

        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.end_headers()
        message = dict(id=f"msg_{uuid.uuid4().hex}", type="message", role="assistant", model=request.get("model"))
        usage = dict(input_tokens=step.get("usage", 10), output_tokens=1)
        event("message_start", message=dict(message, content=[], stop_reason=None, stop_sequence=None, usage=usage))
        if isinstance(content, str):
            block, delta = dict(type="text", text=""), dict(type="text_delta", text=content)
            stop_reason = "end_turn"
        else:
            name, arguments = content
            block = dict(type="tool_use", id=f"toolu_{uuid.uuid4().hex[:20]}", name=name, input={})
            delta = dict(type="input_json_delta", partial_json=json.dumps(arguments))
            stop_reason = "tool_use"
        event("content_block_start", index=0, content_block=block)
        event("content_block_delta", index=0, delta=delta)
        event("content_block_stop", index=0)
        event("message_delta", delta=dict(stop_reason=stop_reason, stop_sequence=None), usage=dict(output_tokens=5))
        event("message_stop")


if __name__ == "__main__":
    out = open(sys.argv[2], "a")
    ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Handler).serve_forever()

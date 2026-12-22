#!/usr/bin/env python3
"""Stands in for `claude` in the sandbox (TAP=1) and logs its stream-json frames, both ways, to $TAP_DIR.
Streaming deltas are left out."""
import json
import os
import signal
import subprocess
import sys
import threading
import time

REAL = os.environ["REAL_CLAUDE"]
if "stream-json" not in sys.argv:
    os.execv(REAL, ["claude", *sys.argv[1:]])

session = next((a.split("=", 1)[1] for a in sys.argv if a.startswith(("--session-id=", "--resume="))), "none")
out = open(f"{os.environ['TAP_DIR']}/frames-{session}.jsonl", "a")
lock = threading.Lock()
claude = subprocess.Popen([REAL, *sys.argv[1:]], stdin=subprocess.PIPE, stdout=subprocess.PIPE)
for number in (signal.SIGTERM, signal.SIGINT, signal.SIGHUP):
    signal.signal(number, lambda received, _: claude.send_signal(received))


def log(direction, line):
    try:
        frame = json.loads(line)
    except ValueError:
        frame = dict(raw=line[:300].decode("utf8", "replace"))
    if frame.get("type") == "stream_event" and (frame.get("event") or {}).get("type") != "message_start":
        return
    with lock:
        out.write(json.dumps(dict(t=time.time(), dir=direction, frame=frame)) + "\n")
        out.flush()


def pump_input():
    for line in sys.stdin.buffer:
        log("in", line)
        claude.stdin.write(line)
        claude.stdin.flush()
    claude.stdin.close()


threading.Thread(target=pump_input, daemon=True).start()
for line in claude.stdout:
    log("out", line)
    sys.stdout.buffer.write(line)
    sys.stdout.buffer.flush()
os._exit(claude.wait() & 0xFF)

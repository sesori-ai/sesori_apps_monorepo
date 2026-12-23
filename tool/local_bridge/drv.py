#!/usr/bin/env python3
"""Small client for the bridge's debug HTTP server. Usage: drv.py <sandbox dir> <METHOD> <path> [json body]
From Python: `from drv import req, create, prompt`. It only talks to the bridge up.sh started in that folder."""
import json
import pathlib
import subprocess
import sys
import urllib.error
import urllib.request


def own_port(sandbox):
    """The sandbox's debug port, once the process listening there is known to be this sandbox's own."""
    folder = str(sandbox).rstrip("/")
    port = pathlib.Path(folder, "debug-port").read_text().strip()
    listener = ["lsof", "-nP", "-t", f"-iTCP:{port}", "-sTCP:LISTEN"]
    pids = subprocess.run(listener, capture_output=True, text=True).stdout.split()
    if not pids:
        raise urllib.error.URLError(f"no bridge listens on port {port}")
    for pid in pids:
        command = subprocess.run(["ps", "-ww", "-o", "command=", "-p", pid], capture_output=True, text=True).stdout
        if f"{folder}/" not in command:
            sys.exit(f"port {port} belongs to pid {pid}, not to {folder}: nothing sent")
    return port


def req(sandbox, method, path, body=None, timeout=120):
    port = own_port(sandbox)
    data = None if body is None else json.dumps(body).encode()
    headers = {"content-type": "application/json"}
    request = urllib.request.Request(f"http://127.0.0.1:{port}{path}", data, headers, method=method)
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            text = response.read().decode()
            return response.status, json.loads(text) if text[:1] in ("{", "[") else text
    except urllib.error.HTTPError as error:
        return error.code, error.read().decode()


def message(text):
    unset = dict.fromkeys(["agent", "model", "command", "commandSource", "variant"])
    return dict(unset, parts=[dict(type="text", text=text)], fastMode=False)


def create(sandbox, project_dir, text):
    """Starts a Claude Code session in a folder with its first prompt."""
    body = dict(message(text), projectId=project_dir, pluginId="claude", dedicatedWorktree=False, accountId=None)
    return req(sandbox, "POST", "/session/create", body)


def prompt(sandbox, session_id, text):
    return req(sandbox, "POST", "/session/prompt_async", dict(message(text), sessionId=session_id, promptId=None))


if __name__ == "__main__":
    sandbox, method, path, *body = sys.argv[1:]
    status, answer = req(sandbox, method, path, json.loads(body[0]) if body else None)
    print(status, json.dumps(answer))

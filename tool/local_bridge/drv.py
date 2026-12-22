#!/usr/bin/env python3
"""Small client for the bridge's debug HTTP server. Usage: drv.py <debug port> <METHOD> <path> [json body]
From Python: `from drv import req, create, prompt`."""
import json
import sys
import urllib.error
import urllib.request


def req(port, method, path, body=None, timeout=120):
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


def create(port, project_dir, text):
    """Starts a Claude Code session in a folder with its first prompt."""
    body = dict(message(text), projectId=project_dir, pluginId="claude", dedicatedWorktree=False, accountId=None)
    return req(port, "POST", "/session/create", body)


def prompt(port, session_id, text):
    return req(port, "POST", "/session/prompt_async", dict(message(text), sessionId=session_id, promptId=None))


if __name__ == "__main__":
    port, method, path, *body = sys.argv[1:]
    status, answer = req(int(port), method, path, json.loads(body[0]) if body else None)
    print(status, json.dumps(answer))

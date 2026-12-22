#!/usr/bin/env python3
"""Local stand-in for the Sesori login server. Usage: auth_stub.py <port> <token.json to write>

Knows one made-up user, whom any email and password signs in, and writes that user's sign-in for the bridge.
The relay checks tokens against /auth/public-key, so they are really signed, with a key that exists only in this
process's memory: openssl gets it through a pipe. Anything unknown is answered with 404; every request is logged."""
import base64
import json
import os
import subprocess
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

USER = dict(
    id="local-user",
    provider="email",
    providerUserId="local-user",
    providerUsername="Local Tester",
    email="local@example.test",
)
BRIDGE_ID = "br_local0001"  # the relay wants br_ and 8 to 32 characters

KEY = subprocess.run(["openssl", "genrsa", "2048"], capture_output=True, check=True).stdout
PUBLIC_KEY = subprocess.run(["openssl", "rsa", "-pubout"], input=KEY, capture_output=True, check=True).stdout
bridges = {}
device_keys = []


def b64url(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def sign(data):
    read_end, write_end = os.pipe()
    os.write(write_end, KEY)  # far below the pipe's buffer size, so this cannot block
    os.close(write_end)
    try:
        command = ["openssl", "dgst", "-sha256", "-sign", f"/dev/fd/{read_end}"]
        return subprocess.run(command, input=data, capture_output=True, check=True, pass_fds=[read_end]).stdout
    finally:
        os.close(read_end)


def jwt(kind):
    now = int(time.time())
    claims = dict(iss="auth-backend", aud="mobile", userId=USER["id"], tokenType=kind, iat=now, exp=now + 86400)
    body = ".".join(b64url(json.dumps(part).encode()) for part in (dict(alg="RS256", typ="JWT"), claims))
    return f"{body}.{b64url(sign(body.encode()))}"


def tokens():
    return dict(accessToken=jwt("access"), refreshToken=jwt("refresh"))


def answer(method, path, body):
    """The response body for a request, or None when this stand-in does not know it."""
    now = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    match method, path.strip("/").split("/"):
        case "GET", ["health"]:
            return dict(status="ok")
        case "GET", ["auth", "me"]:
            return dict(user=USER)
        case "POST", ["auth", "email"]:
            return dict(tokens(), user=USER, accountStatus="existing")
        case "POST", ["auth", "refresh"]:
            return dict(tokens(), user=USER)
        case "POST", ["auth", "logout"]:
            return {}
        case "GET", ["auth", "bridges"]:
            return dict(bridges=list(bridges.values()))
        case "POST", ["auth", "bridges"]:
            bridge_id = body.get("bridgeId") or BRIDGE_ID
            known = bridges.get(bridge_id, dict(addedAt=now, identityKey=None))
            bridges[bridge_id] = dict(
                known,
                id=bridge_id,
                name="Local bridge",
                hostname="local",
                platform=body.get("platform"),
                kind=body.get("kind"),
                status="active",
                lastSeenAt=now,
            )
            return bridges[bridge_id]
        case "PUT", ["auth", "bridges", bridge_id, "identity-key"] if bridge_id in bridges:
            bridges[bridge_id]["identityKey"] = body["identityKey"]
            return {}
        case "GET", ["auth", "device-keys"]:
            return dict(deviceKeys=device_keys, legacyClientsRefused=False)
        case "POST", ["auth", "device-keys"]:
            device_keys.append(dict(publicKey=body["publicKey"], createdAt=now))
            return {}
        case "GET", ["auth", "app-clients", "status"]:
            return dict(registered=True)
    return None


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def respond(self):
        path = self.path.split("?")[0]
        length = int(self.headers.get("content-length") or 0)
        body = self.rfile.read(length)
        if path == "/auth/public-key":
            code, kind, data = 200, "application/x-pem-file", PUBLIC_KEY
        else:
            found = answer(self.command, path, json.loads(body) if body else {})
            code, kind = 404 if found is None else 200, "application/json"
            data = json.dumps(dict(error="not in the local stand-in") if found is None else found).encode()
        print(time.strftime("%H:%M:%S"), self.command, path, code, flush=True)
        self.send_response(code)
        self.send_header("content-type", kind)
        self.send_header("content-length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    do_GET = do_POST = do_PUT = do_PATCH = do_DELETE = respond


if __name__ == "__main__":
    port, token_file = int(sys.argv[1]), sys.argv[2]
    with open(os.open(token_file, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600), "w") as out:
        json.dump(dict(tokens(), lastProvider="email"), out)
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()

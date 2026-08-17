#!/usr/bin/env python3
"""Talk to a running prime-repl daemon. See daemon.py for the protocol.

Usage:
    client.py <socket> ping
    client.py <socket> vars
    client.py <socket> reset
    client.py <socket> exec "<code>"
    client.py <socket> exec @path/to/file.py
"""

from __future__ import annotations

import json
import socket
import sys


def _send(socket_path: str, request: dict) -> dict:
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.connect(socket_path)
        sock.sendall((json.dumps(request) + "\n").encode("utf-8"))
        sock.shutdown(socket.SHUT_WR)
        chunks = []
        while True:
            chunk = sock.recv(65536)
            if not chunk:
                break
            chunks.append(chunk)
    return json.loads(b"".join(chunks).decode("utf-8"))


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__, file=sys.stderr)
        return 2

    socket_path, cmd = sys.argv[1], sys.argv[2]

    if cmd == "exec":
        if len(sys.argv) < 4:
            print("exec needs a code string or @file argument", file=sys.stderr)
            return 2
        arg = sys.argv[3]
        code = open(arg[1:], encoding="utf-8").read() if arg.startswith("@") else arg
        reply = _send(socket_path, {"cmd": "exec", "code": code})
        sys.stdout.write(reply.get("stdout", ""))
        if reply.get("stderr"):
            sys.stderr.write(reply["stderr"])
        if reply.get("error"):
            sys.stderr.write(reply["error"])
            return 1
        return 0

    reply = _send(socket_path, {"cmd": cmd})
    print(json.dumps(reply, indent=2))
    return 0 if "error" not in reply else 1


if __name__ == "__main__":
    raise SystemExit(main())

#!/usr/bin/env python3
"""Persistent Python namespace server — the token-savings engine behind the
`prime-repl` skill.

Why this exists (design note, not user-facing):
Prime Agent's RLM keeps a real Jupyter/IPython kernel alive across an entire
agent session so large data can live as *variables* instead of *text in the
model's context*. That specific mechanism (ipykernel + a Comm bridge back to
a TypeScript host process) is inseparable from Prime Agent's own host and
cannot run standalone. This file reproduces the *effect* — one namespace,
alive across many tool calls, reachable without paying to reprint its
contents — using nothing but the standard library, so it works anywhere
Python 3 does and needs no host process on the other end.

Protocol: a Unix domain socket. Each request is one line of JSON, terminated
by \\n. Each reply is one line of JSON, terminated by \\n. Requests:
  {"cmd": "exec", "code": "..."}   -> run code, return captured stdout/stderr
  {"cmd": "vars"}                  -> list live variables without printing them
  {"cmd": "reset"}                 -> clear the namespace
  {"cmd": "ping"}                  -> liveness check
  {"cmd": "shutdown"}              -> reply ok, then stop the server cleanly
"""

from __future__ import annotations

import argparse
import contextlib
import io
import json
import os
import socketserver
import sys
import traceback


class _Namespace:
    """The one thing this whole daemon exists to keep alive: a dict that
    outlives any single request, exactly like a REPL's global scope."""

    def __init__(self) -> None:
        self.reset()

    def reset(self) -> None:
        self.globals: dict = {"__name__": "__prime_repl__"}

    def describe(self) -> list[dict]:
        """A `vars` listing: name, type, and a cheap size hint — enough to
        decide what to look at next without ever printing the value itself."""
        out = []
        for name, value in self.globals.items():
            if name.startswith("__"):
                continue
            size = None
            try:
                size = len(value)  # type: ignore[arg-type]
            except TypeError:
                pass
            out.append({"name": name, "type": type(value).__name__, "len": size})
        return out


class _Handler(socketserver.StreamRequestHandler):
    def handle(self) -> None:
        raw = self.rfile.readline()
        if not raw:
            return
        try:
            request = json.loads(raw.decode("utf-8"))
        except json.JSONDecodeError as exc:
            self._reply({"error": f"bad request: {exc}"})
            return

        cmd = request.get("cmd")
        ns: _Namespace = self.server.namespace  # type: ignore[attr-defined]

        if cmd == "ping":
            self._reply({"ok": True})
        elif cmd == "reset":
            ns.reset()
            self._reply({"ok": True})
        elif cmd == "vars":
            self._reply({"vars": ns.describe()})
        elif cmd == "exec":
            self._reply(self._run(ns, request.get("code", "")))
        elif cmd == "shutdown":
            self._reply({"ok": True})
            # Deferred to a fresh thread: shutting the server down from
            # inside the request thread that is handling it deadlocks
            # socketserver's own shutdown() call.
            import threading

            threading.Thread(target=self.server.shutdown, daemon=True).start()
        else:
            self._reply({"error": f"unknown cmd: {cmd!r}"})

    # A safety net, not the primary defence — the primary defence is the
    # discipline the skill document teaches (compute, then print small). This
    # exists for the moment that discipline is forgotten: an accidental
    # `print(huge_thing)` should degrade to a loud, cheap warning instead of
    # silently spending tens of thousands of tokens of the caller's context.
    _MAX_OUTPUT_CHARS = 8_000

    @staticmethod
    def _capped(text: str) -> str:
        if len(text) <= _Handler._MAX_OUTPUT_CHARS:
            return text
        kept = text[: _Handler._MAX_OUTPUT_CHARS]
        omitted = len(text) - len(kept)
        return (
            f"{kept}\n"
            f"...[prime-repl: output truncated, {omitted} more characters withheld. "
            f"This almost always means something large was printed directly — "
            f"assign it to a variable and print a slice, a length, or an "
            f"aggregate instead.]"
        )

    def _run(self, ns: _Namespace, code: str) -> dict:
        stdout, stderr = io.StringIO(), io.StringIO()
        error = None
        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            try:
                # exec against the SAME dict every time — this line is the
                # entire trick. Whatever names `code` binds are still there
                # on the next call, on the next tool invocation, minutes
                # later — nothing has to be reloaded or re-pasted.
                exec(compile(code, "<prime-repl>", "exec"), ns.globals)
            except Exception:
                error = traceback.format_exc()
        return {
            "stdout": self._capped(stdout.getvalue()),
            "stderr": self._capped(stderr.getvalue()),
            "error": self._capped(error) if error else None,
        }

    def _reply(self, payload: dict) -> None:
        self.wfile.write((json.dumps(payload) + "\n").encode("utf-8"))


class _Server(socketserver.UnixStreamServer):
    allow_reuse_address = True

    def __init__(self, socket_path: str) -> None:
        super().__init__(socket_path, _Handler)
        self.namespace = _Namespace()


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--socket", required=True, help="Unix socket path to listen on")
    args = parser.parse_args()

    if os.path.exists(args.socket):
        os.remove(args.socket)

    server = _Server(args.socket)
    print(f"prime-repl daemon listening on {args.socket}", file=sys.stderr, flush=True)
    try:
        server.serve_forever()
    finally:
        server.server_close()
        if os.path.exists(args.socket):
            os.remove(args.socket)


if __name__ == "__main__":
    main()

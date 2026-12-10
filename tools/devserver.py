"""Local helper server for the M0 tools (not shipped, not installed).

Serves the approved mock (`..\\Clean Quest Log - Mockup`) at `/`, this add-on's `tools/` folder at `/cql/`, and
accepts `POST /save/<path>` to write the request body into `tools/<path>`; only `mock-boxes.json` and
`art-src/<name>.png` may be written. The extraction script (`tools/extract_boxes.js`) and the SVG rasteriser
(`tools/rasterise_svgs.js`) run in the Browser pane on the mock page and post their results here, so nothing has to
pass through the chat.

Run through `.claude/launch.json` (config `cql-tools`), bound to 127.0.0.1:8766.
"""
import http.server
import os
import re
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
MOCK = os.path.normpath(os.path.join(TOOLS, "..", "..", "Clean Quest Log - Mockup"))
ALLOWED = re.compile(r"^(mock-boxes\.json|art-src/[A-Za-z0-9_]+\.png)$")


class Handler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        path = path.split("?", 1)[0].split("#", 1)[0]
        if path.startswith("/cql/"):
            rel = path[len("/cql/"):]
            return os.path.join(TOOLS, *[p for p in rel.split("/") if p not in ("", ".", "..")])
        rel = path.lstrip("/")
        return os.path.join(MOCK, *[p for p in rel.split("/") if p not in ("", ".", "..")])

    def do_POST(self):
        if not self.path.startswith("/save/"):
            self.send_error(404)
            return
        rel = self.path[len("/save/"):]
        if not ALLOWED.match(rel):
            self.send_error(403, "path not allowed")
            return
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length)
        target = os.path.join(TOOLS, *rel.split("/"))
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "wb") as fh:
            fh.write(body)
        self.send_response(200)
        self.send_header("Content-Type", "text/plain")
        self.end_headers()
        self.wfile.write(b"saved " + rel.encode() + b" " + str(len(body)).encode())

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8766
    http.server.ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()

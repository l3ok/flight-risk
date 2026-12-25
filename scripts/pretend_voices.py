#!/usr/bin/env python3
"""Stands in for Kokoro and ElevenLabs in the UI tests: every line gets the same recording. Logs what was asked for."""
import json, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

MP3 = Path(__file__).with_name("pretend.mp3").read_bytes()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def reply(self, body, code=200, kind="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def answer(self):
        body = json.loads(self.rfile.read(int(self.headers.get("Content-Length") or 0)) or "{}")
        path = self.path.split("?")[0]
        print(json.dumps({"path": path, **body}, ensure_ascii=False), flush=True)
        if path == "/v1/audio/voices":
            return self.reply({"voices": ["bm_george", "bf_emma", "am_michael", "bm_fable", "af_heart"]})
        if path == "/v1/audio/speech":
            return self.reply(MP3, kind="audio/mpeg")
        if self.headers.get("xi-api-key") != "good":
            return self.reply({"detail": {"status": "invalid_api_key", "message": "Invalid API key"}}, 401)
        if path == "/v2/voices":
            return self.reply({"voices": [{"voice_id": "abc123", "name": "Rex", "labels": {"accent": "irish", "gender": "male"}}]})
        if path == "/v1/user/subscription":
            return self.reply({"character_count": 1200, "character_limit": 10000})
        if path.startswith("/v1/text-to-speech/"):
            return self.reply(MP3, kind="audio/mpeg")
        self.reply({"detail": "not found"}, 404)

    do_GET = do_POST = answer

    def log_message(self, *_):
        pass


ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), Handler).serve_forever()

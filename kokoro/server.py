#!/usr/bin/env python3
"""A small Kokoro voice server for a home network.

Speaks the same dialect as OpenAI's speech API (and Kokoro-FastAPI):
  GET  /health
  GET  /v1/audio/voices   {"voices": ["af_heart", ...]}
  POST /v1/audio/speech   {"input": "...", "voice": "bm_george", "speed": 1.0}  ->  MP3

The model lives in a child process that is closed after a quiet spell, so an idle server costs next to no memory.
There is no password: keep it on a private network.
"""
import io, json, multiprocessing as mp, os, sys, threading, time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

HOME = os.environ.get("KOKORO_HOME", "/opt/kokoro")
MODEL = os.environ.get("KOKORO_MODEL", f"{HOME}/kokoro.onnx")
VOICES = os.environ.get("KOKORO_VOICES", f"{HOME}/voices.bin")
PORT = int(os.environ.get("KOKORO_PORT", "8880"))
THREADS = int(os.environ.get("KOKORO_THREADS", "2"))
IDLE = float(os.environ.get("KOKORO_IDLE", "600"))
MAX_TEXT = 500
MAX_WAITING = 8


def work(pipe):
    """Child process: load the model, then turn text into MP3 until told to stop."""
    import numpy as np, onnxruntime as ort, soundfile as sf
    from kokoro_onnx import Kokoro
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = THREADS
    opts.inter_op_num_threads = 1
    opts.enable_cpu_mem_arena = False     # slightly slower, much smaller
    kokoro = Kokoro.from_session(ort.InferenceSession(MODEL, opts, providers=["CPUExecutionProvider"]), VOICES)
    pipe.send("ready")
    while (job := pipe.recv()) is not None:
        try:
            text, voice, speed = job
            lang = "en-gb" if voice[0] == "b" else "en-us"
            audio, rate = kokoro.create(text, voice=voice, speed=speed, lang=lang)
            peak = float(np.abs(audio).max()) or 1.0
            audio = np.concatenate([audio * (0.89 / peak), np.zeros(int(rate * 0.08), audio.dtype)])
            out = io.BytesIO()
            sf.write(out, audio, rate, format="MP3", subtype="MPEG_LAYER_III")
            pipe.send(out.getvalue())
        except Exception as e:
            pipe.send(f"{type(e).__name__}: {e}")


class Worker:
    def __init__(self):
        self.lock = threading.Lock()
        self.proc = self.pipe = None
        self.used = 0.0

    def _start(self):
        self.pipe, child = mp.Pipe()
        self.proc = mp.Process(target=work, args=(child,), daemon=True)
        self.proc.start()
        child.close()
        self._receive(60)

    def _receive(self, seconds):
        if not self.pipe.poll(seconds):
            raise TimeoutError("the model took too long")
        return self.pipe.recv()

    def _stop(self):
        if self.proc:
            self.proc.kill()
            self.proc.join()
            self.pipe.close()
        self.proc = self.pipe = None

    def speak(self, *job):
        with self.lock:
            try:
                if not (self.proc and self.proc.is_alive()):
                    self._stop()
                    self._start()
                self.pipe.send(job)
                out = self._receive(60)
            except (EOFError, OSError, TimeoutError):
                self._stop()
                raise
            finally:
                self.used = time.monotonic()
        if isinstance(out, str):
            raise RuntimeError(out)
        return out

    def rest_when_idle(self):
        while True:
            time.sleep(15)
            with self.lock:
                if self.proc and time.monotonic() - self.used > IDLE:
                    self._stop()


worker = Worker()
waiting = threading.BoundedSemaphore(MAX_WAITING)
names: list[str] = []


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    timeout = 30

    def reply(self, code, body, kind="application/json"):
        data = body if isinstance(body, bytes) else json.dumps(body).encode()
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        if code >= 400:
            self.close_connection = True
            self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        if self.path == "/health":
            self.reply(200, {"status": "healthy", "loaded": worker.proc is not None})
        elif self.path == "/v1/audio/voices":
            self.reply(200, {"voices": names})
        else:
            self.reply(404, {"error": "not found"})

    def do_POST(self):
        if self.path != "/v1/audio/speech":
            return self.reply(404, {"error": "not found"})
        try:
            size = int(self.headers.get("Content-Length", 0))
            if not 0 < size <= 8192:
                return self.reply(413, {"error": "too long"})
            ask = json.loads(self.rfile.read(size))
            text, voice = str(ask["input"]).strip(), str(ask["voice"])
            speed = min(max(float(ask.get("speed", 1.0)), 0.5), 2.0)
        except (ValueError, KeyError, TypeError):
            return self.reply(400, {"error": "need JSON with input and voice"})
        if not text or len(text) > MAX_TEXT:
            return self.reply(400, {"error": f"input must be 1 to {MAX_TEXT} characters"})
        if voice not in names:
            return self.reply(400, {"error": "no such voice"})
        if not waiting.acquire(blocking=False):
            return self.reply(503, {"error": "busy"})
        try:
            audio = worker.speak(text, voice, speed)
        except Exception as e:
            print("failed:", type(e).__name__, e, file=sys.stderr, flush=True)
            return self.reply(500, {"error": "could not say that"})
        finally:
            waiting.release()
        self.reply(200, audio, "audio/mpeg")

    def log_message(self, *_):      # what people get called is their own business
        pass


if __name__ == "__main__":
    import zipfile
    mp.set_start_method("spawn")
    with zipfile.ZipFile(VOICES) as z:      # an .npz: one array per voice
        names = sorted(n.removesuffix(".npy") for n in z.namelist())
    threading.Thread(target=worker.rest_when_idle, daemon=True).start()
    print(f"{len(names)} voices on port {PORT}", flush=True)
    ThreadingHTTPServer(("", PORT), Handler).serve_forever()

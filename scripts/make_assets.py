#!/usr/bin/env python3
"""Generates the sound effects and the app icon. Everything here is original, so there is nothing to license."""
import json, math, random, struct, wave
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent / "FlightRisk"
RATE = 22050
random.seed(180)


def tone(freq, secs, vol=0.5, shape="sine", to=None, decay=3.0, vibrato=0.0):
    out, phase = [], 0.0
    n = int(RATE * secs)
    for i in range(n):
        t = i / n
        f = freq if to is None else freq + (to - freq) * t
        f *= 1 + vibrato * math.sin(2 * math.pi * 6 * i / RATE)
        phase += f / RATE
        p = phase % 1
        s = {"sine": math.sin(2 * math.pi * p), "square": 0.6 if p < 0.5 else -0.6,
             "saw": 2 * p - 1, "noise": random.uniform(-1, 1)}[shape]
        env = min(1, i / (RATE * 0.005)) * math.exp(-decay * t) * min(1, (n - i) / (RATE * 0.01))
        out.append(s * env * vol)
    return out


def mix(*parts):
    out = [0.0] * max(len(p) for p in parts)
    for p in parts:
        for i, s in enumerate(p):
            out[i] += s
    return out


def rest(secs):
    return [0.0] * int(RATE * secs)


def seq(*notes, **kw):
    return sum((tone(f, d, **kw) for f, d in notes), [])


SOUNDS = {
    "thunk": mix(tone(150, 0.12, 0.8, to=60, decay=6), tone(0, 0.03, 0.4, "noise", decay=8)),
    "boing": tone(220, 0.45, 0.5, to=90, vibrato=0.35),
    "zap": tone(1800, 0.18, 0.3, "square", to=400, decay=2),
    "ding": mix(tone(1320, 0.7, 0.4, decay=5), tone(1980, 0.7, 0.2, decay=7)),
    "trombone": seq((233, .22), (220, .22), (208, .22), shape="saw", vol=.3, decay=.6)
                + tone(196, 0.7, 0.3, "saw", to=165, decay=1, vibrato=0.04),
    "fanfare": seq((523, .11), (659, .11), (784, .11), shape="square", vol=.3, decay=1) + rest(.05)
               + mix(tone(1046, .6, .3, "square", decay=2), tone(784, .6, .2, "square", decay=2)),
    "airhorn": sum((mix(*(tone(f, d, .18, "saw", decay=.3) for f in (415, 523, 622))) + rest(.04)
                    for d in (.14, .14, .7)), []),
    "quack": tone(520, 0.13, 0.4, "saw", to=260, decay=1) + rest(.06) + tone(480, .2, .4, "saw", to=220, decay=2),
    "doom": seq((196, .18), (147, .18), shape="square", vol=.35, decay=1) + tone(98, .6, .4, "square", decay=3),
    "pop": tone(500, 0.07, 0.4, to=900, decay=2),
}

(ROOT / "Sounds").mkdir(parents=True, exist_ok=True)
for name, samples in SOUNDS.items():
    with wave.open(str(ROOT / "Sounds" / f"{name}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples))


def icon(size=1024, ss=3):
    S = size * ss
    img = Image.new("RGB", (S, S), "#2B1055")
    d = ImageDraw.Draw(img)

    def circle(cx, cy, r, fill, outline=None, width=0):
        d.ellipse([(cx - r) * ss, (cy - r) * ss, (cx + r) * ss, (cy + r) * ss], fill=fill, outline=outline, width=width * ss)

    def ring(r, a, b):
        for i in range(20):
            d.pieslice([(512 - r) * ss, (540 - r) * ss, (512 + r) * ss, (540 + r) * ss],
                       -99 + i * 18, -81 + i * 18, fill=a if i % 2 == 0 else b)

    circle(512, 540, 448, "#160A2B")
    ring(420, "#FF5A5F", "#2EE6A8")
    ring(360, "#2A2233", "#FFF4DC")
    ring(250, "#FF5A5F", "#2EE6A8")
    ring(190, "#2A2233", "#FFF4DC")
    circle(512, 540, 70, "#FF5A5F")
    for cx, look in ((388, 22), (636, -14)):
        circle(cx, 420, 128, "white", "#160A2B", 18)
        circle(cx + look, 446, 58, "#160A2B")
        circle(cx + look - 20, 424, 18, "white")
    d.chord([360 * ss, 570 * ss, 664 * ss, 800 * ss], 0, 180, fill="#160A2B")
    d.chord([440 * ss, 728 * ss, 584 * ss, 800 * ss], 0, 360, fill="#FF8FA3")
    return img.resize((size, size), Image.LANCZOS)


assets = ROOT / "Assets.xcassets"
icon().save(assets / "AppIcon.appiconset" / "icon.png")
(assets / "Contents.json").write_text(json.dumps({"info": {"author": "xcode", "version": 1}}))
(assets / "AppIcon.appiconset" / "Contents.json").write_text(json.dumps(
    {"images": [{"filename": "icon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
     "info": {"author": "xcode", "version": 1}}))

#!/usr/bin/env python3
"""Generates the app icon."""
import json
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent / "FlightRisk"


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

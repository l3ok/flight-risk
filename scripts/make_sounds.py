#!/usr/bin/env python3
"""Generates every sound effect (needs numpy and scipy). Nothing is sampled, so there is nothing to license.
Struck things are built from their ringing modes, brass and organs from harmonics, crowds from many small voices,
and each theme has its own room for them to echo in. Usage: make_sounds.py [name ...]"""
import sys, wave, zlib
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from scipy.ndimage import minimum_filter1d, uniform_filter1d
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).resolve().parent.parent / "FlightRisk" / "Sounds"
SR = 44100
rng = np.random.default_rng(180)


# --- building blocks (mono arrays) ---

def secs(d): return np.arange(int(SR * d)) / SR
def noise(d): return rng.standard_normal(int(SR * d))
def midi(n): return 440 * 2 ** ((n - 69) / 12)


def filt(x, kind, freq, order=2):
    return sosfilt(butter(order, freq, kind, fs=SR, output="sos"), x)


def curve(d, *points):
    """A line through (time, value) points."""
    return np.interp(secs(d), [p[0] for p in points], [p[1] for p in points])


def fade(x, a=0.004, r=0.02):
    x = x.copy()
    n, m = max(int(SR * a), 1), max(int(SR * r), 1)
    x[:n] *= np.linspace(0, 1, n)
    x[-m:] *= np.linspace(1, 0, m)
    return x


def place(d, *parts):
    """Lays sounds on a timeline: (start, gain, sound)."""
    out = np.zeros(int(SR * d))
    for start, gain, x in parts:
        i = int(SR * start)
        x = x[: len(out) - i]
        out[i:i + len(x)] += gain * x
    return out


def ring(d, modes, strike=0.0):
    """Something struck: (frequency, level, seconds to die away) per mode, plus a noisy tick from the striker."""
    t = secs(d)
    x = sum(a * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-6.9 * t / dec) for f, a, dec in modes)
    if strike:
        x = x + strike * filt(noise(d), "high", 2000) * np.exp(-t / 0.003)
    return fade(x, 0.0008)


def harmonics(freq, level, count=40):
    """A band-limited tone. `freq` is a curve and level(k) the strength of harmonic k, itself maybe a curve."""
    phase = 2 * np.pi * np.cumsum(freq) / SR
    top = min(count, int(16000 / freq.max()))
    return sum(level(k) * np.sin(k * phase + k * k) for k in range(1, max(top, 1) + 1))


def brass(freq, d, push=1.0, growl=0.0, vibrato=0.008):
    """Brass gets brighter as it's blown harder, which is what makes it sound like brass."""
    t = secs(d)
    f = (freq if np.ndim(freq) else np.full(len(t), float(freq)))
    f = f * (1 + vibrato * np.sin(2 * np.pi * 5.6 * t) * np.clip(t / 0.35 - 0.4, 0, 1)) * (1 - 0.03 * np.exp(-t / 0.025))
    blow = curve(d, (0, 0), (0.035, 1), (0.12, 0.8), (max(d - 0.09, 0.13), 0.75), (max(d, 0.14), 0)) * push
    blow = np.clip(blow * (1 + growl * np.sin(2 * np.pi * 31 * t)), 0.0001, 1.5)
    x = harmonics(f, lambda k: blow * np.exp(-0.42 * k * (1.35 - 0.95 * blow)) * (1 if k > 1 else 0.7), 30)
    return x + 0.02 * blow * filt(noise(d), "band", (900, 5000))[: len(x)]


def section(freq, d, players=4, **kw):
    """Several players who aren't quite together."""
    return place(d + 0.05, *[(rng.uniform(0, 0.018), 1 / players, brass(freq * 2 ** rng.normal(0, 0.004), d, **kw)) for _ in range(players)])


def saws(freqs, d, spread=0.006, voices=5):
    """A fat detuned synth."""
    t = secs(d)
    return sum(harmonics(np.broadcast_to(f, len(t)) * (1 + rng.uniform(-spread, spread)), lambda k: 1 / k, 40)
               for f in freqs for _ in range(voices)) / (voices * len(freqs))


def sweep(x, points, width=1.4):
    """Slides a band-pass along x, done as crossfaded fixed filters."""
    n = len(x)
    path = np.log2(np.interp(np.arange(n) / SR, [p[0] for p in points], [p[1] for p in points]))
    out = np.zeros(n)
    step = 0.5
    for c in np.arange(np.floor(path.min()), path.max() + step, step):
        w = np.clip(1 - np.abs(path - c) / step, 0, 1)
        if w.any():
            f = 2 ** c
            out += w * filt(x, "band", (f / width, min(f * width, 20000)))
    return out


VOWELS = {"a": ((800, 1), (1250, .6), (2700, .25), (3500, .15)), "o": ((450, 1), (850, .45), (2600, .08), (3400, .05)),
          "e": ((520, 1), (1850, .5), (2550, .3), (3500, .15)), "u": ((330, 1), (750, .3), (2300, .05), (3300, .03))}


def voice(pitch, d, vowel, breath=0.12, to=None):
    """One throat: a buzz and some breath through the resonances of a vowel, optionally moving to another."""
    t = secs(d)
    f = pitch * (1 + 0.012 * np.sin(2 * np.pi * rng.uniform(4, 6.5) * t + rng.uniform(0, 6)))
    f = f * (1 + 0.01 * uniform_filter1d(noise(d), 900) * 30)
    src = harmonics(f, lambda k: 1 / k ** 1.1, 45) + breath * noise(d)

    def mouth(v):
        size = rng.uniform(0.92, 1.16)
        return sum(g * filt(src, "band", (fr * size * 0.91, fr * size * 1.1), 1) for fr, g in VOWELS[v])
    x = mouth(vowel)
    if to:
        m = np.clip(t / d * 1.6 - 0.3, 0, 1)
        x = x * (1 - m) + mouth(to) * m
    return x / (np.abs(x).max() + 1e-9)


def crowd(d, people, kind):
    """A roomful of people cheering, groaning or going 'ooh'."""
    parts = []
    for _ in range(people):
        man = rng.random() < 0.6
        base = rng.uniform(130, 230) if man else rng.uniform(260, 420)
        start = abs(rng.normal(0, 0.12))
        long = min(d - start, d * rng.uniform(0.55, 0.95))
        if kind == "cheer":
            v, to = rng.choice(["a", "e"]), str(rng.choice(["a", "e"]))
            p = base * rng.uniform(1.2, 1.7) * curve(long, (0, 0.8), (0.15, 1.1), (long * 0.6, 1.05), (long, 0.75))
        elif kind == "groan":
            v, to = "a", "o"
            p = base * curve(long, (0, 1.05), (0.15, 1.12), (long, 0.62))
        else:
            v, to = "u", "u"
            p = base * curve(long, (0, 0.9), (0.3, 1.25), (long, 0.9))
        x = voice(p, long, str(v), 0.25, to) * curve(long, (0, 0), (0.09, 1), (long * 0.5, 0.8), (long, 0))
        parts.append((start, rng.uniform(0.4, 1) / people ** 0.5, x))
    return place(d, *parts)


def claps(d, people):
    """Applause: everyone claps at their own pace with their own hands."""
    parts = []
    for _ in range(people):
        tone, every, loud = rng.uniform(900, 2300), rng.uniform(0.17, 0.27), rng.uniform(0.15, 1)
        at = rng.uniform(0, 0.35)
        while at < d - 0.06:
            n = 0.03
            parts.append((at, loud, filt(noise(n), "band", (tone * 0.7, tone * 1.5), 1) * np.exp(-secs(n) / 0.006)))
            at += every * rng.normal(1, 0.06)
    return place(d, *parts) * curve(d, (0, 0.2), (0.3, 1), (d * 0.55, 0.8), (d, 0)) / people ** 0.5


def boom(d, start=140, end=42, body=1.0, crack=0.6, rumble=0.5):
    """Cannon, thunder or a big drum, by the size of its parts."""
    t = secs(d)
    f = end + (start - end) * np.exp(-t / 0.05)
    x = body * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (d * 0.2))
    x += crack * filt(noise(d), "band", (300, 5000)) * np.exp(-t / 0.03)
    wobble = np.clip(1 + 2.5 * uniform_filter1d(noise(d), 3000) * 40, 0, 3)
    return fade(np.tanh(1.8 * (x + rumble * filt(noise(d), "band", (70, 420)) * wobble * np.exp(-t / (d * 0.3)))), 0.001, d * 0.2)


def bell(freq, d, bright=1.0):
    """Hum, prime, tierce, quint, nominal: the partials of a cast bell, each split a little so it beats."""
    modes = []
    for ratio, level, life in ((0.5, .45, 1), (1, .7, .75), (1.19, .55, .6), (1.5, .3, .45), (2, .8, .5), (2.52, .3 * bright, .3),
                               (3.01, .35 * bright, .22), (4.17, .25 * bright, .14), (5.43, .18 * bright, .1), (6.8, .1 * bright, .06)):
        modes += [(freq * ratio, level * .6, d * life), (freq * ratio * 1.0025, level * .4, d * life)]
    return ring(d, modes, 0.35)


def dart(depth, crisp, pitch):
    """Steel tip into sisal: a tiny tick, a dull thud, and the board knocking on the wall."""
    d = 0.3
    t = secs(d)
    tick = filt(noise(d), "high", 3500) * np.exp(-t / 0.0022)
    thud = filt(noise(d), "band", (180, 1100)) * np.exp(-t / 0.014)
    knock = ring(d, [(165 * pitch, 1, .13), (247 * pitch, .8, .1), (392 * pitch, .5, .07), (610 * pitch, .3, .045), (980 * pitch, .14, .03)])
    flights = filt(noise(d), "band", (1500, 4000)) * np.exp(-t / 0.05) * (0.5 + 0.5 * np.sin(2 * np.pi * 46 * t))
    return crisp * tick + 1.5 * thud + depth * knock + 0.05 * flights


def pluck(freq, d, soft=0.5):
    """A plucked string (Karplus-Strong)."""
    n = int(SR / freq)
    buf = uniform_filter1d(rng.uniform(-1, 1, n), max(int(n * soft * 0.1), 1))
    out = np.empty(int(SR * d))
    for i in range(0, len(out), n):
        out[i:i + n] = buf[: len(out) - i]
        buf = 0.4985 * (buf + np.roll(buf, 1))
    return fade(out, 0.001, 0.05)


def organ(freqs, d):
    t = secs(d)
    stops = ((.5, .5), (1, 1), (2, .7), (3, .3), (4, .45), (6, .18), (8, .22))
    x = sum(a * np.sin(2 * np.pi * f * r * c * t + rng.uniform(0, 6)) for f in freqs for r, a in stops for c in (1, 1.003))
    chiff = filt(noise(d), "band", (1500, 5000)) * np.exp(-t / 0.03)
    return fade(x / len(freqs) + 0.25 * chiff, 0.025, 0.07)


def squeezebox(freqs, d):
    t = secs(d)
    x = sum(harmonics(np.full(len(t), f * c), lambda k: (1 if k % 2 else 0.5) / k ** 0.8, 30) for f in freqs for c in (0.994, 1, 1.006))
    return filt(x / (3 * len(freqs)), "band", (250, 5500), 1) * curve(d, (0, 0), (0.03, 1), (max(d - 0.05, 0.04), 0.85), (max(d, 0.05), 0))


def ghost(d, low, high):
    """Wooooo."""
    t = secs(d)
    p = curve(d, (0, low), (d * 0.45, high), (d, low * 0.85)) * (1 + 0.025 * np.sin(2 * np.pi * 5 * t))
    return (0.8 * voice(p, d, "u", 0.5) + 0.7 * np.sin(2 * np.pi * np.cumsum(p * 2) / SR)) * np.sin(np.pi * t / d) ** 0.7


def zap(d, top, bottom, grit=0.0):
    t = secs(d)
    f = bottom + (top - bottom) * np.exp(-t / (d * 0.22))
    x = saws([f], d, 0.01, 3) + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 1.5) / SR)
    if grit:
        x = x + grit * noise(d) * np.exp(-t / (d * 0.3))
    return fade(x * np.exp(-t / (d * 0.4)), 0.001, 0.03)


def quack(pitch, d):
    p = pitch * curve(d, (0, 0.85), (0.03, 1.12), (d, 0.72))
    x = harmonics(p, lambda k: 1 / k ** 0.35, 40)
    x = sum(g * filt(x, "band", (f * .85, f * 1.18), 1) for f, g in ((1050, 1), (1900, .8), (3100, .35)))
    return fade(np.tanh(1.5 * x / np.abs(x).max()), 0.008, 0.05)


def splash(d):
    t = secs(d)
    body = sweep(noise(d), [(0, 900), (0.08, 3500), (d, 900)], 2.2) * curve(d, (0, 0), (0.02, 1), (0.2, 0.4), (d, 0))
    drops = []
    for _ in range(26):
        n, f = rng.uniform(0.02, 0.07), rng.uniform(500, 1900)
        s = secs(n)
        drops.append((rng.uniform(0.05, d - 0.1), rng.uniform(0.1, 0.4), np.sin(2 * np.pi * (f * s + f * 5 * s * s)) * np.exp(-s / (n * 0.3))))
    return 1.4 * body + place(d, *drops) + 0.8 * np.sin(2 * np.pi * np.cumsum(60 + 160 * np.exp(-t / 0.04)) / SR) * np.exp(-t / 0.07)


def creak(d, low, high):
    """Stick and slip: a train of little cracks through a wooden box."""
    rate = curve(d, (0, low), (d * 0.6, high), (d, low * 1.3)) * (1 + 0.25 * uniform_filter1d(noise(d), 1500) * 20)
    phase = np.cumsum(np.maximum(rate, 5)) / SR
    hits = np.diff(np.floor(phase), prepend=0) * rng.uniform(0.5, 1, len(phase))
    box = ring(0.09, [(430, 1, .05), (780, .8, .045), (1240, .7, .035), (2100, .5, .025), (3300, .25, .015)])
    return fftconvolve(hits, box)[: len(phase)] * np.sin(np.pi * secs(d) / d) ** 0.5


def wahwah(freqs, d):
    """A guitar chord through a foot pedal: wacka."""
    x = sum(pluck(f, d, .3) for f in freqs) / len(freqs)
    return sweep(x, [(0, 500), (d * .35, 2400), (d, 600)], 1.8) * 2


def bongo(freq, d=.22):
    return ring(d, [(freq, 1, .1), (freq * 1.55, .5, .06), (freq * 2.3, .25, .035)], .5)


def sitar(freq, d, bend=1.0):
    """A plucked string that buzzes against its bridge, over a drone."""
    x = pluck(freq, d, .1)
    t = secs(d)
    x = np.tanh(4 * x) * .4 + .3 * harmonics(curve(d, (0, freq * bend), (.12, freq), (d, freq)), lambda k: np.exp(-t * (1 + k * .5)) / k ** .5, 24)
    return x * np.exp(-t / (d * .5)) + .15 * pluck(freq / 2, d, .2)


def vibes(freq, d):
    t = secs(d)
    return ring(d, [(freq, 1, d * .5), (freq * 4, .35, d * .2), (freq * 10, .08, .05)], .1) * (1 + .25 * np.sin(2 * np.pi * 5.5 * t))


def kettle(d):
    """Comes to the boil, then clicks off."""
    t = secs(d)
    f = curve(d, (0, 900), (d * .7, 2350), (d, 2450)) * (1 + .006 * np.sin(2 * np.pi * 9 * t))
    whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) + .4 * np.sin(2 * np.pi * np.cumsum(f * 1.26) / SR)
    return (whistle * .6 + sweep(noise(d), [(0, 600), (d, 3500)], 1.8) * .7) * curve(d, (0, 0), (d * .75, 1), (d - .05, 1), (d, 0))


def drip(freq):
    d = .12
    t = secs(d)
    return np.sin(2 * np.pi * np.cumsum(freq * (1 + 4 * t)) / SR) * np.exp(-t / .03)


def vuvuzela(freq, d):
    """One stubborn note from a metre of plastic."""
    t = secs(d)
    f = freq * curve(d, (0, .8), (.07, 1), (d * .85, 1), (d, .88)) * (1 + .006 * np.sin(2 * np.pi * 6 * t) + .1 * uniform_filter1d(noise(d), 1200))
    x = harmonics(f, lambda k: 1 / k ** .45, 28)
    return np.tanh(1.5 * filt(x, "band", (300, 3200), 1)) * curve(d, (0, 0), (.05, 1), (d - .08, .9), (d, 0))


def sizzle(d):
    """Meat meets grid: hiss, spit and crackle."""
    hiss = filt(noise(d), "high", 3500) * (.5 + 8 * np.abs(uniform_filter1d(noise(d), 900)))
    spits = [(rng.uniform(0, d - .03), rng.uniform(.3, 1), filt(noise(.02), "band", (1500, 6000), 1) * np.exp(-secs(.02) / .003)) for _ in range(int(d * 45))]
    return (hiss + place(d, *spits)) * curve(d, (0, 0), (.02, 1), (d * .3, .6), (d, 0))


def drum(freq, d=.4):
    """A big hide drum, hit by hand."""
    t = secs(d)
    f = freq * (1 + .5 * np.exp(-t / .02))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (d * .3)) + .5 * ring(d, [(freq * 2.1, 1, .07), (freq * 3.4, .6, .04)]) + .3 * filt(noise(d), "band", (400, 2500)) * np.exp(-t / .008)


def marimba(freq, d=.5):
    return ring(d, [(freq, 1, .16), (freq * 3.9, .4, .05), (freq * 9.2, .15, .02)], .3)


def hadeda(d):
    """The ibis that wakes the whole suburb: a harsh, falling HAA."""
    f = 560 * curve(d, (0, .8), (d * .2, 1.2), (d, .75))
    x = harmonics(f, lambda k: 1 / k ** .3, 26) + .3 * noise(d)
    return fade(np.tanh(1.6 * sum(g * filt(x, "band", (c * .82, c * 1.2), 1) for c, g in ((1150, 1), (2100, .8), (3300, .3))) / np.abs(x).max() * 3), .01, .05)


def whistle(d):
    """A referee's pea whistle."""
    t = secs(d)
    f = 2850 + 130 * np.sign(np.sin(2 * np.pi * 34 * t))
    return (np.sin(2 * np.pi * np.cumsum(f) / SR) * (.65 + .35 * np.sin(2 * np.pi * 34 * t)) + .1 * filt(noise(d), "band", (2000, 6000))) * curve(d, (0, 0), (.015, 1), (d - .03, 1), (d, 0))


def engine(d, *revs, load=1.0):
    """A straight six: three bangs per turn of the crank, not quite even, through a loud exhaust. `revs` are (time, rpm)."""
    t = secs(d)
    rpm = curve(d, *revs) * (1 + .15 * uniform_filter1d(noise(d), 1500))
    x = harmonics(rpm / 60, lambda k: (1 if k % 3 == 0 else .3 if k % 3 == 1 else .2) / k ** .55, 60)
    x = np.tanh(2.2 * x / np.abs(x).max()) + .12 * filt(noise(d), "band", (600, 4000)) * np.clip(rpm / 6000, 0, 1)
    return filt(x, "low", 4200) * load * curve(d, (0, 0), (.03, 1), (d - .08, .9), (d, 0)) * np.interp(rpm, [600, 7000], [.55, 1])


def tyres(d):
    """Rubber complaining: several unsteady squeals and some scrub."""
    t = secs(d)
    x = sum(harmonics(f * curve(d, (0, .92), (d * .3, 1.04), (d, .85)) * (1 + .02 * np.sin(2 * np.pi * rng.uniform(5, 11) * t) + .3 * uniform_filter1d(noise(d), 900)),
                      lambda k: 1 / k ** 1.2, 8) for f in (780, 1030, 1290))
    return (x * .4 + .35 * filt(noise(d), "band", (900, 5000))) * curve(d, (0, 0), (.03, 1), (d * .75, .9), (d, 0))


def psssh(d):
    """A blow-off valve lets go."""
    t = secs(d)
    return filt(noise(d), "high", 2200) * np.exp(-t / (d * .3)) * (1 + .5 * np.sin(2 * np.pi * np.cumsum(curve(d, (0, 48), (d, 16))) / SR))


def spanner(f):
    return ring(.3, [(f, 1, .16), (f * 2.76, .7, .1), (f * 5.4, .4, .05)], .3)


def hooter(d):
    return np.tanh(2 * saws([415, 523], d, .003, 3)) * curve(d, (0, 0), (.012, 1), (d - .02, 1), (d, 0))


# --- rooms and finishing ---

def room(x, size, wet, bright=5000, early=0.012):
    """Mono in, stereo out: two different tails make the space wide."""
    t = secs(size)
    sides = []
    for _ in range(2):
        tail = filt(noise(size), "band", (180, bright), 1) * np.exp(-6.9 * t / size)
        tail[: int(SR * early)] = 0
        for _ in range(6):
            tail[int(SR * rng.uniform(0.004, early * 3))] += rng.uniform(4, 9) * rng.choice([-1, 1])
        tail /= np.sqrt((tail ** 2).sum())
        y = fftconvolve(x, tail) * wet
        y[: len(x)] += x
        sides.append(y)
    return np.stack(sides)


def pingpong(x, delay, gain, times=4):
    n = int(SR * delay)
    out = np.zeros((2, len(x) + n * times))
    out[:, : len(x)] += x
    for i in range(1, times + 1):
        out[i % 2, n * i: n * i + len(x)] += x * gain ** i
        out[1 - i % 2, n * i: n * i + len(x)] += 0.3 * x * gain ** i
    return out


def loudest(s):
    """RMS of the loudest tenth of a second, leaving out the lows that small speakers can't play."""
    mids = np.stack([filt(c, "high", 400, 1) for c in s])
    return np.sqrt(uniform_filter1d((mids ** 2).mean(0), min(int(SR * 0.1), s.shape[1])).max())


def limit(s, ceiling=0.94):
    """Rounds off the briefest peaks, then turns down whatever still sticks out, slowly enough not to distort."""
    knee = 0.6
    over = np.abs(s) > knee
    s = np.where(over, np.sign(s) * (knee + 0.9 * np.tanh((np.abs(s) - knee) / 0.9)), s)
    look = int(SR * 0.003)
    need = np.minimum(1, ceiling / np.maximum(np.abs(s).max(0), 1e-9))
    hold = minimum_filter1d(need, 2 * look + 1)
    slow = uniform_filter1d(minimum_filter1d(hold, int(SR * 0.02)), int(SR * 0.02))
    return np.clip(s * np.minimum(slow, uniform_filter1d(hold, look)), -0.97, 0.97)


def finish(s, loudness):
    """Masters for a tablet: no lows it can't play, and the loud part brought up to `loudness` dB."""
    s = np.stack([filt(c, "high", 110) for c in (np.repeat(np.atleast_2d(s), 2, 0) if np.ndim(s) == 1 else s)])
    gain = 1.0
    for _ in range(4):      # limiting gives some loudness back, so aim again
        out = limit(s * gain)
        gain *= min(10 ** (loudness / 20) / loudest(out), 4)
        gain = min(gain, 3.2 / np.abs(s).max())     # beyond this it would start to sound squashed
    s = limit(s * gain)
    keep = np.nonzero(np.abs(s).max(0) > 0.004)[0]
    s = s[:, max(keep[0] - 40, 0): keep[-1] + 1].copy()
    m = min(int(SR * 0.06), s.shape[1])
    s[:, -m:] *= np.linspace(1, 0, m)
    return s


PUB = dict(size=0.45, wet=0.3, bright=4500)
NEON = dict(size=1.0, wet=0.28, bright=9000, early=0.02)
DECK = dict(size=0.7, wet=0.25, bright=3500, early=0.03)
CRYPT = dict(size=2.3, wet=0.55, bright=3800, early=0.03)
LOUNGE = dict(size=0.6, wet=0.3, bright=6500)
FLAT = dict(size=0.3, wet=0.2, bright=4000)
VELD = dict(size=0.9, wet=0.16, bright=3500, early=0.04)
STREET = dict(size=0.8, wet=0.2, bright=4500, early=0.03)
C, D, E, F, G, A, B = 60, 62, 64, 65, 67, 69, 71


def tune(notes, play, gap=1.0):
    """(midi notes, seconds) pairs in a row."""
    at, parts = 0.0, []
    for ns, d in notes:
        ns = ns if isinstance(ns, tuple) else (ns,)
        parts.append((at, 1, play([midi(n) for n in ns], d * gap + 0.02)))
        at += d
    return place(at + 0.15, *parts)


def horns(fs, d): return sum(section(f, d) for f in fs) / len(fs)


def wah(freq, d, slide=None):
    f = curve(d, (0, freq), (d * 0.4, freq), (d, slide or freq))
    t = secs(d)
    x = brass(f, d, 1.0, vibrato=0.02 if slide else 0.006)
    mute = 0.5 - 0.5 * np.cos(2 * np.pi * np.clip(t / (d * 0.9), 0, 1))
    return filt(x, "low", 700) * (1 - mute) + filt(x, "low", 3200) * mute


SOUNDS = {
    # Gerald's Pub: a real board, a bell behind the bar, brass, and regulars with opinions.
    "thunk": lambda: room(dart(1.0, 0.7, 1.0), **PUB),
    "thunk2": lambda: room(dart(1.2, 0.5, 0.9), **PUB),
    "thunk3": lambda: room(dart(0.85, 0.9, 1.12), **PUB),
    "boing": lambda: room(place(0.75, (0, 1, ring(0.7, [(f * r, a, l) for f in (118,) for r, a, l in ((1, 1, .6), (2.7, .8, .4), (5.2, .6, .28), (8.6, .45, .2), (12.9, .3, .12))], .4)
                                              * (1 + 0.7 * np.sin(2 * np.pi * np.cumsum(curve(0.7, (0, 24), (0.7, 11))) / SR))), (0, .5, zap(0.3, 500, 120))), **PUB),
    "zap": lambda: room(place(0.7, (0, .8, bell(1175, .55, .6)), (0.075, 1, bell(1568, .6, .6))), **PUB),
    "ding": lambda: room(place(1.5, (0, 1, bell(880, 1.4, 1.3)), (0.17, 1, bell(880, 1.3, 1.3)), (0.12, .25, crowd(1.2, 9, "cheer"))), **PUB),
    "trombone": lambda: room(place(2.1, (0, 1, wah(midi(58), .3)), (.32, 1, wah(midi(57), .3)), (.64, 1, wah(midi(56), .3)), (.96, 1.1, wah(midi(55), 1.05, midi(53)))), **PUB),
    "groan": lambda: room(crowd(1.5, 20, "groan"), **PUB),
    "fanfare": lambda: room(place(3.4, (0, 1.2, tune([((C, E, G), .13), ((C, E, G), .13), ((C, E, G), .13), ((E, G, C + 12), .32), ((D, G, B), .15), ((E, G, C + 12), .8)], horns, .9)),
                                  (.75, .75, crowd(2.5, 26, "cheer")), (.7, 1.3, claps(2.6, 40))), **PUB),
    "airhorn": lambda: room(place(2.6, *[(at, 1, np.tanh(1.6 * filt(saws([466, 554, 698], d, .004, 3), "band", (350, 5200), 1) * 3) * curve(d, (0, 0), (.012, 1), (d - .04, .95), (d, 0)))
                                         for at, d in ((0, .13), (.18, .13), (.36, .75))], (.5, 1.1, crowd(2.0, 24, "cheer"))), **PUB),
    "quack": lambda: room(place(.6, (0, 1, quack(310, .16)), (.23, .9, quack(285, .24))), **PUB),
    "doom": lambda: room(place(2.0, *[(at, 1, horns([midi(n), midi(n + 12), midi(n + 3 if last else n + 7)], d)) for at, n, d, last in ((0, 43, .2, 0), (.24, 43, .2, 0), (.48, 43, .2, 0), (.72, 39, 1.0, 0))],
                               (.72, .9, boom(1.1, 160, 55, crack=.3))), **PUB),
    "pop": lambda: room(place(.16, (0, 1, np.sin(2 * np.pi * np.cumsum(300 + 900 * (secs(.09) / .09) ** 2) / SR) * np.exp(-secs(.09) / .03)), (0.0, .4, filt(noise(.02), "high", 1500) * np.exp(-secs(.02) / .002))), **PUB),

    # Neon Nebula: synths, lasers and a lot of delay.
    "neon_thunk": lambda: room(place(.35, (0, .9, dart(.7, 1, 1.3)), (0, .7, zap(.22, 3200, 160))), **NEON),
    "neon_thunk2": lambda: room(place(.35, (0, .9, dart(.7, 1, 1.2)), (0, .7, zap(.2, 2600, 130))), **NEON),
    "neon_thunk3": lambda: room(place(.35, (0, .9, dart(.7, 1, 1.45)), (0, .7, zap(.24, 3900, 200))), **NEON),
    "neon_boing": lambda: room(place(.6, *[(i * .045, .8, fade(saws([rng.choice([110, 165, 880, 1320, 2093])], .04, .01, 2), .001, .008)) for i in range(9)], (.42, 1, zap(.16, 300, 50, .6))), **NEON),
    "neon_zap": lambda: pingpong(zap(.3, 5200, 240, .25), .11, .4, 3),
    "neon_ding": lambda: pingpong(place(.9, *[(i * .06, .7, ring(.7, [(midi(n), 1, .5), (midi(n) * 2.01, .5, .3), (midi(n) * 3.5, .35, .15)])) for i, n in enumerate((76, 83, 88, 95))]), .16, .45),
    "neon_trombone": lambda: room(place(1.6, (0, 1, sweep(saws([curve(1.5, (0, 420), (.5, 300), (1.5, 34))], 1.5, .012, 5), [(0, 3000), (1.5, 220)], 2.4) * curve(1.5, (0, 0), (.02, 1), (1.1, .9), (1.5, 0))
                                                * (1 + .4 * np.sin(2 * np.pi * np.cumsum(curve(1.5, (0, 14), (1.5, 4))) / SR)))), **NEON),
    "neon_groan": lambda: room(place(.9, (0, 1, fade(saws([155, 164], .3, .004, 3))), (.36, 1, fade(saws([116, 123], .5, .004, 3)))), **NEON),
    "neon_fanfare": lambda: room(place(3.2, *[(i * .085, .8, saws([midi(n)], .2, .007, 4) * np.exp(-secs(.2) / .09)) for i, n in enumerate((60, 64, 67, 72, 76, 79, 84, 88))],
                                       (.7, 1.3, sweep(saws([midi(n) for n in (48, 60, 67, 72, 76)], 2.2, .008, 5), [(0, 500), (.5, 4200), (2.2, 900)], 2.6) * curve(2.2, (0, 0), (.02, 1), (1.4, .7), (2.2, 0))),
                                       (.7, .8, boom(.9, 200, 50))), **NEON),
    "neon_airhorn": lambda: room(place(2.5, (0, .9, sweep(saws([curve(.75, (0, 110), (.75, 880))], .75, .015, 5) + .4 * noise(.75), [(0, 300), (.75, 7000)], 2) * curve(.75, (0, .1), (.75, 1))),
                                       (.78, 1.4, saws([midi(n) for n in (45, 57, 64, 69, 73)], 1.4, .009, 5) * curve(1.4, (0, 1), (.9, .5), (1.4, 0))), (.78, 1, boom(1.2, 240, 45))), **NEON),
    "neon_quack": lambda: pingpong(place(.6, (0, 1, quack(440, .12)), (.15, 1, quack(330, .12)), (.3, 1, quack(220, .2))), .13, .3, 2),
    "neon_doom": lambda: room(place(2.2, *[(at, 1, fade(saws([660, 990], .16, .004, 3))) for at in (0, .24, .48)], (.7, 1.3, saws([55, 55.6, 110, 116], 1.3, .01, 4) * curve(1.3, (0, 1), (1.3, 0))), (.7, 1, boom(1.3, 220, 42))), **NEON),
    "neon_pop": lambda: pingpong(ring(.09, [(1760, 1, .08), (2637, .5, .05)]), .07, .35, 2),

    # Scurvy Cove: timber, sea, squeezebox and cannon.
    "pirate_thunk": lambda: room(place(.4, (0, 1, dart(1.3, .5, .8)), (0, .5, ring(.3, [(290, 1, .16), (520, .6, .1), (870, .4, .07)]))), **DECK),
    "pirate_thunk2": lambda: room(place(.4, (0, 1, dart(1.4, .4, .72)), (0, .5, ring(.3, [(255, 1, .18), (470, .6, .1), (790, .4, .07)]))), **DECK),
    "pirate_thunk3": lambda: room(place(.4, (0, 1, dart(1.2, .6, .9)), (0, .5, ring(.3, [(330, 1, .14), (600, .6, .1), (960, .4, .07)]))), **DECK),
    "pirate_boing": lambda: room(splash(.9), **DECK),
    "pirate_zap": lambda: room(place(.8, *[(at, g, ring(.5, [(f, 1, .3), (f * 1.52, .8, .24), (f * 2.41, .6, .18), (f * 3.3, .35, .1)], .2)) for at, g, f in ((0, 1, 2350), (.07, .8, 2790), (.13, .9, 2510), (.21, .6, 3130), (.27, .5, 2640))]), **DECK),
    "pirate_ding": lambda: room(place(1.7, (0, 1, bell(740, 1.3)), (.24, .9, bell(740, 1.4))), **DECK),
    "pirate_trombone": lambda: room(place(2.0, (0, .8, sweep(noise(.55), [(0, 2600), (.55, 700)], 1.2) * curve(.55, (0, 0), (.45, .6), (.55, 0))), (0, .5, np.sin(2 * np.pi * np.cumsum(curve(.55, (0, 1900), (.55, 600))) / SR) * curve(.55, (0, 0), (.1, .5), (.5, .8), (.55, 0))),
                                          (.55, 1.4, splash(1.3))), **DECK),
    "pirate_groan": lambda: room(place(1.7, (0, .7, creak(.8, 22, 60)), (.25, 1.2, crowd(1.4, 14, "groan"))), **DECK),
    "pirate_fanfare": lambda: room(place(3.6, (0, 1.6, tune([((67, 59), .16), ((72, 64), .16), ((72, 64), .16), ((76, 67), .16), ((74, 65), .16), ((71, 62), .16), ((72, 64, 60), .75)], squeezebox)),
                                         *[(i * .32, .6, boom(.25, 170, 80, crack=.3, rumble=.1)) for i in range(4)], (1.0, 1, crowd(2.4, 22, "cheer")), (1.0, .8, boom(1.4))), **DECK),
    "pirate_airhorn": lambda: room(place(3.0, (0, 1.4, boom(1.5, 190, 48, crack=1.1, rumble=.8)), (.5, 1.1, boom(1.6, 170, 44, crack=.9, rumble=.8)), (.75, 1, crowd(2.0, 20, "cheer"))), **DECK),
    "pirate_quack": lambda: room(place(.8, *[(at, 1, fade(np.tanh(2 * sweep(saws([p * curve(l, (0, .8), (l * .3, 1.25), (l, .7))], l, .01, 2) + .5 * noise(l), [(0, 1700), (l * .3, 2900), (l, 1500)], 1.4)), .01, .05)) for at, p, l in ((0, 560, .22), (.28, 640, .36))]), **DECK),
    "pirate_doom": lambda: room(place(2.4, *[(at, .9, boom(.4, 150, 65, crack=.25, rumble=.15)) for at in (0, .16, .32, .48)], (.7, 1.5, boom(1.6, 180, 42, crack=.8)), (.65, .6, tune([((45, 48, 52), 1.1)], horns))), **DECK),
    "pirate_pop": lambda: room(place(.25, (0, 1, np.sin(2 * np.pi * np.cumsum(curve(.07, (0, 380), (.07, 1300))) / SR) * np.exp(-secs(.07) / .025)), (.0, .5, ring(.1, [(620, 1, .05)]))), **DECK),

    # Gravely Manor: coffin lids, organ, bells, thunder and draughts.
    "haunted_thunk": lambda: room(dart(1.5, .4, .7), **{**CRYPT, "size": 1.1, "wet": .35}),
    "haunted_thunk2": lambda: room(dart(1.6, .3, .62), **{**CRYPT, "size": 1.1, "wet": .35}),
    "haunted_thunk3": lambda: room(dart(1.4, .5, .78), **{**CRYPT, "size": 1.1, "wet": .35}),
    "haunted_boing": lambda: room(creak(1.0, 18, 75), **{**CRYPT, "size": 1.3, "wet": .3}),
    "haunted_zap": lambda: room(place(.9, *[(i * .055, .8, pluck(midi(n), .7, .8)) for i, n in enumerate((69, 72, 75, 78, 81))]), **{**CRYPT, "size": 1.5}),
    "haunted_ding": lambda: room(place(2.2, (0, 1, bell(392, 2.0, .8)), (.05, .3, ghost(1.6, 330, 520))), **CRYPT),
    "haunted_trombone": lambda: room(tune([((57, 60, 63), .32), ((56, 59, 62), .32), ((55, 58, 61), .32), ((38, 50, 53, 56), 1.1)], organ), **CRYPT),
    "haunted_groan": lambda: room(place(1.9, (0, 1, ghost(1.8, 300, 470)), (.15, .8, ghost(1.6, 225, 350)), (.1, .5, crowd(1.6, 6, "groan"))), **CRYPT),
    "haunted_fanfare": lambda: room(place(3.6, (0, 1.2, tune([((69, 57), .09), ((67, 55), .09), ((69, 57), .55), ((67, 55), .1), ((65, 53), .1), ((64, 52), .1), ((62, 50), .1), ((61, 49), .22), ((62, 50), .35), ((50, 57, 62, 66, 69), 1.3)], organ)),
                                          (1.7, .7, bell(294, 1.8))), **CRYPT),
    "haunted_airhorn": lambda: room(place(3.0, (0, 1.3, boom(2.6, 120, 40, body=.7, crack=1.6, rumble=1.3)), (.09, .8, boom(1.2, 160, 50, crack=1.4, rumble=.6)), (.5, .6, ghost(2.0, 260, 620))), **CRYPT),
    "haunted_quack": lambda: room(place(.8, *[(i * .15, 1 - i * .12, voice(p * curve(.12, (0, 1.2), (.12, .85)), .12, "a", .3) * np.sin(np.pi * secs(.12) / .12)) for i, p in enumerate((460, 430, 395, 360))]), **{**CRYPT, "size": 1.3, "wet": .35}),
    "haunted_doom": lambda: room(place(2.6, (0, 1, bell(147, 2.4, .7)), (0, .6, boom(1.0, 130, 50, crack=.2)), (.75, .9, bell(139, 1.8, .7))), **CRYPT),
    "haunted_pop": lambda: room(ring(.2, [(720, 1, .07), (1130, .6, .05), (1890, .4, .03)], .3), **{**CRYPT, "size": .9, "wet": .3}),

    # Velvet Underlair: bongos, wah guitar, vibraphone, sitar and very eager brass.
    "spy_thunk": lambda: room(place(.35, (0, 1, dart(.9, .7, 1.1)), (0, .5, bongo(330))), **LOUNGE),
    "spy_thunk2": lambda: room(place(.35, (0, 1, dart(1.0, .6, 1.0)), (0, .5, bongo(260))), **LOUNGE),
    "spy_thunk3": lambda: room(place(.35, (0, 1, dart(.8, .8, 1.2)), (0, .5, bongo(410))), **LOUNGE),
    "spy_boing": lambda: room(sitar(midi(50), .9, 1.35), **LOUNGE),
    "spy_zap": lambda: room(place(.7, (0, .9, wahwah([midi(n) for n in (57, 64, 67, 72)], .22)), (.16, 1, wahwah([midi(n) for n in (59, 66, 69, 74)], .35))), **LOUNGE),
    "spy_ding": lambda: room(place(1.6, *[(i * .08, .8, vibes(midi(n), 1.2)) for i, n in enumerate((67, 71, 74, 78, 81))]), **LOUNGE),
    "spy_trombone": lambda: room(place(2.2, (0, 1, wah(midi(62), .28, midi(60))), (.34, 1, wah(midi(59), .28, midi(57))), (.7, 1.1, wah(midi(56), 1.2, midi(47))), (.7, .4, bongo(200)), (.95, .4, bongo(170))), **LOUNGE),
    "spy_groan": lambda: room(place(1.6, (0, 1, crowd(1.4, 12, "groan")), (.1, .4, sitar(midi(45), 1.3, 1.12))), **LOUNGE),
    "spy_fanfare": lambda: room(place(3.5, (0, 1.2, tune([((57, 64, 69), .14), ((60, 67, 72), .28), ((57, 64, 69), .14), ((62, 69, 74), .28), ((63, 70, 75), .14), ((64, 71, 76), .9)], horns, .8)),
                                      *[(i * .14, .45, bongo(rng.choice([260, 330, 410]))) for i in range(13)], (1.0, .8, wahwah([midi(n) for n in (52, 59, 64, 67)], .5)), (1.0, .8, crowd(2.2, 20, "cheer"))), **LOUNGE),
    "spy_airhorn": lambda: room(place(2.6, (0, 1.2, horns([midi(n) for n in (59, 65, 69, 74)], .16)), (.24, 1.4, horns([midi(n) for n in (60, 66, 70, 75, 80)], .95)), (.24, .7, boom(.8, 170, 60, crack=.6)), (.6, .9, crowd(1.8, 20, "cheer"))), **LOUNGE),
    "spy_quack": lambda: room(place(.6, (0, 1, wah(midi(72), .15)), (.18, 1, wah(midi(66), .28, midi(61)))), **LOUNGE),
    "spy_doom": lambda: room(place(2.4, *[(at, .9, horns([midi(n), midi(n + 7)], .2)) for at, n in ((0, 45), (.26, 46), (.52, 47), (.78, 48))], (1.08, 1.3, horns([midi(n) for n in (41, 47, 52, 56)], 1.0)), (1.08, .7, boom(1.1, 160, 50, crack=.3))), **LOUNGE),
    "spy_pop": lambda: room(bongo(520, .12), **LOUNGE),

    # Drizzle Court: a small flat with a kettle, a doorbell, a dripping tap and very few guests.
    "brit_thunk": lambda: room(dart(.8, .8, 1.15), **FLAT),
    "brit_thunk2": lambda: room(dart(.9, .7, 1.05), **FLAT),
    "brit_thunk3": lambda: room(dart(.7, .9, 1.3), **FLAT),
    "brit_boing": lambda: room(place(.9, (0, 1, drip(640)), (.24, .8, drip(820)), (.44, .9, drip(560)), (0, .4, dart(.6, .2, 1.4))), **FLAT),
    "brit_zap": lambda: room(place(.6, (0, 1, ring(.5, [(2480, 1, .16), (4130, .6, .1), (6350, .3, .05)], .1)), (.09, .7, ring(.4, [(2610, 1, .12), (4390, .5, .08)], .1))), **FLAT),
    "brit_ding": lambda: room(place(1.7, (0, 1, vibes(midi(76), 1.0)), (.42, 1, vibes(midi(72), 1.25))), **FLAT),
    "brit_trombone": lambda: room(place(2.1, *[(at, 1, squeezebox([midi(n)], d) * curve(d, (0, 1), (d, .7))) for at, n, d in ((0, 64, .3), (.36, 63, .3), (.72, 62, .3))], (1.08, 1.1, squeezebox([midi(61), midi(55)], .9)), (1.95, .8, drip(600))), **FLAT),
    "brit_groan": lambda: room(crowd(1.4, 4, "groan"), **FLAT),
    "brit_fanfare": lambda: room(place(3.2, (0, 1.2, tune([((67, 72), .2), ((67, 72), .1), ((72, 76), .3), ((71, 74), .15), ((72, 76), .15), ((74, 79), .7)], squeezebox)), (1.0, .7, claps(2.0, 5)), (1.0, .7, crowd(1.4, 4, "cheer"))), **FLAT),
    "brit_airhorn": lambda: room(place(2.6, (0, 1.2, kettle(1.4)), (1.4, 1, dart(.5, 1.4, 1.6)), (1.25, 1, crowd(1.3, 6, "cheer")), (1.3, .5, claps(1.2, 6))), **FLAT),
    "brit_quack": lambda: room(place(.8, *[(at, 1, voice(p * curve(l, (0, 1.05), (l, .9)), l, "e", .35) * np.sin(np.pi * secs(l) / l) ** .5) for at, p, l in ((0, 170, .13), (.24, 150, .2))]), **FLAT),     # ahem
    "brit_doom": lambda: room(place(2.4, *[(at, 1, saws([98, 98.7], .42, .004, 3) * curve(.42, (0, 0), (.01, 1), (.4, 1), (.42, 0))) for at in (0, .55)], (1.15, .8, ring(.9, [(196, 1, .4), (311, .7, .3), (523, .4, .2)], .4)), (1.15, .6, dart(1.5, .2, .6))), **FLAT),
    "brit_pop": lambda: room(place(.12, (0, 1, dart(.2, 1.4, 2.0)[: int(SR * .1)])), **FLAT),

    # Bok Braai: hide drums, marimba, meat on the fire, a vuvuzela and a stadium's worth of neighbours.
    "braai_thunk": lambda: room(place(.4, (0, 1, dart(1.1, .6, .9)), (0, .5, drum(180, .3))), **VELD),
    "braai_thunk2": lambda: room(place(.4, (0, 1, dart(1.2, .5, .8)), (0, .5, drum(150, .3))), **VELD),
    "braai_thunk3": lambda: room(place(.4, (0, 1, dart(1.0, .7, 1.0)), (0, .5, drum(215, .3))), **VELD),
    "braai_boing": lambda: room(sizzle(.8), **VELD),
    "braai_zap": lambda: room(place(.7, *[(i * .06, .9, marimba(midi(n))) for i, n in enumerate((67, 70, 74, 79))]), **VELD),
    "braai_ding": lambda: room(place(1.6, *[(i * .11, 1, marimba(midi(n), .7)) for i, n in enumerate((72, 76, 79, 84))], (.33, .6, marimba(midi(76), .7)), (.05, .1, sizzle(1.2))), **VELD),
    "braai_trombone": lambda: room(place(2.0, (0, 1.1, vuvuzela(curve(1.7, (0, 233), (.6, 220), (1.7, 105)), 1.7))), **VELD),
    "braai_groan": lambda: room(crowd(1.7, 34, "groan"), **VELD),
    "braai_fanfare": lambda: room(place(3.6, *[(i * .15, .8, drum(f)) for i, f in enumerate((120, 180, 180, 120, 180, 215, 120, 180))], (0, 1, tune([((67, 72), .15), ((67, 72), .15), ((70, 74), .15), ((72, 76), .3), ((70, 74), .15), ((72, 76, 79), .8)], lambda fs, d: sum(marimba(f, max(d, .5)) for f in fs))),
                                        (1.0, 1.2, crowd(2.5, 34, "cheer")), (1.1, .4, vuvuzela(233, 1.6)), (1.0, .9, claps(2.4, 30))), **VELD),
    "braai_airhorn": lambda: room(place(3.0, (0, 1.2, vuvuzela(233, 1.5)), (.12, .8, vuvuzela(239, 1.5)), (.3, .7, vuvuzela(228, 1.5)), (.7, 1.2, crowd(2.2, 34, "cheer")), (.7, .8, drum(110))), **VELD),
    "braai_quack": lambda: room(place(1.0, (0, 1, hadeda(.2)), (.25, .9, hadeda(.2)), (.5, 1, hadeda(.36))), **VELD),
    "braai_doom": lambda: room(place(2.4, (0, .8, whistle(.22)), (.3, .9, whistle(.7)), (1.0, 1.3, drum(90, .9)), (1.05, 1, crowd(1.3, 26, "ooh"))), **VELD),
    "braai_pop": lambda: room(marimba(midi(84), .15), **VELD),

    # Chatsworth Drift: a straight six, tyres, a turbo, spanners and a street full of hooters.
    "bimmer_thunk": lambda: room(place(.4, (0, 1, dart(1.0, .8, 1.05)), (.01, .3, spanner(1150))), **STREET),
    "bimmer_thunk2": lambda: room(place(.4, (0, 1, dart(1.1, .7, .95)), (.01, .3, spanner(960))), **STREET),
    "bimmer_thunk3": lambda: room(place(.4, (0, 1, dart(.9, .9, 1.15)), (.01, .3, spanner(1380))), **STREET),
    "bimmer_boing": lambda: room(tyres(.45), **STREET),
    "bimmer_zap": lambda: room(place(.8, (0, .9, engine(.3, (0, 2600), (.3, 5200))), (.28, 1, psssh(.45))), **STREET),
    "bimmer_ding": lambda: room(place(1.2, (0, 1, hooter(.13)), (.2, 1, hooter(.13)), (.4, 1.1, hooter(.4))), **STREET),
    "bimmer_trombone": lambda: room(place(2.2, *[(i * .2, .7, engine(.17, (0, 500), (.08, 800), (.17, 450))) for i in range(5)], (1.0, 1, engine(.9, (0, 1500), (.35, 900), (.9, 260))), (1.85, 1, boom(.3, 200, 80, crack=.8))), **STREET),
    "bimmer_groan": lambda: room(crowd(1.5, 16, "groan"), **STREET),
    "bimmer_fanfare": lambda: room(place(3.6, (0, 1.1, engine(.55, (0, 1200), (.45, 6400), (.55, 5000))), (.55, 1, engine(.55, (0, 3800), (.45, 6800), (.55, 5200))), (1.1, 1.1, engine(1.0, (0, 4200), (.8, 7000), (1.0, 5200))),
                                         (1.2, 1, crowd(2.3, 26, "cheer")), (2.1, .7, hooter(.14)), (2.32, .7, hooter(.14)), (2.54, .8, hooter(.5)), (2.05, .8, psssh(.5))), **STREET),
    "bimmer_airhorn": lambda: room(place(3.2, (0, 1, engine(2.6, (0, 2500), (.4, 6500), (.9, 5600), (1.4, 6900), (2.0, 5800), (2.6, 6900))), (.25, .9, tyres(2.3)), (.8, .9, crowd(2.3, 24, "cheer")), (2.6, .9, psssh(.5))), **STREET),
    "bimmer_quack": lambda: room(place(.5, *[(at, 1, fade(saws([f], .08, .002, 2), .002, .01)) for at, f in ((0, 1250), (.14, 1250))], (.02, .5, spanner(700))), **STREET),      # the alarm
    "bimmer_doom": lambda: room(place(2.6, (0, 1, engine(1.5, (0, 900), (1.4, 5800), (1.5, 6000))), (0, .5, sweep(noise(1.5), [(0, 900), (1.5, 6500)], 1.2) * curve(1.5, (0, 0), (1.4, 1), (1.5, 0))), (1.5, 1.2, psssh(.7)), (1.5, .9, boom(1.0, 160, 50, crack=.3))), **STREET),
    "bimmer_pop": lambda: room(place(.16, (0, 1, spanner(2100)[: int(SR * .06)]), (.07, .6, spanner(1700)[: int(SR * .06)])), **STREET),
}
QUIET = {"thunk": -12, "pop": -15, "zap": -10, "boing": -9}     # the ones heard all night sit under the big moments


def make(name):
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))       # each sound is the same every time, whatever else is made
    base = name.split("_")[-1].rstrip("23")
    s = finish(SOUNDS[name](), QUIET.get(base, -6.5))
    with wave.open(str(OUT / f"{name}.wav"), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((s.T * 32767).astype("<i2").tobytes())
    return f"{name:18} {s.shape[1] / SR:5.2f}s"


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(make, sys.argv[1:] or SOUNDS):
            print(line)

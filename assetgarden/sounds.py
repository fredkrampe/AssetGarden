"""The world's ambient sound: seamless loops synthesized here, or audio files you supply in their place.

`build()` (run by `ag sounds`, and by `ag world` and the editor's "Walk it" through world.write_json) writes
one file per sound id into godot/sounds/:

- If `sounds/<id>.ogg` or `sounds/<id>.wav` exists (in the repository, beside assets/), it is copied as it is.
  That is how a recording replaces a synthesized sound. A looping sound's file must loop seamlessly.
  Several takes of a sound are numbered: `sounds/<id>_1.ogg`, `<id>_2.wav` and so on (`<id>.ogg` may be one
  of them). They are copied as godot/sounds/<id>_1, <id>_2, ... in name order; the world plays a different
  one each time (a one-shot) or gives each place its own (a loop).
- Otherwise a synthesized sound is generated (`SYNTH`), as godot/sounds/<id>.wav.
- A file-only sound (`FILE_ONLY`: the sheep and cows) has no synthesized version and stays silent until you
  supply its file.

godot/sounds/ is rebuilt output (gitignored, with a .gdignore so the editor leaves it alone). The world loads
the files directly at run time (godot/world/sounds.gd), so no Godot import is needed. Where each sound
plays is decided in Godot (godot/world/ambience.gd, stream_water.gd); see docs/sections.md "Sound".

Everything is generated from fixed seeds, so the same code always gives the same sound. Every loop wraps
round: noise is shaped in the frequency domain (periodic by construction) and events near the end carry over
to the start, so there is no click or gap at the seam.
"""
from __future__ import annotations

import hashlib
import json
import shutil
import wave
from pathlib import Path

import numpy as np

from .manifest import ROOT
from .stages.godot_import import GODOT_PROJECT

SR = 44100
SUPPLIED = ROOT / "sounds"            # your recordings: <id>.ogg or <id>.wav, or takes <id>_1.ogg ...
DEST = GODOT_PROJECT / "sounds"       # what the world plays (rebuilt)
EXTS = (".ogg", ".wav")
STAMP = "stamp.json"


# -- building blocks ----------------------------------------------------------------------------------------

def _freqs(n: int) -> np.ndarray:
    return np.fft.rfftfreq(n, 1 / SR)


def shaped_noise(rng, n: int, gain) -> np.ndarray:
    """White noise of `n` samples filtered by `gain(freqs)` in the frequency domain: periodic, so it loops."""
    spec = np.fft.rfft(rng.standard_normal(n)) * gain(_freqs(n))
    return np.fft.irfft(spec, n)


def band(lo: float, hi: float, order: float = 2.0):
    """A smooth band-pass gain from `lo` to `hi` Hz."""
    def g(f):
        f = np.maximum(f, 1e-3)
        return 1 / (1 + (lo / f) ** (2 * order)) / (1 + (f / hi) ** (2 * order))
    return g


def envelope(rng, n: int, slowest_s: float, fastest_s: float, lo: float, hi: float) -> np.ndarray:
    """A smooth random curve between `lo` and `hi` that repeats every `n` samples (a Fourier series of the
    loop's own harmonics, from periods of `slowest_s` down to `fastest_s`)."""
    secs = n / SR
    k = np.arange(max(1, round(secs / slowest_s)), max(2, round(secs / fastest_s)) + 1)
    amp = rng.uniform(0.3, 1.0, k.size) / np.sqrt(k)
    phase = rng.uniform(0, 2 * np.pi, k.size)
    t = np.arange(n) / n
    c = (amp[:, None] * np.sin(2 * np.pi * k[:, None] * t[None, :] + phase[:, None])).sum(0)
    c = (c - c.min()) / (np.ptp(c) or 1)
    return lo + (hi - lo) * c


def place(out: np.ndarray, event: np.ndarray, at: int) -> None:
    """Add `event` into `out` from sample `at`, wrapping round the end of the loop."""
    n = out.size
    at %= n
    first = min(event.size, n - at)
    out[at:at + first] += event[:first]
    rest = event[first:]
    while rest.size:
        take = min(rest.size, n)
        out[:take] += rest[:take]
        rest = rest[take:]


def lowpass(x: np.ndarray, hz: float) -> np.ndarray:
    """A gentle low-pass (distance dulls a sound)."""
    spec = np.fft.rfft(x) / np.sqrt(1 + (_freqs(x.size) / hz) ** 4)
    return np.fft.irfft(spec, x.size)


def reverb(rng, x: np.ndarray, decay_s: float, mix: float) -> np.ndarray:
    """A plain room/woods tail: circular convolution with decaying noise (circular, so the loop still wraps)."""
    m = int(decay_s * SR * 1.5)
    t = np.arange(m) / SR
    ir = rng.standard_normal(m) * np.exp(-6.9 * t / decay_s)
    ir = lowpass(ir, 4000)
    ir /= np.sqrt((ir ** 2).sum())
    pad = np.zeros(x.size)
    pad[:min(m, x.size)] = ir[:x.size]
    wet = np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(pad), x.size)
    return (1 - mix) * x + mix * wet * (np.sqrt((x ** 2).mean()) / (np.sqrt((wet ** 2).mean()) or 1))


def tone(freqs: np.ndarray, harmonics=((1, 1.0), (2, 0.12)), attack_s=0.006, release_s=0.02) -> np.ndarray:
    """A note following the frequency curve `freqs` (Hz per sample), with a soft start and end."""
    phase = 2 * np.pi * np.cumsum(freqs) / SR
    sig = sum(a * np.sin(h * phase) for h, a in harmonics)
    n = freqs.size
    env = np.ones(n)
    a, r = min(n // 2, int(attack_s * SR)), min(n // 2, int(release_s * SR))
    if a:
        env[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2
    if r:
        env[-r:] = np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return sig * env


def glide(f0: float, f1: float, secs: float, vibrato_hz=0.0, vibrato=0.0, curve=1.0) -> np.ndarray:
    n = max(8, int(secs * SR))
    t = np.linspace(0, 1, n)
    f = f0 + (f1 - f0) * t ** curve
    if vibrato:
        f *= 1 + vibrato * np.sin(2 * np.pi * vibrato_hz * t * secs)
    return f


def sequence(parts: list[tuple[np.ndarray, float]]) -> np.ndarray:
    """Notes (each with the silence after it, in seconds) one after the other."""
    out = []
    for note, gap in parts:
        out += [note, np.zeros(int(gap * SR))]
    return np.concatenate(out) if out else np.zeros(1)


# -- birds ---------------------------------------------------------------------------------------------------

def whistler(rng):
    """A blackbird or robin: a phrase of clear, gliding whistled notes. Returns a song maker (each call a
    variation on the same bird's phrase)."""
    base = rng.uniform(1800, 3000)
    shape = [(rng.uniform(0.8, 1.5), rng.uniform(0.8, 1.5), rng.uniform(0.05, 0.22)) for _ in range(rng.integers(4, 8))]

    def song(r):
        notes = []
        for a, b, d in shape[:r.integers(3, len(shape) + 1)]:
            f0, f1 = base * a * r.uniform(0.95, 1.05), base * b * r.uniform(0.95, 1.05)
            notes.append((tone(glide(f0, f1, d * r.uniform(0.85, 1.15), r.uniform(25, 45), 0.012, r.uniform(0.6, 2))),
                          r.uniform(0.02, 0.09)))
        return sequence(notes)
    return song


def trill(rng):
    """A wren or chaffinch: a fast run of short notes falling in pitch, ending in a flourish."""
    hi, lo = rng.uniform(4800, 6500), rng.uniform(2800, 3800)
    count = int(rng.integers(12, 26))

    def song(r):
        n = int(count * r.uniform(0.8, 1.1))
        notes = []
        for k in range(n):
            f = hi + (lo - hi) * (k / n) ** 0.7
            d = r.uniform(0.022, 0.04)
            notes.append((tone(glide(f * 1.08, f * 0.9, d), release_s=0.008, attack_s=0.003), r.uniform(0.025, 0.04)))
        notes.append((tone(glide(lo * 1.6, lo * 0.8, 0.12, 50, 0.02)), 0.0))
        return sequence(notes)
    return song


def two_note(rng):
    """A great tit: "tee-cher, tee-cher, tee-cher"."""
    a, b = rng.uniform(4800, 5800), rng.uniform(3200, 3800)

    def song(r):
        parts = []
        for _ in range(r.integers(3, 6)):
            parts += [(tone(glide(a * 1.05, a * 0.95, 0.07)), 0.03), (tone(glide(b, b * 0.97, 0.09)), 0.11)]
        return sequence(parts)
    return song


def pigeon(rng):
    """A wood pigeon, far off: soft, low hooting in its five-beat rhythm."""
    f = rng.uniform(420, 520)
    hoot = lambda r, d, up: tone(glide(f * r.uniform(0.97, 1.0), f * up, d, 6, 0.01, 0.5),
                                 harmonics=((1, 1.0), (2, 0.3), (3, 0.08)), attack_s=0.05, release_s=0.12)

    def song(r):
        phrase = [(hoot(r, 0.35, 0.92), 0.12), (hoot(r, 0.55, 1.05), 0.15), (hoot(r, 0.3, 0.93), 0.1),
                  (hoot(r, 0.3, 0.95), 0.1), (hoot(r, 0.35, 0.9), 0.6)]
        return sequence(phrase * int(r.integers(2, 4)))
    return song


def skylark(rng):
    """A skylark high over the fields: a long, fast, rambling warble."""
    def song(r):
        notes = []
        for _ in range(int(r.uniform(6, 14) * 11)):
            f0 = r.uniform(2400, 5200)
            notes.append((tone(glide(f0, f0 * r.uniform(0.8, 1.25), r.uniform(0.03, 0.09), r.uniform(30, 70),
                                     0.03), attack_s=0.004, release_s=0.01), r.uniform(0.0, 0.03)))
        return sequence(notes)
    return song


def sparrow(rng):
    """House sparrows: short, plain "chip" calls."""
    f = rng.uniform(3000, 3800)

    def song(r):
        return sequence([(tone(glide(f * r.uniform(1.1, 1.25), f * r.uniform(0.85, 0.95), r.uniform(0.05, 0.08)),
                               harmonics=((1, 1.0), (2, 0.3), (3, 0.1))), r.uniform(0.15, 0.5))
                         for _ in range(r.integers(2, 6))])
    return song


def chorus(seed: int, secs: float, birds: list[tuple], decay_s: float, mix: float) -> np.ndarray:
    """Birds singing at their own pace round the listener. `birds`: (kind, how loud 0-1, seconds between
    songs (lo, hi)); quieter birds are further away, so they are also duller."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    out = np.zeros(n)
    for kind, loud, (lo, hi) in birds:
        song = kind(rng)
        dull = 2500 + 9000 * loud
        t = rng.uniform(0, hi)
        while t < secs:
            s = song(rng) * loud * rng.uniform(0.8, 1.0)
            place(out, lowpass(s, dull), int(t * SR))
            t += s.size / SR + rng.uniform(lo, hi)
    return reverb(rng, out, decay_s, mix)


# -- the sounds ----------------------------------------------------------------------------------------------

def brook(seed: int = 11, secs: float = 20.0) -> np.ndarray:
    """A shallow stream over stones: a bed of bright rushing noise with many small bubbles (short sine blips
    rising in pitch as they decay) babbling in it."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    rush = shaped_noise(rng, n, band(300, 2500, 1.5)) * envelope(rng, n, 6, 0.8, 0.7, 1.0)
    bubbles = np.zeros(n)
    busy = envelope(rng, n, 5, 0.5, 0.4, 1.0)
    count = int(secs * 420)
    for at in np.sort(rng.integers(0, n, count)):
        if rng.random() > busy[at]:
            continue
        f0 = np.exp(rng.uniform(np.log(400), np.log(2200)))
        d = rng.uniform(0.012, 0.045)
        m = int(d * SR)
        t = np.arange(m) / SR
        f = f0 * (1 + rng.uniform(0.4, 1.6) * t / d)
        blip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (d / 3)) * np.minimum(1, t / 0.002)
        place(bubbles, blip * np.exp(rng.uniform(np.log(0.05), np.log(0.6))), int(at))
    # the babble carries the sound; the rush (about 9 dB under it) only fills the gaps between bubbles
    rush *= 0.35 * np.sqrt((bubbles ** 2).mean() / (rush ** 2).mean())
    return reverb(rng, rush + bubbles, 0.35, 0.15)


def wind(seed: int = 23, secs: float = 32.0) -> np.ndarray:
    """Wind in the open: a low rumble, a whoosh that rises in pitch with each gust, and leaves rustling."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    gust = envelope(rng, n, 10, 1.2, 0.15, 1.0)
    rumble = shaped_noise(rng, n, band(30, 160, 2))
    low = shaped_noise(rng, n, band(250, 550, 2.5))
    high = shaped_noise(rng, n, band(550, 1100, 2.5))
    leaves = shaped_noise(rng, n, band(2000, 7000, 1.5)) * envelope(rng, n, 0.6, 0.08, 0.5, 1.0)
    unit = lambda x: x / np.sqrt((x ** 2).mean())
    return (0.5 * unit(rumble) * (0.5 + 0.5 * gust) + unit(low) * gust * (1 - 0.6 * gust)
            + 0.8 * unit(high) * gust ** 2 + 0.35 * unit(leaves) * gust ** 2.5)


def rain(seed: int = 101, secs: float = 24.0) -> np.ndarray:
    """Steady rain: a soft hiss of countless far drops, thousands of near drops ticking on leaves and ground
    (short bright clicks), and now and then a heavier drip plinking from eaves or branches."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    hiss = shaped_noise(rng, n, band(500, 7000, 1.2)) * envelope(rng, n, 8, 1.5, 0.8, 1.0)
    ticks = np.zeros(n)
    for at in rng.integers(0, n, int(secs * 900)):
        m = int(rng.uniform(0.002, 0.006) * SR)
        click = rng.standard_normal(m) * np.exp(-np.arange(m) / (m / 4))
        place(ticks, click * np.exp(rng.uniform(np.log(0.03), np.log(0.4))), int(at))
    ticks = np.fft.irfft(np.fft.rfft(ticks) * band(1200, 9000, 1.0)(_freqs(n)), n)  # bright, not clicky-low
    drips = np.zeros(n)
    for at in rng.integers(0, n, int(secs * 3)):
        f0 = rng.uniform(900, 2400)
        m = int(0.08 * SR)
        t = np.arange(m) / SR
        plink = np.sin(2 * np.pi * f0 * (1 + 0.6 * t / 0.08) * t) * np.exp(-t / 0.015) * np.minimum(1, t / 0.001)
        place(drips, plink * rng.uniform(0.2, 0.6), int(at))
    unit = lambda x: x / np.sqrt((x ** 2).mean())
    return reverb(rng, unit(hiss) + 0.7 * unit(ticks) + 0.25 * unit(drips), 0.4, 0.2)


def _knocks(rng, n: int, per_s: float, lo: float, hi: float, decay: tuple, loud: tuple) -> np.ndarray:
    """Many short knocks (a drop striking something), each a decaying tone at a random pitch in lo..hi Hz
    with a little noise in its attack; `decay` and `loud` are (lowest, highest)."""
    out = np.zeros(n)
    for at in rng.integers(0, n, int(n / SR * per_s)):
        d = rng.uniform(*decay)
        m = int(d * 5 * SR)
        t = np.arange(m) / SR
        f0 = np.exp(rng.uniform(np.log(lo), np.log(hi)))
        hit = (np.sin(2 * np.pi * f0 * t) + 0.5 * rng.standard_normal(m) * np.exp(-t / 0.002)) * np.exp(-t / d)
        place(out, hit * np.exp(rng.uniform(np.log(loud[0]), np.log(loud[1]))), int(at))
    return out


def rain_roof(seed: int = 103, secs: float = 20.0) -> np.ndarray:
    """Rain heard from under a roof (shelter.gd): a close, dull drumming of drops on tiles and boards, swelling
    and easing, a low roar of the downpour all round, and water running off the eaves in a trickle."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    swell = envelope(rng, n, 7, 1.2, 0.6, 1.0)
    drum = _knocks(rng, n, 1400, 180, 900, (0.004, 0.012), (0.05, 0.5))
    drum = np.fft.irfft(np.fft.rfft(drum) * band(150, 2200, 1.4)(_freqs(n)), n) * swell
    roar = shaped_noise(rng, n, band(120, 1500, 1.5)) * swell
    run = shaped_noise(rng, n, band(600, 3000, 2.0)) * envelope(rng, n, 2.0, 0.15, 0.3, 1.0)
    unit = lambda x: x / np.sqrt((x ** 2).mean())
    return reverb(rng, unit(drum) + 0.55 * unit(roar) + 0.25 * unit(run), 0.25, 0.25)


def rain_leaves(seed: int = 107, secs: float = 20.0) -> np.ndarray:
    """Rain heard from under a tree (shelter.gd): a soft, high pattering on the leaves overhead, the hiss of
    the rain beyond, and big drops gathering and falling from the branches round you."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    patter = _knocks(rng, n, 2200, 1500, 5000, (0.001, 0.003), (0.03, 0.3))
    patter = np.fft.irfft(np.fft.rfft(patter) * band(1200, 8000, 1.2)(_freqs(n)), n) * envelope(rng, n, 5, 0.6, 0.6, 1.0)
    hiss = shaped_noise(rng, n, band(400, 4000, 1.3))
    big = _knocks(rng, n, 6, 500, 1400, (0.01, 0.03), (0.3, 1.0))
    unit = lambda x: x / np.sqrt((x ** 2).mean())
    return reverb(rng, unit(patter) + 0.5 * unit(hiss) + 0.45 * unit(big), 0.45, 0.25)


def drips(seed: int = 109, secs: float = 24.0) -> np.ndarray:
    """After the rain, under the trees (shelter.gd): drops falling now and then from the leaves, some onto
    leaves below with a tick, some into puddles with a small plink."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    out = np.zeros(n)
    for at in rng.integers(0, n, int(secs * 9)):
        if rng.random() < 0.5:
            m = int(0.1 * SR)
            t = np.arange(m) / SR
            f0 = rng.uniform(1000, 2600)
            x = np.sin(2 * np.pi * f0 * (1 + 0.7 * t / 0.1) * t) * np.exp(-t / 0.018) * np.minimum(1, t / 0.001)
        else:
            x = burst(rng, 0.03, 2000, 7000, 0.004)
        place(out, x * rng.uniform(0.15, 1.0), int(at))
    return reverb(rng, out + 0.03 * shaped_noise(rng, n, band(300, 2000, 1.5)), 0.5, 0.3)


def birds_woods(seed: int = 31, secs: float = 60.0) -> np.ndarray:
    """Woodland birds in spring: blackbirds and a robin, a wren, a great tit, a wood pigeon further off."""
    return chorus(seed, secs, [(whistler, 0.9, (4, 10)), (whistler, 0.5, (5, 12)), (trill, 0.6, (6, 14)),
                               (two_note, 0.45, (8, 18)), (pigeon, 0.3, (12, 25)), (whistler, 0.25, (6, 14))],
                  decay_s=1.3, mix=0.3)


def birds_fields(seed: int = 41, secs: float = 60.0) -> np.ndarray:
    """Farmland birds: a skylark high up, sparrows in the hedges, a blackbird and a great tit further off."""
    return chorus(seed, secs, [(skylark, 0.35, (2, 6)), (sparrow, 0.6, (3, 9)), (sparrow, 0.35, (4, 10)),
                               (whistler, 0.4, (8, 18)), (two_note, 0.3, (10, 22))],
                  decay_s=0.5, mix=0.12)


def dawn_chorus(seed: int = 47, secs: float = 60.0) -> np.ndarray:
    """The dawn chorus, from before sunrise: many blackbirds, robins and thrushes near and far, wrens, great
    tits and a skylark, all singing at once and with little rest, in a wide, echoing space."""
    return chorus(seed, secs, [(whistler, 0.95, (1, 4)), (whistler, 0.7, (1, 5)), (whistler, 0.5, (2, 5)),
                               (whistler, 0.35, (1, 4)), (whistler, 0.25, (2, 6)), (whistler, 0.18, (1, 5)),
                               (trill, 0.6, (3, 8)), (trill, 0.3, (3, 9)), (two_note, 0.45, (4, 10)),
                               (two_note, 0.25, (5, 12)), (skylark, 0.2, (2, 6)), (pigeon, 0.25, (10, 20))],
                  decay_s=1.6, mix=0.35)


def crickets(seed: int = 53, secs: float = 24.0) -> np.ndarray:
    """A summer night in the grass: crickets chirping, each at its own steady rate, and a distant trill."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    out = np.zeros(n)
    for _ in range(6):
        f = rng.uniform(4200, 4900)
        loud = rng.uniform(0.15, 1.0)
        pulses = int(rng.integers(3, 5))
        chirp = sequence([(tone(np.full(int(0.014 * SR), f), harmonics=((1, 1.0), (2, 0.05)),
                                attack_s=0.002, release_s=0.004), 0.014)] * pulses)
        chirp = lowpass(chirp, 3000 + 9000 * loud) * loud
        count = int(round(secs / rng.uniform(0.45, 0.9)))  # a whole number of chirps per loop: steady at the seam
        period = n / count
        start = rng.uniform(0, period)
        for k in range(count):
            place(out, chirp * rng.uniform(0.85, 1.0), int(start + k * period + rng.uniform(-0.01, 0.01) * SR))
    trill_f = rng.uniform(3600, 4000)
    t = np.arange(n) / SR
    far = np.sin(2 * np.pi * trill_f * t) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 30 * t)))
    far = lowpass(far, 4500) * 0.08 * envelope(rng, n, 8, 2, 0.3, 1.0)
    return reverb(rng, out + far, 0.6, 0.15)


def owl(seed: int = 71) -> np.ndarray:
    """A tawny owl calling (one call, not a loop): a long, soft hoot, a pause, then a quavering
    "hoo, hu-hu-hoooo"."""
    rng = np.random.default_rng(seed)
    f = 640.0
    harm = ((1, 1.0), (2, 0.18), (3, 0.04))

    def hoot(secs, f0, f1, quaver=0.0):
        x = tone(glide(f0, f1, secs, 18, quaver, 0.6), harmonics=harm, attack_s=0.04, release_s=min(0.2, secs / 3))
        return x * (1 + quaver * 8 * np.sin(np.linspace(0, 2 * np.pi * 18 * secs, x.size)))

    call = sequence([(hoot(0.55, f * 1.02, f * 0.94), rng.uniform(2.2, 3.0)),
                     (hoot(0.16, f * 0.98, f * 0.96), 0.12), (hoot(0.12, f, f * 0.97), 0.06),
                     (hoot(0.12, f, f * 0.97), 0.06), (hoot(0.9, f * 1.03, f * 0.92, 0.012), 0.0)])
    return one_shot(rng, lowpass(np.concatenate([call, np.zeros(SR)]), 3000), 1.4, 0.35)


def geese(seed: int = 73) -> np.ndarray:
    """A skein of geese going over, high up (one call, not a loop): many nasal honks, each a short, reedy
    "ahng" falling a little in pitch, overlapping irregularly as the birds call to one another, swelling
    and dying away over a few seconds."""
    rng = np.random.default_rng(seed)
    secs = 6.0
    out = np.zeros(int(secs * SR))
    harm = ((1, 0.5), (2, 1.0), (3, 0.8), (4, 0.55), (5, 0.35), (6, 0.2), (7, 0.1))  # reedy: strong overtones
    for _ in range(26):
        at = rng.beta(2.2, 2.4) * (secs - 0.6)  # most in the middle, as the skein passes over
        f0 = rng.uniform(300.0, 420.0)
        honk_s = rng.uniform(0.12, 0.24)
        x = tone(glide(f0 * 1.04, f0 * 0.9, honk_s, 22, 0.01, 0.5), harmonics=harm, attack_s=0.015, release_s=0.05)
        if rng.random() < 0.35:  # a double honk, "ah-ahng"
            x = sequence([(x * 0.7, 0.06), (x, 0.0)])
        swell = np.sin(np.pi * at / secs) ** 1.5
        place(out, x * swell * rng.uniform(0.4, 1.0), int(at * SR))
    return one_shot(rng, lowpass(out, 3800), 1.2, 0.3)


def redwing(seed: int = 75) -> np.ndarray:
    """Redwings calling as a flock passes (one call, not a loop): thin, high "tseeep"s, each a faint downward
    whistle, a few at a time."""
    rng = np.random.default_rng(seed)
    secs = 3.0
    out = np.zeros(int(secs * SR))
    for _ in range(9):
        at = rng.uniform(0.0, secs - 0.5)
        f0 = rng.uniform(6200.0, 7400.0)
        x = tone(glide(f0, f0 * rng.uniform(0.8, 0.88), rng.uniform(0.18, 0.32)), attack_s=0.03, release_s=0.08)
        place(out, x * rng.uniform(0.35, 1.0), int(at * SR))
    return one_shot(rng, out, 0.8, 0.25)


def one_shot(rng, x: np.ndarray, decay_s: float, mix: float) -> np.ndarray:
    """A sound played once (not looped), with reverb: padded with silence first, so its echo dies away
    before the circular reverb could wrap it round onto the start, and faded in and out at the very ends."""
    x = np.concatenate([np.zeros(int(0.05 * SR)), x, np.zeros(int((2 * decay_s + 0.5) * SR))])
    x = reverb(rng, x, decay_s, mix)
    fade = int(0.05 * SR)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x


def periodic_tone(rng, n: int, f0: float, wander: float, harmonics) -> np.ndarray:
    """A tone wandering in pitch round `f0` (by up to `wander`, e.g. 0.05), that still loops: its pitch curve
    repeats every `n` samples and is nudged so a whole number of cycles fits the loop."""
    f = f0 * envelope(rng, n, 3.0, 0.4, 1 - wander, 1 + wander)
    cycles = f.sum() / SR
    f *= max(1, round(cycles)) / cycles
    phase = 2 * np.pi * np.cumsum(f) / SR + rng.uniform(0, 2 * np.pi)  # tones started together would line up
    return sum(a * np.sin(k * phase) for k, a in harmonics)


# -- sounds of places (godot/world/local_sounds.gd puts them where they belong) -------------------------------

def bell(seed: int = 81) -> np.ndarray:
    """One stroke of a church bell, far off (one-shot: the clock strikes the hour with several). A bell's
    partials are not harmonic: the hum an octave below, the prime, a minor-third \"tierce\", the fifth, the
    nominal an octave up and a few above. Each partial is two slightly detuned tones, so it warbles as it
    dies away."""
    rng = np.random.default_rng(seed)
    prime = 300.0
    t = np.arange(int(7.0 * SR)) / SR
    partials = [(0.5, 0.5, 7.0), (1.0, 0.6, 4.0), (1.183, 0.5, 3.5), (1.497, 0.25, 2.0), (2.0, 1.0, 3.0),
                (2.5, 0.35, 1.5), (2.66, 0.3, 1.2), (3.0, 0.2, 0.9), (4.2, 0.15, 0.5)]
    x = np.zeros(t.size)
    for ratio, amp, decay in partials:
        f = prime * ratio
        beat = rng.uniform(0.15, 0.4) * ratio ** 0.5
        x += amp * 0.5 * (np.sin(2 * np.pi * (f - beat / 2) * t) + np.sin(2 * np.pi * (f + beat / 2) * t))             * np.exp(-t / decay)
    x *= np.minimum(1, t / 0.002) * np.cos(np.linspace(0, np.pi / 2, t.size)) ** 0.5
    x[:int(0.06 * SR)] += burst(rng, 0.06, 1500, 6000, 0.012) * 0.25  # the clapper's strike
    return one_shot(rng, lowpass(x, 2500), 2.0, 0.4)


def fountain(seed: int = 91, secs: float = 16.0) -> np.ndarray:
    """A fountain splashing into its basin: a bright, steady patter of falling drops, a few deeper plops
    where the jets land, and a hiss of spray under it all."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    drops = np.zeros(n)
    for at in rng.integers(0, n, int(secs * 900)):
        f0 = np.exp(rng.uniform(np.log(900), np.log(4000)))
        d = rng.uniform(0.005, 0.02)
        m = int(d * SR)
        tt = np.arange(m) / SR
        f = f0 * (1 + rng.uniform(0.2, 1.0) * tt / d)
        blip = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt / (d / 3)) * np.minimum(1, tt / 0.001)
        place(drops, blip * np.exp(rng.uniform(np.log(0.05), np.log(0.5))), int(at))
    for at in rng.integers(0, n, int(secs * 30)):
        place(drops, burst(rng, 0.08, 150, 600, 0.03) * rng.uniform(0.3, 0.8), int(at))
    spray = shaped_noise(rng, n, band(500, 6000, 1.2)) * envelope(rng, n, 4, 0.5, 0.85, 1.0)
    spray *= 0.7 * np.sqrt((drops ** 2).mean() / (spray ** 2).mean())
    return reverb(rng, drops + spray, 0.4, 0.12)


def bees(seed: int = 95, secs: float = 20.0) -> np.ndarray:
    """Bees round a hive: a dozen buzzing wings, each wavering in pitch and coming and going."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    harm = [(k, 1 / k ** 1.1) for k in range(1, 11)]
    out = np.zeros(n)
    for _ in range(12):
        near = envelope(rng, n, 6, 1, 0.0, 1.0) ** 2
        out += periodic_tone(rng, n, rng.uniform(200, 260), 0.06, harm) * near * rng.uniform(0.3, 1.0)
    return reverb(rng, lowpass(out, 3500), 0.2, 0.1)


def anvil(seed: int = 97) -> np.ndarray:
    """A smith at the anvil (one-shot: a bout of work): heavy blows on hot iron, a dull thud with a short
    ring, each followed by a light, bright tap or two of the hammer on the bare anvil."""
    rng = np.random.default_rng(seed)
    ratios = (1.0, 2.6, 4.3, 5.9)

    def ring(f0, decays, amps):
        tt = np.arange(int(1.2 * SR)) / SR
        return sum(a * np.sin(2 * np.pi * f0 * r * tt) * np.exp(-tt / d) for r, d, a in zip(ratios, decays, amps))             * np.minimum(1, tt / 0.0005)

    out = np.zeros(int(8.0 * SR))
    t = 0.1
    for _ in range(int(rng.integers(5, 9))):
        blow = ring(980 * rng.uniform(0.99, 1.01), (0.12, 0.07, 0.05, 0.03), (1.0, 0.5, 0.3, 0.15)) * 0.6
        blow[:int(0.1 * SR)] += burst(rng, 0.1, 100, 900, 0.02) * 0.9
        place(out, blow * rng.uniform(0.85, 1.0), int(t * SR))
        tap_t = t
        for _ in range(int(rng.integers(1, 3))):
            tap_t += rng.uniform(0.17, 0.22)
            tap = ring(1400 * rng.uniform(0.995, 1.005), (0.6, 0.35, 0.2, 0.1), (1.0, 0.45, 0.25, 0.1)) * 0.35
            place(out, tap * rng.uniform(0.7, 1.0), int(tap_t * SR))
        t = tap_t + rng.uniform(0.35, 0.5)
    out = out[:int((t + 1.2) * SR)]
    return one_shot(rng, out, 0.6, 0.2)


# -- weather --------------------------------------------------------------------------------------------------

def _rumble(rng, secs: float, lo: float, hi: float, swells: int, decay_s: float, attack_s: float) -> np.ndarray:
    """Thunder's roll: band-passed noise swelling and fading in a few rounded surges (the bolt's far reaches
    heard one after another), dying away over `decay_s`, and fluttering a little all through."""
    n = int(secs * SR)
    t = np.arange(n) / SR
    env = 0.5 * np.exp(-t / decay_s)
    for _ in range(swells):
        at = rng.uniform(0.0, secs * 0.55)
        width = rng.uniform(0.25, 1.1)
        env += rng.uniform(0.4, 1.0) * np.exp(-at / decay_s) * np.exp(-0.5 * ((t - at) / width) ** 2)
    env *= np.minimum(1.0, t / attack_s) * np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    body = shaped_noise(rng, n, band(lo, hi, 1.5))
    return body / np.sqrt((body ** 2).mean()) * env * envelope(rng, n, 0.7, 0.07, 0.55, 1.0)


def thunder_near(seed: int = 111) -> np.ndarray:
    """Thunder close by (one-shot): a sharp, tearing crack, then a heavy roll that rumbles on for seconds."""
    rng = np.random.default_rng(seed)
    secs = 9.0
    crack = np.zeros(int(secs * SR))
    crack[:int(0.3 * SR)] += burst(rng, 0.3, 600, 9000, 0.06, 0.0015)
    crack[:int(0.5 * SR)] += 0.6 * grains(rng, 0.5, 500, 1200, 8000, 0.08)  # the tearing
    crack[int(0.05 * SR):int(0.45 * SR)] += 0.7 * burst(rng, 0.4, 60, 700, 0.12, 0.004)  # the blow
    roll = _rumble(rng, secs, 25, 380, 8, 3.0, 0.15) + 0.35 * _rumble(rng, secs, 150, 1200, 5, 1.6, 0.1)
    return one_shot(rng, crack + 0.32 * roll, 2.5, 0.45)


def thunder_far(seed: int = 113) -> np.ndarray:
    """Thunder far off (one-shot): no crack, only a low, slow roll that swells and grumbles away."""
    rng = np.random.default_rng(seed)
    secs = 10.0
    roll = _rumble(rng, secs, 20, 260, 7, 3.5, 0.9) + 0.25 * _rumble(rng, secs, 100, 600, 4, 2.0, 0.8)
    return one_shot(rng, lowpass(roll, 500), 2.5, 0.4)



def burner(seed: int = 115, secs: float = 8.0) -> np.ndarray:
    """A hot-air balloon's burner firing, close overhead (a loop; flight.gd fades it in and out as the burner
    blasts): a deep, ragged roar of flame, its turbulence fluttering it many times a second, and the hiss of gas
    through the jets."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    unit = lambda x: x / np.sqrt((x ** 2).mean())
    roar = unit(shaped_noise(rng, n, band(60, 900, 1.5)))
    body = unit(shaped_noise(rng, n, band(300, 2200, 2.0)))
    hiss = unit(shaped_noise(rng, n, band(3000, 9000, 1.5)))
    flutter = envelope(rng, n, 0.25, 0.03, 0.55, 1.0)  # the flame's turbulence
    swell = envelope(rng, n, 2.5, 0.6, 0.85, 1.0)
    return (roar * flutter * swell + 0.45 * body * flutter + 0.12 * hiss) * 0.8


def wisp(seed: int = 117, secs: float = 16.0) -> np.ndarray:
    """Drifting as a will-o'-the-wisp (a loop, flight.gd): a faint glassy shimmer of high tones, each wandering
    a little in pitch and swelling and fading on its own, over a breath of airy whisper."""
    rng = np.random.default_rng(seed)
    n = int(secs * SR)
    unit = lambda x: x / np.sqrt((x ** 2).mean())
    shimmer = np.zeros(n)
    for f0 in (523.3, 659.3, 784.0, 987.8, 1174.7, 1568.0):
        tone = periodic_tone(rng, n, f0, 0.006, ((1, 1.0), (2, 0.15), (3, 0.05)))
        shimmer += unit(tone) * envelope(rng, n, 5.0, 1.2, 0.0, 1.0) ** 2
    breath = unit(shaped_noise(rng, n, band(1800, 6000, 1.5))) * envelope(rng, n, 4.0, 1.0, 0.2, 0.6)
    return reverb(rng, unit(shimmer) + 0.25 * breath, 1.2, 0.45)

# -- footsteps -----------------------------------------------------------------------------------------------
# One file per surface, holding STEPS_PER_FILE steps, each in its own STEP_SLOT_S slot from the slot's start
# (godot/world/sounds.gd variants() cuts them apart; footsteps.gd plays one at random per step). A step is a
# heel and then the toe, HEEL_TOE_S later and softer.

STEP_SLOT_S = 0.6
STEPS_PER_FILE = 8
HEEL_TOE_S = (0.05, 0.09)


def burst(rng, secs: float, lo: float, hi: float, decay_s: float, attack_s: float = 0.002) -> np.ndarray:
    """A puff of band-passed noise dying away (a scuff, a swish)."""
    n = max(16, int(secs * SR))
    t = np.arange(n) / SR
    x = np.fft.irfft(np.fft.rfft(rng.standard_normal(n)) * band(lo, hi, 1.5)(_freqs(n)), n)
    tail = np.cos(np.linspace(0, np.pi / 2, n)) ** 2  # faded right out by the end: no click where it stops
    return x / (np.abs(x).max() or 1) * np.exp(-t / decay_s) * np.minimum(1, t / attack_s) * tail


def grains(rng, secs: float, per_s: float, lo: float, hi: float, decay_s: float = 0.04) -> np.ndarray:
    """Crackle: many tiny clicks (grit, dry stems, leaves) thinning out over `secs`."""
    n = int(secs * SR)
    out = np.zeros(n + int(0.01 * SR))
    count = rng.poisson(per_s * secs)
    for at in rng.exponential(decay_s, count):
        if at >= secs:
            continue
        g = burst(rng, rng.uniform(0.0008, 0.003), lo, hi, rng.uniform(0.0004, 0.0015), attack_s=0.0002)
        i = int(at * SR)
        out[i:i + g.size] += g * rng.uniform(0.2, 1.0)
    return out[:n]


def knock(f: float, decay_s: float, secs: float = 0.25) -> np.ndarray:
    """A struck thing ringing briefly at `f` Hz (a plank, a stone)."""
    t = np.arange(int(secs * SR)) / SR
    return np.sin(2 * np.pi * f * t) * np.exp(-t / decay_s) * np.minimum(1, t / 0.001)


def thud(rng, decay_s: float = 0.03) -> np.ndarray:
    """The low, dull weight of a foot coming down."""
    return burst(rng, 0.15, 40, 220, decay_s, attack_s=0.004)


def _mix(*parts) -> np.ndarray:
    n = max(p.size for p, _ in parts)
    out = np.zeros(n)
    for p, gain in parts:
        out[:p.size] += p * gain
    return out


def footsteps(contact, seed: int) -> np.ndarray:
    """STEPS_PER_FILE steps, each a heel and a toe made by `contact(rng, how hard)`, in their slots."""
    rng = np.random.default_rng(seed)
    slot = int(STEP_SLOT_S * SR)
    out = np.zeros(slot * STEPS_PER_FILE)
    for k in range(STEPS_PER_FILE):
        heel = contact(rng, rng.uniform(0.85, 1.0))
        toe = contact(rng, rng.uniform(0.4, 0.6))
        step = _mix((heel, 1.0), (np.concatenate([np.zeros(int(rng.uniform(*HEEL_TOE_S) * SR)), toe]), 1.0))
        step = step[:slot - int(0.005 * SR)]
        fade = min(step.size, int(0.02 * SR))
        step[-fade:] *= np.linspace(1, 0, fade)
        out[k * slot + int(0.003 * SR):k * slot + int(0.003 * SR) + step.size] += step
    return out


def step_grass(seed: int = 61, secs: float | None = None) -> np.ndarray:
    """Grass: a soft swish of stems and a muffled thud."""
    def contact(rng, hard):
        return _mix((thud(rng, 0.025), 0.5 * hard), (burst(rng, 0.25, 1200, 6000, 0.05, 0.01), 0.35 * hard),
                    (grains(rng, 0.2, 500, 2000, 8000, 0.05), 0.25 * hard))
    return footsteps(contact, seed)


def step_dirt(seed: int = 62, secs: float | None = None) -> np.ndarray:
    """A dirt road: a firm thud and the crunch of grit underfoot."""
    def contact(rng, hard):
        return _mix((thud(rng, 0.03), 0.8 * hard), (grains(rng, 0.18, 1400, 900, 5000, 0.035), 0.6 * hard),
                    (burst(rng, 0.12, 400, 2500, 0.02), 0.25 * hard))
    return footsteps(contact, seed)


def step_stone(seed: int = 63, secs: float | None = None) -> np.ndarray:
    """Cobbles and stepping stones: a hard click with a short stony ring and a little grit."""
    def contact(rng, hard):
        click = burst(rng, 0.05, 1200, 6000, 0.004, attack_s=0.0003)
        ring = knock(rng.uniform(380, 700), 0.012) + 0.5 * knock(rng.uniform(1500, 2600), 0.006)
        return _mix((click, 0.7 * hard), (ring, 0.35 * hard), (thud(rng, 0.015), 0.35 * hard),
                    (grains(rng, 0.08, 400, 2000, 7000, 0.02), 0.2 * hard))
    return footsteps(lambda rng, hard: reverb(rng, np.pad(contact(rng, hard), (0, int(0.2 * SR))), 0.12, 0.12), seed)


def step_leaves(seed: int = 64, secs: float | None = None) -> np.ndarray:
    """The woods floor: dry leaves crackling, now and then a twig snapping, over soft ground."""
    def contact(rng, hard):
        parts = [(thud(rng, 0.03), 0.45 * hard), (grains(rng, 0.3, 900, 1500, 9000, 0.08), 0.55 * hard),
                 (burst(rng, 0.3, 800, 5000, 0.07, 0.01), 0.2 * hard)]
        if rng.random() < 0.2 * hard:
            parts.append((np.pad(burst(rng, 0.03, 1500, 7000, 0.003, 0.0002), (int(rng.uniform(0.01, 0.06) * SR), 0)),
                          0.6))
        return _mix(*parts)
    return footsteps(contact, seed)


def step_wood(seed: int = 65, secs: float | None = None) -> np.ndarray:
    """Planks (a jetty, a bridge): a hollow knock over the boards' low ring."""
    def contact(rng, hard):
        body = knock(rng.uniform(110, 170), 0.05) + 0.6 * knock(rng.uniform(240, 330), 0.035) \
            + 0.3 * knock(rng.uniform(600, 900), 0.015)
        return _mix((body, 0.6 * hard), (burst(rng, 0.04, 1500, 6000, 0.004, 0.0003), 0.35 * hard),
                    (thud(rng, 0.02), 0.4 * hard))
    return footsteps(contact, seed)


def _bubbles(rng, secs: float, per_s: float, lo: float, hi: float) -> np.ndarray:
    n = int(secs * SR)
    out = np.zeros(n + int(0.06 * SR))
    for at in rng.exponential(secs / 3, rng.poisson(per_s * secs)):
        if at >= secs:
            continue
        f0 = np.exp(rng.uniform(np.log(lo), np.log(hi)))
        d = rng.uniform(0.01, 0.04)
        t = np.arange(int(d * SR)) / SR
        blip = np.sin(2 * np.pi * np.cumsum(f0 * (1 + rng.uniform(0.5, 1.5) * t / d)) / SR) * np.exp(-t / (d / 3))
        i = int(at * SR)
        out[i:i + blip.size] += blip * rng.uniform(0.2, 1.0)
    return out[:n]


def step_splash(seed: int = 66, secs: float | None = None) -> np.ndarray:
    """Shallow water (a ford, the edge of a lake): a splash with a spray of bubbles."""
    def contact(rng, hard):
        return _mix((burst(rng, 0.3, 500, 5000, 0.06, 0.004), 0.6 * hard), (_bubbles(rng, 0.25, 160, 500, 2400), 0.45 * hard),
                    (thud(rng, 0.03), 0.3 * hard))
    return footsteps(contact, seed)


def step_wade(seed: int = 67, secs: float | None = None) -> np.ndarray:
    """Wading deeper: a slow, heavy slosh as the leg pushes through the water."""
    def contact(rng, hard):
        return _mix((burst(rng, 0.5, 200, 1400, 0.14, 0.05), 0.7 * hard), (_bubbles(rng, 0.45, 70, 300, 1300), 0.4 * hard),
                    (burst(rng, 0.35, 1500, 5000, 0.07, 0.03), 0.15 * hard))
    return footsteps(contact, seed)


def step_wet(seed: int = 68, secs: float | None = None) -> np.ndarray:
    """Wet ground, laid quietly over the dry step after rain: a soft squelch and the patter of a few drops."""
    def contact(rng, hard):
        return _mix((burst(rng, 0.2, 250, 1800, 0.035, 0.006), 0.6 * hard), (_bubbles(rng, 0.15, 90, 900, 3200), 0.3 * hard),
                    (grains(rng, 0.12, 300, 3000, 9000, 0.04), 0.25 * hard))
    return footsteps(contact, seed)


def plop(seed: int = 111) -> np.ndarray:
    """A float landing on still water (fishing.gd; one-shot): a small, round, rising plop and a splash."""
    rng = np.random.default_rng(seed)
    m = int(0.12 * SR)
    t = np.arange(m) / SR
    bubble = np.sin(2 * np.pi * np.cumsum(420 * (1 + 2.2 * t / 0.12)) / SR) * np.exp(-t / 0.03) * np.minimum(1, t / 0.002)
    return one_shot(rng, _mix((bubble, 0.8), (burst(rng, 0.15, 900, 6000, 0.03), 0.35)), 0.3, 0.15)


def reel(seed: int = 113) -> np.ndarray:
    """A fishing reel wound in (fishing.gd; one-shot): the ratchet's quick ticking, slowing as it stops."""
    rng = np.random.default_rng(seed)
    out = np.zeros(int(1.3 * SR))
    at = 0.0
    while at < 1.15:
        click = burst(rng, 0.008, 2500, 9000, 0.0015) + 0.4 * burst(rng, 0.008, 600, 1500, 0.002)
        place(out, click * rng.uniform(0.6, 1.0), int(at * SR))
        at += 0.028 + 0.05 * (at / 1.15) ** 3  # winding steadily, then easing off
    return one_shot(rng, out, 0.15, 0.1)


STEP_SOUNDS = {"step_grass": step_grass, "step_dirt": step_dirt, "step_stone": step_stone,
               "step_leaves": step_leaves, "step_wood": step_wood, "step_splash": step_splash, "step_wade": step_wade,
               "step_wet": step_wet}
CALLS = {"owl": owl, "geese": geese, "redwing": redwing, "bell": bell, "anvil": anvil, "thunder_near": thunder_near, "thunder_far": thunder_far,
         "plop": plop, "reel": reel}  # synthesized one-shots, played now and then (the rest loop)
SYNTH = {"brook": brook, "wind": wind, "birds_woods": birds_woods, "birds_fields": birds_fields,
         "dawn_chorus": dawn_chorus, "crickets": crickets, "rain": rain, "rain_roof": rain_roof,
         "rain_leaves": rain_leaves, "drips": drips, "fountain": fountain, "bees": bees, "burner": burner, "wisp": wisp,
         **CALLS, **STEP_SOUNDS}
FILE_ONLY = {"sheep": "a sheep's bleat (played now and then near sheep)",
             "cow": "a cow's moo (played now and then near cows)",
             "market": "a market's murmur of voices and clatter, looping (by day, at market stalls)",
             "tavern": "voices and laughter inside a tavern, looping (in the evening, at a tavern)",
             "dog": "a dog barking a few times (now and then, at a farmhouse)",
             "rooster": "a rooster crowing (at dawn, at a farmhouse)",
             "carols": "carol singers, looping (winter evenings, round the lamp at Clock Cross)"}


# -- writing -------------------------------------------------------------------------------------------------

def write_wav(path: Path, x: np.ndarray, peak: float = 0.89) -> None:
    """16-bit mono WAV, scaled so its loudest sample is at `peak`."""
    x = x / (np.abs(x).max() or 1) * peak
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


def supplied_files(sound_id: str, supplied: Path = SUPPLIED) -> list[Path]:
    """Your recordings of `sound_id`: <id>.ogg / .wav and any numbered takes <id>_N.ogg / .wav, in order
    (the plain one first, then by number)."""
    found = []
    if supplied.is_dir():
        for f in supplied.iterdir():
            if not f.is_file() or f.suffix.lower() not in EXTS:
                continue
            stem = f.stem
            if stem == sound_id:
                found.append((-1, f.name, f))
            elif stem.startswith(sound_id + "_") and stem[len(sound_id) + 1:].isdigit():
                found.append((int(stem[len(sound_id) + 1:]), f.name, f))
    return [f for *_, f in sorted(found)]


def _outputs(dest: Path, sound_id: str) -> list[Path]:
    """What a build wrote for `sound_id` in `dest`: <id>.ext and <id>_N.ext."""
    return [f for f in dest.iterdir() if f.suffix.lower() in EXTS
            and (f.stem == sound_id or (f.stem.startswith(sound_id + "_") and f.stem[len(sound_id) + 1:].isdigit()))]


def _code_hash() -> str:
    return hashlib.sha1(Path(__file__).read_bytes()).hexdigest()[:12]


def build(dest: Path = DEST, supplied: Path = SUPPLIED, force: bool = False) -> list[tuple[str, str]]:
    """Bring godot/sounds/ up to date. Returns (id, where it came from) for every sound: "your file NAME",
    "synthesized" or "missing (supply sounds/ID.ogg)". Only what changed is written."""
    dest.mkdir(parents=True, exist_ok=True)
    (dest / ".gdignore").write_text("", "utf-8")  # the world reads these files directly; no import
    stamp_file = dest / STAMP
    old = {} if force or not stamp_file.exists() else json.loads(stamp_file.read_text("utf-8"))
    new, report = {}, []
    for sid in [*SYNTH, *FILE_ONLY]:
        srcs = supplied_files(sid, supplied)
        if srcs:
            outs = ([dest / f"{sid}{srcs[0].suffix.lower()}"] if len(srcs) == 1
                    else [dest / f"{sid}_{i}{f.suffix.lower()}" for i, f in enumerate(srcs, 1)])
            key = "file:" + hashlib.sha1(b"".join(f.name.encode() + f.read_bytes() for f in srcs)).hexdigest()[:12]
            where = f"your file {srcs[0].name}" if len(srcs) == 1 else f"your {len(srcs)} takes {srcs[0].name}, ..."
        elif sid in SYNTH:
            key, outs, where = "synth:" + _code_hash(), [dest / f"{sid}.wav"], "synthesized"
        else:
            outs, key = [], None
        for f in _outputs(dest, sid):  # files left from before (another format, more takes)
            if f not in outs:
                f.unlink()
        if key is None:
            report.append((sid, f"missing (supply sounds/{sid}.ogg)"))
            continue
        if old.get(sid) != key or not all(f.exists() for f in outs):
            if srcs:
                for src, out in zip(srcs, outs):
                    shutil.copyfile(src, out)
            else:
                write_wav(outs[0], SYNTH[sid]())
            where += " (written)"
        new[sid] = key
        report.append((sid, where))
    stamp_file.write_text(json.dumps(new, indent=2), "utf-8", newline="\n")
    return report

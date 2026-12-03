#!/usr/bin/env python3
"""Synthesises every catalog sound into assets/audio/<id>.wav (44.1 kHz, 16-bit, mono)."""
import math
import os
import random
import struct
import wave

RATE = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
PEAK_LIMIT_DB = -2.0


def db_to_lin(db):
    return 10.0 ** (db / 20.0)


def rms(samples):
    return math.sqrt(sum(s * s for s in samples) / len(samples))


def normalise(samples, target_rms_db):
    gain = db_to_lin(target_rms_db) / rms(samples)
    out = [s * gain for s in samples]
    peak = max(abs(s) for s in out)
    limit = db_to_lin(PEAK_LIMIT_DB)
    if peak > limit:
        raise ValueError("peak %.2f dBFS exceeds the limit at rms %.1f dB" % (20 * math.log10(peak), target_rms_db))
    return out


def one_pole_lowpass(samples, cutoff):
    a = 1.0 - math.exp(-2.0 * math.pi * cutoff / RATE)
    y = 0.0
    out = []
    for s in samples:
        y += a * (s - y)
        out.append(y)
    return out


def one_pole_highpass(samples, cutoff):
    low = one_pole_lowpass(samples, cutoff)
    return [s - l for s, l in zip(samples, low)]


def circular_lowpass(samples, cutoff):
    # Runs the filter over three copies and keeps the middle one so the loop seam is continuous.
    n = len(samples)
    return one_pole_lowpass(samples * 3, cutoff)[n:2 * n]


def engine_loop():
    length = int(2.0 * RATE)
    f0 = 92.0
    out = []
    for i in range(length):
        t = i / RATE
        phase = (f0 * t) % 1.0
        saw = 2.0 * phase - 1.0
        sine = math.sin(2.0 * math.pi * 2.0 * f0 * t)
        wobble = 1.0 + 0.10 * math.sin(2.0 * math.pi * 6.0 * t)
        out.append((0.6 * saw + 0.4 * sine) * wobble)
    return normalise(circular_lowpass(out, 700.0), -24.0)


def smoke_loop():
    rng = random.Random(11)
    length = int(1.5 * RATE)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(length)]
    soft = circular_lowpass(noise, 2500.0)
    soft = [a - b for a, b in zip(soft, circular_lowpass(soft, 200.0))]
    soft = circular_lowpass(soft, 2500.0)
    return normalise(soft, -30.0)


def chime():
    length = int(0.8 * RATE)
    out = []
    for i in range(length):
        t = i / RATE
        env = math.exp(-t / 0.2) * min(1.0, t / 0.004)
        tone = math.sin(2.0 * math.pi * 784.0 * t) + 0.8 * math.sin(2.0 * math.pi * 1175.0 * t)
        out.append(tone * env)
    fade = int(0.05 * RATE)
    for i in range(fade):
        out[length - 1 - i] *= i / fade
    return normalise(out, -20.0)


def claps(rng, length, density_at):
    buf = [0.0] * length
    clap_len = int(0.025 * RATE)
    for i in range(length):
        if rng.random() < density_at(i / length) / RATE:
            for k in range(clap_len):
                if i + k < length:
                    buf[i + k] += rng.uniform(-1.0, 1.0) * math.exp(-k / (0.006 * RATE))
    return buf


def fade_edges(samples, seconds):
    n = int(seconds * RATE)
    out = list(samples)
    for i in range(min(n, len(out))):
        gain = i / n
        out[i] *= gain
        out[-1 - i] *= gain
    return out


def cheer():
    rng = random.Random(21)
    length = int(2.5 * RATE)
    clap_track = claps(rng, length, lambda p: 20.0 + 100.0 * p)
    crowd = one_pole_lowpass([rng.uniform(-1.0, 1.0) for _ in range(length)], 1800.0)
    crowd = one_pole_highpass(crowd, 250.0)
    mix = []
    for i in range(length):
        p = i / length
        swell = math.sin(math.pi * min(1.0, p * 1.2)) ** 2
        mix.append(clap_track[i] * 0.5 + crowd[i] * 4.0 * swell)
    return normalise(fade_edges(mix, 0.05), -18.0)


def applause_light():
    rng = random.Random(31)
    length = int(1.5 * RATE)
    return normalise(fade_edges(claps(rng, length, lambda p: 12.0), 0.03), -24.0)


def murmur():
    rng = random.Random(41)
    length = int(1.5 * RATE)
    noise = [rng.uniform(-1.0, 1.0) for _ in range(length)]
    band = one_pole_highpass(one_pole_lowpass(noise, 600.0), 120.0)
    out = [s * (1.0 + 0.5 * math.sin(2.0 * math.pi * 3.0 * i / RATE)) for i, s in enumerate(band)]
    return normalise(fade_edges(out, 0.1), -28.0)


def ui_click():
    length = int(0.05 * RATE)
    out = []
    for i in range(length):
        t = i / RATE
        env = math.sin(math.pi * i / length)
        out.append(math.sin(2.0 * math.pi * 1200.0 * t) * env)
    return normalise(out, -22.0)


SOUNDS = {
    "sfx_engine_loop": engine_loop,
    "sfx_smoke_loop": smoke_loop,
    "sfx_reveal_chime": chime,
    "sfx_cheer": cheer,
    "sfx_applause_light": applause_light,
    "sfx_murmur": murmur,
    "sfx_ui_click": ui_click,
}


def write_wav(path, samples):
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(round(max(-1.0, min(1.0, s)) * 32767))) for s in samples))


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, make in SOUNDS.items():
        samples = make()
        write_wav(os.path.join(OUT_DIR, name + ".wav"), samples)
        print("%s: %d samples, rms %.1f dB" % (name, len(samples), 20 * math.log10(rms(samples))))


if __name__ == "__main__":
    main()

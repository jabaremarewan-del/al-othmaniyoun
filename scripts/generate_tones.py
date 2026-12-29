#!/usr/bin/env python3
"""Generate 6 distinct, musical custom notification tones (.wav) for Al-Othmaniyoun."""
import math
import os
import struct
import wave

SAMPLE_RATE = 44100
RAW_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "android",
    "app",
    "src",
    "main",
    "res",
    "raw",
)


def write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(RAW_DIR, exist_ok=True)
    path = os.path.join(RAW_DIR, filename)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.88 / peak if peak > 0 else 1.0
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            val = max(-1.0, min(1.0, s * scale))
            frames.extend(struct.pack("<h", int(val * 32767)))
        wf.writeframes(bytes(frames))
    print(f"Generated {filename} ({len(samples) / SAMPLE_RATE:.2f}s, {os.path.getsize(path)} bytes)")


def tone_note(freq: float, duration: float, decay: float = 4.5, harmonics=None, attack: float = 0.008) -> list[float]:
    if harmonics is None:
        harmonics = [(1.0, 1.0), (2.0, 0.35), (3.0, 0.12)]
    n = int(SAMPLE_RATE * duration)
    out = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.exp(-decay * t)
        if t < attack:
            env *= t / attack
        val = 0.0
        for mult, amp in harmonics:
            val += amp * math.sin(2.0 * math.pi * freq * mult * t)
        out.append(val * env)
    return out


def mix(tracks: list[tuple[float, list[float]]], tail: float = 0.15) -> list[float]:
    total = max(int(offset * SAMPLE_RATE) + len(data) for offset, data in tracks)
    total += int(tail * SAMPLE_RATE)
    buf = [0.0] * total
    for offset, data in tracks:
        start = int(offset * SAMPLE_RATE)
        for i, v in enumerate(data):
            buf[start + i] += v
    return buf


def main() -> None:
    # 1. Ottoman Chime (Hijaz-inspired motif: D5 - Eb5 - F#5 - A5)
    ottoman = mix([
        (0.00, tone_note(587.33, 0.45, decay=5.0, harmonics=[(1, 1.0), (2, 0.3), (3, 0.18)])),
        (0.11, tone_note(622.25, 0.45, decay=5.0, harmonics=[(1, 1.0), (2, 0.3), (3, 0.18)])),
        (0.22, tone_note(739.99, 0.50, decay=4.5, harmonics=[(1, 1.0), (2, 0.35), (3, 0.15)])),
        (0.35, tone_note(880.00, 0.85, decay=3.2, harmonics=[(1, 1.0), (2, 0.4), (3, 0.15), (4, 0.06)])),
    ])
    write_wav("tone_ottoman_chime.wav", ottoman)

    # 2. Crescent Bell (bright metallic twin chime)
    bell = mix([
        (0.00, tone_note(1046.5, 0.65, decay=4.2, harmonics=[(1, 1.0), (2.76, 0.45), (5.4, 0.15)], attack=0.004)),
        (0.16, tone_note(1318.5, 0.90, decay=3.0, harmonics=[(1, 1.0), (2.76, 0.38), (4.07, 0.12)], attack=0.004)),
    ])
    write_wav("tone_crescent_bell.wav", bell)

    # 3. Classic Ping (crisp double message ping)
    ping = mix([
        (0.00, tone_note(783.99, 0.24, decay=11.0, harmonics=[(1, 1.0), (2, 0.25)], attack=0.005)),
        (0.13, tone_note(1046.50, 0.42, decay=6.5, harmonics=[(1, 1.0), (2, 0.2)], attack=0.005)),
    ])
    write_wav("tone_classic_ping.wav", ping)

    # 4. Warm Oud (plucked resonant fifth + octave)
    oud_harm = [(1, 1.0), (2, 0.65), (3, 0.35), (4, 0.18), (5, 0.08)]
    oud = mix([
        (0.00, tone_note(293.66, 0.70, decay=3.6, harmonics=oud_harm, attack=0.003)),
        (0.15, tone_note(440.00, 0.75, decay=3.4, harmonics=oud_harm, attack=0.003)),
        (0.32, tone_note(587.33, 0.90, decay=2.8, harmonics=oud_harm, attack=0.003)),
    ])
    write_wav("tone_warm_oud.wav", oud)

    # 5. Royal Alert (majestic ascending 3-note fanfare chime)
    royal = mix([
        (0.00, tone_note(523.25, 0.35, decay=4.5, harmonics=[(1, 1.0), (2, 0.45), (3, 0.22)])),
        (0.18, tone_note(659.25, 0.35, decay=4.5, harmonics=[(1, 1.0), (2, 0.45), (3, 0.22)])),
        (0.36, tone_note(1046.50, 0.85, decay=2.8, harmonics=[(1, 1.0), (2, 0.4), (3, 0.2), (4, 0.08)])),
    ])
    write_wav("tone_royal_alert.wav", royal)

    # 6. Gentle Drop (soft ascending pitch water-drop)
    drop_samples = []
    dur = 0.28
    n = int(SAMPLE_RATE * dur)
    for i in range(n):
        t = i / SAMPLE_RATE
        freq = 480.0 + 950.0 * (t / dur) ** 0.7
        env = math.sin(math.pi * min(1.0, t / 0.015) * 0.5) * math.exp(-10.0 * t)
        drop_samples.append(math.sin(2.0 * math.pi * freq * t) * env)
    drop2 = []
    for i in range(int(SAMPLE_RATE * 0.36)):
        t = i / SAMPLE_RATE
        freq = 640.0 + 1080.0 * (t / 0.36) ** 0.7
        env = math.sin(math.pi * min(1.0, t / 0.015) * 0.5) * math.exp(-8.5 * t)
        drop2.append(math.sin(2.0 * math.pi * freq * t) * env)
    write_wav("tone_gentle_drop.wav", mix([(0.0, drop_samples), (0.14, drop2)]))


if __name__ == "__main__":
    main()

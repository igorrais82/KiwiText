"""Генерация встроенных звуков напоминаний (WAV, без внешних ассетов)."""
from pathlib import Path
import math
import struct
import wave

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets" / "sounds"
OUT.mkdir(parents=True, exist_ok=True)
SR = 22050


def write(name: str, samples: list[float]):
    peak = max(1e-9, max(abs(x) for x in samples))
    scale = 0.86 / peak
    data = b"".join(
        struct.pack("<h", int(max(-1, min(1, x * scale)) * 32767)) for x in samples
    )
    with wave.open(str(OUT / name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data)
    print("saved", OUT / name, len(data) // 1024, "KB")


def tone(freq, seconds, amp=1.0, decay=4.0, attack=0.01):
    n = int(SR * seconds)
    out = []
    for i in range(n):
        t = i / SR
        env = min(1.0, t / attack) * math.exp(-decay * t)
        out.append(math.sin(2 * math.pi * freq * t) * env * amp)
    return out


def mix(length: float, parts: list[tuple[float, list[float]]]) -> list[float]:
    n = int(SR * length)
    out = [0.0] * n
    for start, samples in parts:
        offset = int(SR * start)
        for i, value in enumerate(samples):
            if offset + i < n:
                out[offset + i] += value
    # Мягкое затухание в конце.
    fade = int(SR * 0.18)
    for i in range(min(fade, n)):
        out[n - 1 - i] *= i / fade
    return out


def chime():
    notes = [523.25, 659.25, 783.99, 1046.5]
    parts = []
    for idx, f in enumerate(notes):
        parts.append((idx * 0.16, tone(f, 2.0, 0.55, 3.4)))
        parts.append((idx * 0.16, tone(f * 2, 1.4, 0.18, 5.0)))
    write("chime.wav", mix(2.7, parts))


def bell():
    parts = []
    for i, (ratio, amp) in enumerate([(1.0, 0.6), (2.01, 0.28), (3.02, 0.16), (4.08, 0.09)]):
        parts.append((0, tone(660 * ratio, 2.6, amp, 2.0 + i * 0.4, 0.003)))
    write("bell.wav", mix(2.8, parts))


def birds():
    parts = []
    for start, base in [(0.0, 2100), (0.45, 2600), (0.95, 1900), (1.5, 2400)]:
        n = int(SR * 0.28)
        samples = []
        for i in range(n):
            t = i / SR
            f = base + 900 * math.sin(math.pi * t / 0.28) + 120 * math.sin(2 * math.pi * 18 * t)
            env = math.sin(math.pi * t / 0.28) ** 1.5
            samples.append(math.sin(2 * math.pi * f * t) * env * 0.35)
        parts.append((start, samples))
    write("birds.wav", mix(2.3, parts))


def soft():
    parts = []
    for f in [261.63, 329.63, 392.0]:
        n = int(SR * 3.0)
        samples = []
        for i in range(n):
            t = i / SR
            env = min(1.0, t / 0.5) * math.exp(-0.8 * t)
            samples.append(math.sin(2 * math.pi * f * t) * env * 0.22)
        parts.append((0, samples))
    write("soft.wav", mix(3.2, parts))


if __name__ == "__main__":
    chime()
    bell()
    birds()
    soft()

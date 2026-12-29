"""Membuat dua file suara pendek orisinal untuk notifikasi absensi.

Output (16-bit mono WAV, masing-masing di bawah 1 detik):
- assets/sounds/scan_success.wav : nada naik (presensi berhasil)
- assets/sounds/scan_failure.wav : nada turun (presensi ditolak/gagal)

Jalankan dari root repo: python3 tool/generate_sounds.py
"""

import math
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050
OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def envelope(t: float, duration: float) -> float:
    """Serangan singkat dan peluruhan halus agar suara tidak berklik."""
    attack = 0.012
    release = 0.06
    if t < attack:
        return t / attack
    if t > duration - release:
        return max(0.0, (duration - t) / release)
    return 1.0


def render(notes, duration: float, volume: float = 0.55, buzz: float = 0.0):
    samples = []
    total = int(SAMPLE_RATE * duration)
    for i in range(total):
        t = i / SAMPLE_RATE
        value = 0.0
        for start, end, freq in notes:
            if start <= t < end:
                local_t = t - start
                local_dur = end - start
                phase = 2.0 * math.pi * freq * local_t
                tone = math.sin(phase)
                if buzz > 0.0:
                    tone += buzz * math.sin(3.0 * phase)
                value += tone * envelope(local_t, local_dur)
        value = max(-1.0, min(1.0, value * volume))
        samples.append(int(value * 32767))
    return samples


def write_wav(path: Path, samples):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(b"".join(struct.pack("<h", s) for s in samples))


def main():
    # Sukses: dua nada naik yang lembut (A5 -> E6), total ~0.42 detik.
    success = render(
        notes=[
            (0.00, 0.18, 880.0),
            (0.14, 0.42, 1318.51),
        ],
        duration=0.42,
    )
    # Gagal: dua nada turun dengan sedikit harmonik (F4 -> C4), ~0.34 detik.
    failure = render(
        notes=[
            (0.00, 0.17, 349.23),
            (0.15, 0.34, 261.63),
        ],
        duration=0.34,
        buzz=0.25,
    )

    write_wav(OUT_DIR / "scan_success.wav", success)
    write_wav(OUT_DIR / "scan_failure.wav", failure)
    print(f"Wrote {OUT_DIR / 'scan_success.wav'} ({len(success) / SAMPLE_RATE:.2f}s)")
    print(f"Wrote {OUT_DIR / 'scan_failure.wav'} ({len(failure) / SAMPLE_RATE:.2f}s)")


if __name__ == "__main__":
    main()

"""
Generator efek suara bebas hak cipta untuk Solvzie.fess Mobile.

Menghasilkan file WAV mono 44.1 kHz (16-bit PCM) ke `assets/sounds/`.
Semua file yang dihasilkan dapat diganti dengan file audio kustom milikmu
selama nama file di `assets/sounds/` tetap sama.

Hanya menggunakan pustaka standar Python (`wave`, `math`, `struct`, `os`).
"""

import math
import os
import struct
import wave

SAMPLE_RATE = 44100
MAX_AMP = 32767
OUTPUT_DIR = os.path.join(
    os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
    "assets",
    "sounds",
)


def _envelope(t: float, duration: float, attack: float = 0.004, decay_exp: float = 3.5) -> float:
    if duration <= 0:
        return 0.0
    att = min(1.0, t / max(attack, 1e-4)) if t < attack else 1.0
    rem = max(0.0, 1.0 - (t / duration))
    tail = min(1.0, (duration - t) / 0.006) if (duration - t) < 0.006 else 1.0
    return att * (rem ** decay_exp) * tail


def _sine_sample(freq: float, t: float) -> float:
    return math.sin(2.0 * math.pi * freq * t)


def _square_sample(freq: float, t: float) -> float:
    return 1.0 if math.sin(2.0 * math.pi * freq * t) >= 0.0 else -1.0


def _write_wav(filename: str, samples: list[float]) -> None:
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    path = os.path.join(OUTPUT_DIR, filename)
    with wave.open(path, "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.98, min(0.98, s))
            frames.extend(struct.pack("<h", int(clamped * MAX_AMP)))
        wf.writeframes(bytes(frames))


def _tone(
    duration: float,
    freq_start: float,
    freq_end: float | None = None,
    *,
    wave_type: str = "sine",
    volume: float = 0.65,
    attack: float = 0.003,
    decay_exp: float = 2.8,
) -> list[float]:
    n = int(SAMPLE_RATE * duration)
    out: list[float] = []
    f_end = freq_start if freq_end is None else freq_end
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = i / max(1, n - 1)
        freq = freq_start + (f_end - freq_start) * frac
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        raw = math.sin(phase) if wave_type == "sine" else (1.0 if math.sin(phase) >= 0.0 else -1.0)
        out.append(raw * _envelope(t, duration, attack=attack, decay_exp=decay_exp) * volume)
    return out


def _mix_into(base: list[float], part: list[float], offset_sec: float) -> None:
    start = int(offset_sec * SAMPLE_RATE)
    needed = start + len(part)
    if needed > len(base):
        base.extend([0.0] * (needed - len(base)))
    for i, val in enumerate(part):
        base[start + i] = max(-0.98, min(0.98, base[start + i] + val))


def build_tap() -> list[float]:
    # Klik tombol pendek ("tik")
    return _tone(0.045, 1180.0, 760.0, wave_type="sine", volume=0.55, attack=0.002, decay_exp=3.5)


def build_pop() -> list[float]:
    # Pop ringan saat tambah/hapus pemain
    return _tone(0.085, 360.0, 720.0, wave_type="sine", volume=0.65, attack=0.003, decay_exp=2.2)


def build_spin_tick() -> list[float]:
    # Satu klik roda tajam
    return _tone(0.032, 1450.0, 920.0, wave_type="square", volume=0.35, attack=0.001, decay_exp=4.0)


def build_spin_loop() -> list[float]:
    # Deretan klik roda yang melambat ±2.7 detik agar sinkron dengan animasi spin
    total = [0.0] * int(SAMPLE_RATE * 2.75)
    t = 0.02
    interval = 0.055
    step = 0
    while t < 2.55:
        pitch = 1520.0 - min(420.0, step * 14.0)
        tick = _tone(0.028, pitch, pitch * 0.68, wave_type="square", volume=0.32, attack=0.001, decay_exp=3.8)
        _mix_into(total, tick, t)
        t += interval
        interval *= 1.075
        step += 1
    return total


def build_spin_stop() -> list[float]:
    # Ding cerah saat roda berhenti
    out: list[float] = []
    _mix_into(out, _tone(0.38, 987.77, wave_type="sine", volume=0.6, decay_exp=2.6), 0.0)
    _mix_into(out, _tone(0.42, 1318.51, wave_type="sine", volume=0.55, decay_exp=2.4), 0.06)
    return out


def build_card_flip() -> list[float]:
    # Whoosh lembut saat kartu Truth/Dare dibuka
    n = int(SAMPLE_RATE * 0.16)
    out: list[float] = []
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        frac = i / max(1, n - 1)
        freq = 320.0 + 980.0 * (frac ** 1.3)
        phase += 2.0 * math.pi * freq / SAMPLE_RATE
        env = math.sin(math.pi * frac) * 0.55
        out.append(math.sin(phase) * env)
    return out


def build_game_over() -> list[float]:
    # Fanfare pendek naik ±1,5 detik
    notes = [
        (0.00, 523.25, 0.24),
        (0.16, 659.25, 0.24),
        (0.32, 783.99, 0.26),
        (0.52, 1046.50, 0.88),
    ]
    out: list[float] = []
    for offset, freq, dur in notes:
        _mix_into(out, _tone(dur, freq, wave_type="sine", volume=0.58, decay_exp=2.0), offset)
        _mix_into(out, _tone(dur, freq * 0.5, wave_type="sine", volume=0.25, decay_exp=2.2), offset)
    return out


def build_countdown_beep() -> list[float]:
    # Bip pendek untuk 3, 2, 1
    return _tone(0.15, 660.0, wave_type="sine", volume=0.65, attack=0.005, decay_exp=2.0)


def build_countdown_go() -> list[float]:
    # Bip lebih tinggi & panjang untuk MULAI!
    out: list[float] = []
    _mix_into(out, _tone(0.36, 1046.5, wave_type="sine", volume=0.68, attack=0.005, decay_exp=1.8), 0.0)
    _mix_into(out, _tone(0.34, 1318.5, wave_type="sine", volume=0.35, attack=0.01, decay_exp=2.0), 0.03)
    return out


def build_correct() -> list[float]:
    # Dua nada naik ceria
    out: list[float] = []
    _mix_into(out, _tone(0.14, 783.99, wave_type="sine", volume=0.62, decay_exp=2.4), 0.0)
    _mix_into(out, _tone(0.26, 1046.50, wave_type="sine", volume=0.65, decay_exp=2.1), 0.09)
    return out


def build_skip() -> list[float]:
    # Nada turun pendek
    return _tone(0.18, 520.0, 290.0, wave_type="sine", volume=0.55, attack=0.004, decay_exp=2.3)


def build_tick() -> list[float]:
    # Detak jam 10 detik terakhir
    return _tone(0.055, 920.0, 620.0, wave_type="square", volume=0.34, attack=0.001, decay_exp=3.8)


def build_tick_fast() -> list[float]:
    # Detak lebih cepat & tinggi untuk 5 detik terakhir
    return _tone(0.048, 1280.0, 860.0, wave_type="square", volume=0.38, attack=0.001, decay_exp=3.8)


def build_time_up() -> list[float]:
    # Buzzer / gong ±1 detik
    out: list[float] = []
    _mix_into(out, _tone(0.95, 220.0, 175.0, wave_type="square", volume=0.32, attack=0.01, decay_exp=1.6), 0.0)
    _mix_into(out, _tone(0.95, 330.0, 260.0, wave_type="sine", volume=0.45, attack=0.01, decay_exp=1.8), 0.0)
    return out


def build_score() -> list[float]:
    # Fanfare layar skor
    notes = [
        (0.00, 587.33, 0.22),
        (0.14, 783.99, 0.22),
        (0.28, 987.77, 0.24),
        (0.42, 1174.66, 0.55),
    ]
    out: list[float] = []
    for offset, freq, dur in notes:
        _mix_into(out, _tone(dur, freq, wave_type="sine", volume=0.60, decay_exp=2.1), offset)
    return out


GENERATORS = {
    "tap.wav": build_tap,
    "pop.wav": build_pop,
    "spin_tick.wav": build_spin_tick,
    "spin_loop.wav": build_spin_loop,
    "spin_stop.wav": build_spin_stop,
    "card_flip.wav": build_card_flip,
    "game_over.wav": build_game_over,
    "countdown_beep.wav": build_countdown_beep,
    "countdown_go.wav": build_countdown_go,
    "correct.wav": build_correct,
    "skip.wav": build_skip,
    "tick.wav": build_tick,
    "tick_fast.wav": build_tick_fast,
    "time_up.wav": build_time_up,
    "score.wav": build_score,
}


def main() -> None:
    for filename, fn in GENERATORS.items():
        _write_wav(filename, fn())
        print(f"Generated {filename}")


if __name__ == "__main__":
    main()

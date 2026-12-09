#!/usr/bin/env python3
"""通知音 (resources/sounds/*.wav) を生成する。

標準ライブラリだけで正弦波を合成しているので、出力は毎回同じになる。
音を作り直したときは、このスクリプトを実行して WAV ファイルもコミットする。

    python3 tools/gen_sounds.py

生成される音はこのリポジトリの一部として MIT License で配布する。
"""

import math
import struct
import wave
from pathlib import Path

RATE = 44100
OUT_DIR = Path(__file__).resolve().parent.parent / "resources" / "sounds"


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def mix_into(buf, start, samples):
    """buf の start 秒の位置から samples を足し込む (足りなければ伸ばす)。"""
    offset = int(RATE * start)
    end = offset + len(samples)
    if end > len(buf):
        buf.extend([0.0] * (end - len(buf)))
    for i, s in enumerate(samples):
        buf[offset + i] += s


def bell(freq, seconds, decay):
    """柔らかい鐘のような音。倍音を少し混ぜて指数的に減衰させる。"""
    n = int(RATE * seconds)
    attack = int(RATE * 0.005)
    out = []
    for i in range(n):
        t = i / RATE
        v = (math.sin(2 * math.pi * freq * t)
             + 0.25 * math.sin(2 * math.pi * freq * 2 * t)
             + 0.08 * math.sin(2 * math.pi * freq * 3 * t))
        env = math.exp(-t / decay)
        if i < attack:
            env *= i / attack
        out.append(v * env)
    return out


def beep(freq, seconds):
    """はっきりした電子音。奇数倍音を混ぜた矩形波寄りの音色。"""
    n = int(RATE * seconds)
    ramp = int(RATE * 0.008)
    out = []
    for i in range(n):
        t = i / RATE
        v = (math.sin(2 * math.pi * freq * t)
             + math.sin(2 * math.pi * freq * 3 * t) / 3
             + math.sin(2 * math.pi * freq * 5 * t) / 6)
        env = 1.0
        if i < ramp:
            env = i / ramp
        elif i > n - ramp:
            env = (n - i) / ramp
        out.append(v * env)
    return out


def normalize(buf, peak_db):
    peak = max(abs(s) for s in buf) or 1.0
    gain = 10 ** (peak_db / 20) / peak
    return [s * gain for s in buf]


def write_wav(path, buf):
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(
            struct.pack("<h", max(-32767, min(32767, round(s * 32767)))) for s in buf))


def normal_sound():
    # 「ポン・ピン」と上がる 2 音のチャイム
    buf = silence(1.4)
    mix_into(buf, 0.00, bell(880.00, 1.0, 0.30))   # A5
    mix_into(buf, 0.16, bell(1318.51, 1.2, 0.35))  # E6
    return normalize(buf, -6.0)


def emergency_sound():
    # 高低 2 音を交互に 4 回鳴らす組を 3 回繰り返す警報音
    buf = []
    t = 0.0
    for _ in range(3):
        for k in range(4):
            mix_into(buf, t, beep(1320.0 if k % 2 == 0 else 990.0, 0.11))
            t += 0.12
        t += 0.22
    buf.extend(silence(0.1))
    return normalize(buf, -3.0)


def main():
    write_wav(OUT_DIR / "normal.wav", normal_sound())
    write_wav(OUT_DIR / "emergency.wav", emergency_sound())
    for name in ("normal.wav", "emergency.wav"):
        path = OUT_DIR / name
        print(f"{path.relative_to(OUT_DIR.parent.parent)}: {path.stat().st_size} bytes")


if __name__ == "__main__":
    main()

"""절·목탁 합성 + 자연 새소리 배경 믹스 트랙(sleep_temple.ogg) 생성.

목탁: 180Hz fundamental + 2/3차 배음 + 짧은 click + 80ms 지수감쇠.
간격: 1.1s ± 0.2s 지터(인간 연주 자연스러움), 60초 분량 ~50타.
배경: focus_birds.ogg 중간 60초 chunk를 30% 볼륨으로 깔아 절 주변 숲 표현.
   → 파생 라이선스는 birds의 CC BY-SA 4.0 상속(credits에 명시).
"""
from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import imageio_ffmpeg
import numpy as np
import soundfile as sf

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100
DUR_SEC = 60.0
XFADE_SEC = 2.0
TARGET_P95 = 0.35
PEAK_CEILING = 0.95

OUT_PATH = Path("assets/sounds/sleep_temple.ogg")
BIRDS_SRC = Path("assets/sounds/focus_birds.ogg")


def synth_strike(n: int, fundamental: float, decay_ms: float,
                 rng: np.random.Generator) -> np.ndarray:
    t = np.arange(n, dtype=np.float64) / SR
    env = np.exp(-t * 1000.0 / decay_ms)
    tone = (np.sin(2 * np.pi * fundamental * t)
            + 0.55 * np.sin(2 * np.pi * fundamental * 2 * t)
            + 0.30 * np.sin(2 * np.pi * fundamental * 3 * t))
    click_len = int(0.005 * SR)
    click = np.zeros(n)
    click[:click_len] = rng.standard_normal(click_len) * 1.4
    return env * (tone + click)


def load_birds_chunk(n_target: int) -> np.ndarray:
    with tempfile.TemporaryDirectory() as td:
        wav = Path(td) / "birds.wav"
        subprocess.run(
            [FFMPEG, "-y", "-i", str(BIRDS_SRC),
             "-ar", str(SR), "-ac", "1", "-c:a", "pcm_s16le", str(wav)],
            check=True, capture_output=True,
        )
        y, _ = sf.read(str(wav), always_2d=False)
    if len(y) >= n_target:
        start = (len(y) - n_target) // 2  # 중간 chunk
        return y[start:start + n_target].astype(np.float64)
    buf = np.zeros(n_target)
    buf[:len(y)] = y
    return buf


def main() -> None:
    n = int(DUR_SEC * SR)
    rng = np.random.default_rng(7)

    # 1) 배경 새소리 (저볼륨)
    birds = load_birds_chunk(n) * 0.28

    # 2) 목탁 타격 (1.1s±0.2s 간격, 60초 동안)
    strike_n = int(0.4 * SR)
    mokugyo = np.zeros(n)
    t_strike = 0.5
    while t_strike + 0.4 < DUR_SEC:
        idx = int(t_strike * SR)
        pitch_var = 1.0 + (rng.random() - 0.5) * 0.06  # ±3% pitch
        gain = 0.7 + 0.3 * rng.random()
        template = synth_strike(strike_n, 180.0 * pitch_var, 80.0, rng)
        end = min(idx + strike_n, n)
        mokugyo[idx:end] += template[:end - idx] * gain
        t_strike += 1.1 + (rng.random() - 0.5) * 0.4

    # 정규화 후 믹스
    mk_peak = float(np.max(np.abs(mokugyo)))
    if mk_peak > 0:
        mokugyo *= 0.55 / mk_peak
    mixed = birds + mokugyo

    # 3) head-blend 크로스페이드
    L = int(XFADE_SEC * SR)
    tf = np.linspace(0.0, np.pi / 2.0, L)
    sin_c = np.sin(tf) ** 2
    cos_c = np.cos(tf) ** 2
    head = mixed[:L]
    tail = mixed[n - L:]
    mid = mixed[L:n - L]
    blended = head * sin_c + tail * cos_c
    out = np.concatenate([blended, mid])

    # 4) 정규화 + soft-clip
    p95 = float(np.percentile(np.abs(out), 95.0))
    if p95 > 1e-9:
        out *= (TARGET_P95 / p95)
    out = PEAK_CEILING * np.tanh(out / PEAK_CEILING)

    # 5) 인코딩
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav_tmp = Path(td) / "tmp.wav"
        sf.write(str(wav_tmp), out.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav_tmp),
             "-c:a", "libvorbis", "-q:a", "5", str(OUT_PATH)],
            check=True, capture_output=True,
        )
    print(f"OK {OUT_PATH.name}  {out.shape[0]/SR:.2f}s  size={OUT_PATH.stat().st_size}")


if __name__ == "__main__":
    main()

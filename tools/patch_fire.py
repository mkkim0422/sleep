"""화롯불 트랙(sleep_fire.ogg)에 느린 LFO 진폭 변조 적용 — 균일한 타다닥
연속음 → "조용→큰 소리→조용" 자연스러운 호흡 변화로.

원본을 다시 받아 마스터링 + LFO + 재인코딩(생성 손실 누적 회피).

LFO: 29초 주기 cosine, 0.35..1.0 진폭 (≈9dB 다이내믹 스윙).
loop 58초 안에 2 사이클 → 사용자가 매 ~14.5초마다 quiet/loud 변화 체감.
"""
from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path
from urllib.request import Request, urlopen

import imageio_ffmpeg
import numpy as np
import soundfile as sf

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100
XFADE_SEC = 2.0
TARGET_P95 = 0.35
PEAK_CEILING = 0.95

# LFO 파라미터
LFO_PERIOD_SEC = 29.0
LFO_MIN = 0.35
LFO_MAX = 1.00

URL = "https://upload.wikimedia.org/wikipedia/commons/b/b1/Campfire_sound_ambience.ogg"
DEST = Path("assets/sounds/sleep_fire.ogg")


def main() -> None:
    req = Request(URL, headers={"User-Agent": "BlackoutSound/1.0"})
    with urlopen(req, timeout=60) as r:
        DEST.write_bytes(r.read())
    print(f"DOWN {DEST.name} {DEST.stat().st_size} B")

    with tempfile.TemporaryDirectory() as td:
        td_p = Path(td)
        wav_in, wav_out = td_p / "in.wav", td_p / "out.wav"
        subprocess.run(
            [FFMPEG, "-y", "-i", str(DEST), "-ar", str(SR),
             "-c:a", "pcm_s16le", str(wav_in)],
            check=True, capture_output=True,
        )
        y, _ = sf.read(str(wav_in), always_2d=False)
        n = y.shape[0]

        # 1) head-blend 크로스페이드(루프 시작=끝 연속)
        L = int(XFADE_SEC * SR)
        if n < 3 * L:
            L = max(1, n // 4)
        t_f = np.linspace(0.0, np.pi / 2.0, L, dtype=np.float64)
        sin_c = np.sin(t_f) ** 2
        cos_c = np.cos(t_f) ** 2
        head = y[:L].astype(np.float64)
        tail = y[n - L:].astype(np.float64)
        mid = y[L:n - L].astype(np.float64)
        if y.ndim == 1:
            blended = head * sin_c + tail * cos_c
            looped = np.concatenate([blended, mid])
        else:
            blended = head * sin_c[:, None] + tail * cos_c[:, None]
            looped = np.concatenate([blended, mid], axis=0)

        # 2) LFO 엔벨로프 (cosine, period=29s)
        n2 = looped.shape[0]
        t = np.arange(n2, dtype=np.float64) / SR
        env = LFO_MIN + (LFO_MAX - LFO_MIN) * (1 + np.cos(2 * np.pi * t / LFO_PERIOD_SEC)) / 2
        if looped.ndim == 1:
            modulated = looped * env
        else:
            modulated = looped * env[:, None]

        # 3) p95 정규화 + tanh soft-clip
        p95 = float(np.percentile(np.abs(modulated), 95.0))
        if p95 > 1e-9:
            modulated *= (TARGET_P95 / p95)
        modulated = PEAK_CEILING * np.tanh(modulated / PEAK_CEILING)

        sf.write(str(wav_out), modulated.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav_out),
             "-c:a", "libvorbis", "-q:a", "5", str(DEST)],
            check=True, capture_output=True,
        )
    final_size = DEST.stat().st_size
    secs = n2 / SR
    print(f"OK sleep_fire.ogg  {secs:.2f}s  LFO {LFO_PERIOD_SEC}s {LFO_MIN}..{LFO_MAX}  size={final_size}")


if __name__ == "__main__":
    main()

"""뇌파 동조 binaural beat 2종 합성 + 핑크노이즈 베드 + 무이음 루프.

- 꿀잠모드 (sleep_mcsq_deep) : 200Hz / 203Hz 좌우 (Δ 3Hz = delta-theta 경계)
- 집중력향상 (focus_mcsq_beta) : 200Hz / 214Hz 좌우 (Δ 14Hz = SMR / low-beta)

⚠️ binaural beat은 **헤드폰**(좌우 분리 재생) 사용 시에만 의도된 효과.
스피커 출력 시엔 단순 사인 음으로 들림. 효능은 의학적으로 확정되지 않음.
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
PINK_MIX = 0.55  # 0=순수 톤만, 1=핑크노이즈만


def pink_noise(n: int, seed: int) -> np.ndarray:
    """FFT 기반 1/f 진폭 셰이핑(벡터화, scipy 불요)."""
    rng = np.random.default_rng(seed)
    white = rng.standard_normal(n)
    fft = np.fft.rfft(white)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    shape = 1.0 / np.maximum(freqs, 1.0) ** 0.5  # pink = 1/sqrt(f) amplitude
    fft *= shape
    pink = np.fft.irfft(fft, n=n)
    peak = float(np.max(np.abs(pink)))
    return pink / peak if peak > 0 else pink


def binaural(carrier_hz: float, beat_hz: float, n: int) -> np.ndarray:
    """Stereo (n, 2). 좌=carrier, 우=carrier+beat."""
    t = np.arange(n, dtype=np.float64) / SR
    left = np.sin(2 * np.pi * carrier_hz * t)
    right = np.sin(2 * np.pi * (carrier_hz + beat_hz) * t)
    return np.stack([left, right], axis=-1)


def generate(name: str, carrier: float, beat: float) -> Path:
    n = int(DUR_SEC * SR)
    tone = binaural(carrier, beat, n) * 0.45        # subtle binaural amplitude
    pink = np.column_stack([
        pink_noise(n, seed=abs(hash(name + "L")) & 0xffffffff),
        pink_noise(n, seed=abs(hash(name + "R")) & 0xffffffff),
    ]) * 0.7
    mixed = tone * (1 - PINK_MIX) + pink * PINK_MIX

    # head-blend 크로스페이드
    L = int(XFADE_SEC * SR)
    t = np.linspace(0.0, np.pi / 2.0, L, dtype=np.float64)
    sin_c = np.sin(t) ** 2
    cos_c = np.cos(t) ** 2
    head = mixed[:L]
    tail = mixed[n - L:]
    mid = mixed[L:n - L]
    blended = head * sin_c[:, None] + tail * cos_c[:, None]
    out = np.concatenate([blended, mid], axis=0)

    p95 = float(np.percentile(np.abs(out), 95.0))
    if p95 > 1e-9:
        out *= (TARGET_P95 / p95)
    out = PEAK_CEILING * np.tanh(out / PEAK_CEILING)

    out_path = Path(f"assets/sounds/{name}.ogg")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav_tmp = Path(td) / "tmp.wav"
        sf.write(str(wav_tmp), out.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav_tmp),
             "-c:a", "libvorbis", "-q:a", "5", str(out_path)],
            check=True, capture_output=True,
        )
    return out_path


def update_credits() -> None:
    import json
    from datetime import date
    cred = Path("assets/licenses/credits.json")
    data = json.loads(cred.read_text(encoding="utf-8"))
    new_ids = {"sleep_mcsq_deep", "focus_mcsq_beta"}
    data["tracks"] = [t for t in data["tracks"] if t["id"] not in new_ids]
    today = str(date.today())
    data["tracks"].append({
        "id": "sleep_mcsq_deep",
        "name_ko": "꿀잠모드", "name_en": "Deep Sleep (Binaural)",
        "source_platform": "Synthesized (Blackout Sound)",
        "source_url": "", "source_page": "",
        "author": "Blackout Sound (200Hz/203Hz binaural + pink noise)",
        "license": "CC0 (procedural synthesis)",
        "downloaded_at": today,
    })
    data["tracks"].append({
        "id": "focus_mcsq_beta",
        "name_ko": "집중력향상", "name_en": "Focus Boost (Binaural)",
        "source_platform": "Synthesized (Blackout Sound)",
        "source_url": "", "source_page": "",
        "author": "Blackout Sound (200Hz/214Hz binaural + pink noise)",
        "license": "CC0 (procedural synthesis)",
        "downloaded_at": today,
    })
    data["generated_at"] = today
    cred.write_text(
        json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8",
    )


def main() -> None:
    p1 = generate("sleep_mcsq_deep", carrier=200.0, beat=3.0)
    print(f"OK {p1.name}  (200Hz/203Hz · delta-theta · 꿀잠)")
    p2 = generate("focus_mcsq_beta", carrier=200.0, beat=14.0)
    print(f"OK {p2.name}  (200Hz/214Hz · SMR/low-beta · 집중력)")
    update_credits()
    print("credits.json updated (+2 synthesized binaural)")


if __name__ == "__main__":
    main()

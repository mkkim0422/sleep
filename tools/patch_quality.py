"""품질 보강 패치:
  - sleep_eaves_drip: 인위적 수도꼭지 → 자연스러운 합성 물방울 (1.5~3s 간격, pitch-sweep + 거의 무음 룸톤)
  - sleep_temple: 130Hz 깊은 우디 목탁 (3ms 부드러운 contact, 클릭 제거) + 새소리 완전 제거 (룸톤만)
  - credits 갱신
"""
from __future__ import annotations

import json
import subprocess
import tempfile
from datetime import date
from pathlib import Path

import imageio_ffmpeg
import numpy as np
import soundfile as sf

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SR = 44100
DUR = 60.0
XFADE_SEC = 2.0
TARGET_P95 = 0.35
PEAK_CEILING = 0.95


def _crossfade_norm(y: np.ndarray) -> np.ndarray:
    n = y.shape[0]
    L = int(XFADE_SEC * SR)
    if n < 3 * L:
        L = max(1, n // 4)
    t = np.linspace(0.0, np.pi / 2.0, L)
    sin_c = np.sin(t) ** 2
    cos_c = np.cos(t) ** 2
    head, tail, mid = y[:L], y[n - L:], y[L:n - L]
    blended = head * sin_c + tail * cos_c
    out = np.concatenate([blended, mid])
    p95 = float(np.percentile(np.abs(out), 95.0))
    if p95 > 1e-9:
        out *= (TARGET_P95 / p95)
    return PEAK_CEILING * np.tanh(out / PEAK_CEILING)


def _encode(y: np.ndarray, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav = Path(td) / "tmp.wav"
        sf.write(str(wav), y.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav),
             "-c:a", "libvorbis", "-q:a", "5", str(path)],
            check=True, capture_output=True,
        )


def _lp_noise(n: int, rng: np.random.Generator, a: float = 0.03) -> np.ndarray:
    """1-pole LPF on white noise → 매우 부드러운 룸톤."""
    white = rng.standard_normal(n)
    p = 0.0
    out = np.zeros(n)
    for i in range(n):
        p += a * (white[i] - p)
        out[i] = p
    peak = float(np.max(np.abs(out)))
    return out / peak if peak > 0 else out


def synth_gentle_drops() -> np.ndarray:
    n = int(DUR * SR)
    rng = np.random.default_rng(31)
    y = _lp_noise(n, rng) * 0.04  # 매우 약한 룸톤

    # 드문드문 물방울 (1.5-3s 간격)
    t_pos = 1.0
    while t_pos < DUR - 1:
        f_start = 550 + rng.uniform(-100, 150)
        dur_ms = 80
        dur_n = int(dur_ms * SR / 1000)
        idx = int(t_pos * SR)
        if idx + dur_n >= n:
            break
        k_arr = np.arange(dur_n)
        # pitch sweep: f_start → f_start*0.5
        f = f_start * (1.0 - 0.5 * (k_arr / dur_n))
        phase = np.cumsum(2 * np.pi * f / SR)
        env = np.sin(np.pi * k_arr / dur_n)  # half-sine
        drop = 0.35 * env * np.sin(phase)
        y[idx:idx + dur_n] += drop
        # tiny splash tail
        tail_n = int(0.04 * SR)
        if idx + dur_n + tail_n < n:
            tail_env = np.exp(-np.arange(tail_n) / (tail_n * 0.4))
            splash = rng.standard_normal(tail_n) * 0.08 * tail_env
            y[idx + dur_n:idx + dur_n + tail_n] += splash
        t_pos += 1.5 + rng.uniform(0, 1.5)
    return _crossfade_norm(y)


def synth_mokugyo_strike(n_samples: int, fund: float,
                          rng: np.random.Generator) -> np.ndarray:
    """Deep woody knock — no harsh click. ≈130Hz, ~140ms decay, inharmonic partial."""
    t = np.arange(n_samples) / SR
    env = np.exp(-t * 1000.0 / 140.0)
    # body: fund + 슬쩍 디튠된 옥타브(나무 hollow 느낌, brassy 배음 없음)
    body = (np.sin(2 * np.pi * fund * t)
            + 0.30 * np.sin(2 * np.pi * fund * 1.95 * t))
    # 매우 짧은 contact(3ms), kick-drum 같은 click 아님
    contact_n = int(0.003 * SR)
    contact = np.zeros(n_samples)
    contact[:contact_n] = rng.standard_normal(contact_n) * 0.25
    contact_env = np.exp(-np.arange(n_samples) / (contact_n * 0.7))
    return env * body * 0.7 + contact * contact_env


def gen_temple() -> np.ndarray:
    n = int(DUR * SR)
    rng = np.random.default_rng(7)

    # 새소리 완전 제거 → 거의 무음 룸톤(절 안 정적)
    room = _lp_noise(n, rng) * 0.035

    # 1.5초 ± 0.15초 간격(명상 페이스)
    strike_n = int(0.5 * SR)
    mokugyo = np.zeros(n)
    t_strike = 1.0
    while t_strike + 0.5 < DUR:
        idx = int(t_strike * SR)
        pitch_var = 1.0 + (rng.random() - 0.5) * 0.05
        gain = 0.85 + 0.15 * rng.random()
        template = synth_mokugyo_strike(strike_n, 130.0 * pitch_var, rng)
        end = min(idx + strike_n, n)
        mokugyo[idx:end] += template[:end - idx] * gain
        t_strike += 1.5 + (rng.random() - 0.5) * 0.3

    peak = float(np.max(np.abs(mokugyo)))
    if peak > 0:
        mokugyo *= 0.6 / peak
    return _crossfade_norm(room + mokugyo)


def update_credits() -> None:
    p = Path("assets/licenses/credits.json")
    d = json.loads(p.read_text(encoding="utf-8"))
    today = str(date.today())
    for t in d["tracks"]:
        if t["id"] == "sleep_eaves_drip":
            t.update({
                "name_ko": "처마 빗물",
                "name_en": "Gentle Water Drops",
                "source_platform": "Synthesized (Blackout Sound)",
                "source_url": "", "source_page": "",
                "author": "Blackout Sound (pitch-sweep drops 1.5-3s + LP noise bed)",
                "license": "CC0 (procedural synthesis)",
                "downloaded_at": today,
            })
        elif t["id"] == "sleep_temple":
            t.update({
                "name_ko": "절 목탁",
                "name_en": "Temple Mokugyo",
                "source_platform": "Synthesized (Blackout Sound)",
                "source_url": "", "source_page": "",
                "author": "Blackout Sound (130Hz damped wood + 1.5s spacing + LP noise room tone)",
                "license": "CC0 (procedural synthesis)",
                "downloaded_at": today,
            })
    d["generated_at"] = today
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")


def main() -> None:
    _encode(synth_gentle_drops(), Path("assets/sounds/sleep_eaves_drip.ogg"))
    print("OK sleep_eaves_drip (gentle drops, synth)")
    _encode(gen_temple(), Path("assets/sounds/sleep_temple.ogg"))
    print("OK sleep_temple (deep mokugyo + silent room)")
    update_credits()
    print("credits updated")


if __name__ == "__main__":
    main()

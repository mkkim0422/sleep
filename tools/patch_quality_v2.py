"""목탁·키보드 재합성 — 실제 음향 모델 기반.

이전 실패 원인:
  - 목탁: 130Hz fundamental + 140ms decay → 깊은 둥둥(드럼/킥). 실제 목탁은
    400~1200Hz 우디 노이즈 + 30~60ms 감쇠의 짧은 "딱/탁".
  - 키보드: 800~1400Hz sine 0.6 amp → 비프음. 실제 메커니컬 키보드는 4~10kHz
    HF 노이즈 클릭 5~15ms + 약한 200Hz 바디 thunk + 가끔 up-stroke "clack".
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
    sin_c, cos_c = np.sin(t) ** 2, np.cos(t) ** 2
    blended = y[:L] * sin_c + y[n - L:] * cos_c
    out = np.concatenate([blended, y[L:n - L]])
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


def _bandpass_noise(n: int, center_hz: float, bw_hz: float,
                    rng: np.random.Generator) -> np.ndarray:
    """가우시안 band-pass FFT 셰이핑."""
    noise = rng.standard_normal(n)
    fft = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    fft *= np.exp(-((freqs - center_hz) / bw_hz) ** 2)
    out = np.fft.irfft(fft, n=n)
    peak = float(np.max(np.abs(out)))
    return out / peak if peak > 0 else out


def _hipass_noise(n: int, cutoff_hz: float,
                  rng: np.random.Generator) -> np.ndarray:
    """sigmoid high-pass FFT 셰이핑."""
    noise = rng.standard_normal(n)
    fft = np.fft.rfft(noise)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    fft *= 1.0 / (1.0 + np.exp(-(freqs - cutoff_hz) / (cutoff_hz * 0.2)))
    out = np.fft.irfft(fft, n=n)
    peak = float(np.max(np.abs(out)))
    return out / peak if peak > 0 else out


# ---------- 목탁: 짧은 우디 "딱" ----------

def mokugyo_strike(rng: np.random.Generator) -> np.ndarray:
    n = int(0.10 * SR)  # 100ms total
    t = np.arange(n) / SR
    # 바디: 600~1200Hz 대역의 노이즈 (실제 목탁 톤 시뮬레이션)
    body = _bandpass_noise(n, center_hz=800.0, bw_hz=500.0, rng=rng)
    body *= np.exp(-t * 1000.0 / 30.0)  # 30ms tau → 약 90ms에 무음
    # 350Hz 짧은 바디 thunk (몸체 공명)
    thunk = 0.22 * np.sin(2 * np.pi * 350.0 * t) * np.exp(-t * 1000.0 / 15.0)
    # 2ms 광역 클릭 (나무 접촉 트랜지언트)
    click_n = int(0.002 * SR)
    click = np.zeros(n)
    click[:click_n] = rng.standard_normal(click_n) * 0.5
    return body * 0.9 + thunk + click


def gen_temple() -> np.ndarray:
    n = int(DUR * SR)
    rng = np.random.default_rng(11)
    # 거의 무음 룸톤
    white = rng.standard_normal(n)
    p = 0.0
    room = np.zeros(n)
    for i in range(n):
        p += 0.03 * (white[i] - p)
        room[i] = p
    room /= max(np.abs(room).max(), 1e-9)
    room *= 0.03

    # 1.0~1.3초 간격 명상 페이스
    mokugyo = np.zeros(n)
    t_strike = 0.5
    while t_strike < DUR - 0.2:
        idx = int(t_strike * SR)
        strike = mokugyo_strike(rng)
        gain = 0.85 + 0.15 * rng.random()
        end = min(idx + len(strike), n)
        mokugyo[idx:end] += strike[:end - idx] * gain
        t_strike += 1.0 + rng.random() * 0.3
    peak = float(np.max(np.abs(mokugyo)))
    if peak > 0:
        mokugyo *= 0.7 / peak
    return _crossfade_norm(room + mokugyo)


# ---------- 키보드: HF 클릭 + 바디 thunk + up-stroke ----------

def keystroke(rng: np.random.Generator) -> np.ndarray:
    n = int(0.04 * SR)  # 40ms
    t = np.arange(n) / SR
    # HF click (4kHz+ 노이즈, 6ms 감쇠)
    click = _hipass_noise(n, cutoff_hz=4000.0, rng=rng)
    click *= np.exp(-t * 1000.0 / 6.0) * 0.8
    # 200Hz 약한 바디 thunk (4ms)
    thunk = 0.12 * np.sin(2 * np.pi * 200.0 * t) * np.exp(-t * 1000.0 / 4.0)
    return click + thunk


def gen_keyboard() -> np.ndarray:
    n = int(DUR * SR)
    rng = np.random.default_rng(19)
    y = np.zeros(n)
    t_pos = 0.5 * SR
    while t_pos < n - SR // 4:
        idx = int(t_pos)
        down = keystroke(rng)
        end = min(idx + len(down), n)
        y[idx:end] += down[:end - idx] * (0.8 + 0.2 * rng.random())
        # 60% 확률 up-stroke (50~90ms 후, 좀 더 약하게)
        if rng.random() < 0.6:
            up_delay = int((0.05 + 0.04 * rng.random()) * SR)
            up_idx = idx + up_delay
            if up_idx + len(down) < n:
                up = keystroke(rng)
                end_u = min(up_idx + len(up), n)
                y[up_idx:end_u] += up[:end_u - up_idx] * 0.40
        # 다음 키 100~350ms 간격, 8% 확률로 0.5~1.5s 생각 pause
        gap = 0.10 + 0.25 * rng.random()
        if rng.random() < 0.08:
            gap += 0.5 + rng.random() * 1.0
        t_pos += SR * gap
    # 매우 약한 룸톤
    y += rng.standard_normal(n) * 0.020
    return _crossfade_norm(y)


def update_credits() -> None:
    p = Path("assets/licenses/credits.json")
    d = json.loads(p.read_text(encoding="utf-8"))
    today = str(date.today())
    for t in d["tracks"]:
        if t["id"] == "sleep_temple":
            t["author"] = "Blackout Sound (BP noise 800Hz wood body 30ms + 350Hz thunk + 2ms click, 1.0-1.3s spacing)"
            t["downloaded_at"] = today
        elif t["id"] == "focus_keyboard":
            t["author"] = "Blackout Sound (HP 4kHz click 6ms + 200Hz body thunk + down/up strokes 50-90ms)"
            t["downloaded_at"] = today
    d["generated_at"] = today
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")


def main() -> None:
    _encode(gen_temple(), Path("assets/sounds/sleep_temple.ogg"))
    print("OK sleep_temple (BP-noise wood ~800Hz, 30ms decay)")
    _encode(gen_keyboard(), Path("assets/sounds/focus_keyboard.ogg"))
    print("OK focus_keyboard (HP 4kHz click 6ms + body thunk + up-strokes)")
    update_credits()
    print("credits updated")


if __name__ == "__main__":
    main()

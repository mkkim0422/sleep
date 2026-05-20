"""8개 신규/교체 트랙 생성:
  1) sleep_singing_bowl  (합성: long-decay 종소리)
  2) sleep_heavy_rain    (합성: 짙은 노이즈 + 잦은 빗방울 임펄스 — Wikimedia 단일 후보 없음)
  3) sleep_eaves_drip    (Wikimedia Water_drops_dripping.ogg, CC BY-SA 3.0)
  4) focus_keyboard      (합성: 메커니컬 키보드 클릭 잦은 burst)
  5) focus_fountain      (Wikimedia Water_fall.ogg, CC BY-SA 3.0 — 폭포 사용 substitute)
  6) focus_cafe_rain     (재합성: 기존 cafe + sleep_light_rain 믹스로 진짜 "비 오는 카페")
  7) life_subway         (Wikimedia Glasgow_Subway_2nd_generation_train.ogg 오디오 추출)
  8) life_spaceship      (합성: 저주파 드론 + 미세 변조)
"""
from __future__ import annotations

import json
import subprocess
import sys
import tempfile
import time
from datetime import date
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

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
    head = y[:L]
    tail = y[n - L:]
    mid = y[L:n - L]
    if y.ndim == 1:
        blended = head * sin_c + tail * cos_c
        out = np.concatenate([blended, mid])
    else:
        blended = head * sin_c[:, None] + tail * cos_c[:, None]
        out = np.concatenate([blended, mid], axis=0)
    p95 = float(np.percentile(np.abs(out), 95.0))
    if p95 > 1e-9:
        out *= (TARGET_P95 / p95)
    return PEAK_CEILING * np.tanh(out / PEAK_CEILING)


def _encode_ogg(y: np.ndarray, path: Path) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as td:
        wav = Path(td) / "tmp.wav"
        sf.write(str(wav), y.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav),
             "-c:a", "libvorbis", "-q:a", "5", str(path)],
            check=True, capture_output=True,
        )


def _ffmpeg_to_wav(src: Path, out: Path, channels: int = 0) -> None:
    """ffmpeg로 어떤 코덱이든 PCM WAV 44.1kHz로 변환."""
    args = [FFMPEG, "-y", "-i", str(src), "-ar", str(SR),
            "-c:a", "pcm_s16le"]
    if channels:
        args += ["-ac", str(channels)]
    args.append(str(out))
    subprocess.run(args, check=True, capture_output=True)


def download(url: str, dest: Path) -> int:
    req = Request(url, headers={"User-Agent": "BlackoutSound/1.0"})
    for attempt in range(4):
        try:
            with urlopen(req, timeout=60) as r:
                data = r.read()
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
            return len(data)
        except HTTPError as e:
            if e.code in (429, 503):
                time.sleep(6 + attempt * 4)
                continue
            raise
    raise RuntimeError("retries exhausted")


# ---------- 합성기들 ----------

def synth_singing_bowl(out: Path) -> None:
    n = int(DUR * SR)
    t = np.arange(n, dtype=np.float64) / SR
    # 5번 타격, 약 12초 간격, 긴 감쇠
    y = np.zeros(n)
    rng = np.random.default_rng(11)
    base_freqs = [220.0, 330.0, 440.0]  # 종 배음
    for hit_t in np.arange(0.5, DUR - 5, DUR / 5):
        env = np.exp(-(t - hit_t) * 0.4)
        env[t < hit_t] = 0
        partial = sum(
            (1.0 / (1 + i)) * np.sin(2 * np.pi * f * (t - hit_t))
            for i, f in enumerate(base_freqs)
        )
        # 미세 부정맥(인접 톤 비트)으로 ringing
        partial += 0.2 * np.sin(2 * np.pi * 222.5 * (t - hit_t))
        y += env * partial
    # 부드러운 룸 노이즈 깔기
    rng_noise = rng.standard_normal(n)
    pole = 0.03
    p = 0.0
    bg = np.zeros(n)
    for i in range(n):
        p += pole * (rng_noise[i] - p)
        bg[i] = p
    bg /= max(np.abs(bg).max(), 1e-9)
    y += bg * 0.10
    _encode_ogg(_crossfade_norm(y), out)


def synth_heavy_rain(out: Path) -> None:
    n = int(DUR * SR)
    rng = np.random.default_rng(13)
    # 1) 광역 노이즈 베드 (LPF 적당히 → 짙은 비)
    white = rng.standard_normal(n)
    pole = 0.20  # 밝은 비
    p = 0.0
    bed = np.zeros(n)
    for i in range(n):
        p += pole * (white[i] - p)
        bed[i] = p
    bed /= max(np.abs(bed).max(), 1e-9)
    # 2) 조밀 빗방울 임펄스 (rate 500/s, 짧은 감쇠)
    rate = 500.0  # 매우 조밀
    period = SR / rate
    tau = 0.003 * SR  # 3ms 감쇠
    impulses = np.zeros(n)
    i_t = rng.random() * period
    pulse_len = int(5 * tau)
    while i_t < n:
        at = int(i_t)
        for k in range(pulse_len):
            j = at + k
            if j >= n:
                break
            impulses[j] += (rng.random() * 2 - 1) * np.exp(-k / tau) * 0.6
        i_t += period * (0.5 + rng.random())
    y = bed * 0.6 + impulses * 0.4
    _encode_ogg(_crossfade_norm(y), out)


def synth_keyboard(out: Path) -> None:
    n = int(DUR * SR)
    rng = np.random.default_rng(19)
    y = np.zeros(n)
    # 키 1회 = noise burst with sharp envelope. ~5 keys/sec 평균.
    rate = 5.0
    period = SR / rate
    tau = 0.012 * SR  # 12ms
    pulse_len = int(5 * tau)
    t_pos = 0.5 * SR
    while t_pos < n:
        # 클릭 1: 메인 (피치 변주)
        pitch = 800 + 600 * rng.random()  # 800-1400 Hz
        env_t = np.arange(pulse_len) / SR
        burst_env = np.exp(-np.arange(pulse_len) / tau)
        noise_burst = (rng.standard_normal(pulse_len) * 0.5
                       + np.sin(2 * np.pi * pitch * env_t) * 0.6) * burst_env
        end = min(int(t_pos) + pulse_len, n)
        y[int(t_pos):end] += noise_burst[:end - int(t_pos)] * 0.7
        # 다음 키: 0.1-0.35s 간격 (사람 타자)
        t_pos += SR * (0.1 + rng.random() * 0.25)
    # 약한 룸톤
    bg = rng.standard_normal(n) * 0.05
    y += bg
    _encode_ogg(_crossfade_norm(y), out)


def synth_spaceship(out: Path) -> None:
    n = int(DUR * SR)
    t = np.arange(n, dtype=np.float64) / SR
    # 메인 드론 80Hz + 옥타브 160 + 5도 240
    y = (0.5 * np.sin(2 * np.pi * 80 * t)
         + 0.3 * np.sin(2 * np.pi * 160 * t)
         + 0.15 * np.sin(2 * np.pi * 240 * t))
    # 슬로우 AM (0.1Hz)
    y *= 0.7 + 0.3 * np.sin(2 * np.pi * 0.1 * t)
    # 미세 hi-freq sparkle (12kHz tiny noise burst sparse)
    rng = np.random.default_rng(23)
    for _ in range(8):
        at = int(rng.random() * (n - SR // 2))
        sparkle_len = int(SR * 0.05)
        env = np.exp(-np.arange(sparkle_len) / (sparkle_len / 3))
        sparkle = np.sin(2 * np.pi * 10000 * np.arange(sparkle_len) / SR) * env * 0.02
        y[at:at + sparkle_len] += sparkle
    _encode_ogg(_crossfade_norm(y), out)


# ---------- Wikimedia 다운로드 + 마스터 ----------

def fetch_and_master(url: str, out: Path) -> None:
    with tempfile.TemporaryDirectory() as td:
        raw = Path(td) / "raw"
        download(url, raw)
        time.sleep(4)
        wav = Path(td) / "in.wav"
        _ffmpeg_to_wav(raw, wav)
        y, _ = sf.read(str(wav), always_2d=False)
        _encode_ogg(_crossfade_norm(y.astype(np.float64)), out)


# ---------- cafe + rain 믹스 ----------

def remix_cafe_rain(out: Path) -> None:
    # 기존 cafe (이미 마스터된 OGG) 를 base로, light_rain을 0.45 볼륨 mix
    with tempfile.TemporaryDirectory() as td:
        td_p = Path(td)
        cafe_wav = td_p / "cafe.wav"
        rain_wav = td_p / "rain.wav"
        _ffmpeg_to_wav(Path("assets/sounds/focus_cafe_rain.ogg"), cafe_wav, channels=2)
        _ffmpeg_to_wav(Path("assets/sounds/sleep_light_rain.ogg"), rain_wav, channels=2)
        cafe, _ = sf.read(str(cafe_wav), always_2d=True)
        rain, _ = sf.read(str(rain_wav), always_2d=True)
    n = min(cafe.shape[0], rain.shape[0])
    mixed = cafe[:n].astype(np.float64) * 0.75 + rain[:n].astype(np.float64) * 0.55
    _encode_ogg(_crossfade_norm(mixed), out)


# ---------- credits ----------

CREDITS = [
    {"id": "sleep_singing_bowl", "name_ko": "싱잉볼 명상", "name_en": "Singing Bowl",
     "source_platform": "Synthesized (Blackout Sound)",
     "source_url": "", "source_page": "",
     "author": "Blackout Sound (220/330/440Hz harmonics + LP noise bed)",
     "license": "CC0 (procedural synthesis)"},
    {"id": "sleep_heavy_rain", "name_ko": "폭우", "name_en": "Heavy Rain",
     "source_platform": "Synthesized (Blackout Sound)",
     "source_url": "", "source_page": "",
     "author": "Blackout Sound (LP noise bed + dense raindrop impulses 500/s)",
     "license": "CC0 (procedural synthesis)"},
    {"id": "sleep_eaves_drip", "name_ko": "처마 빗물", "name_en": "Water Drops",
     "source_platform": "Wikimedia Commons",
     "source_url": "https://upload.wikimedia.org/wikipedia/commons/1/1c/Water_drops_dripping.ogg",
     "source_page": "https://commons.wikimedia.org/wiki/File:Water_drops_dripping.ogg",
     "author": "ZooFari", "license": "CC BY-SA 3.0"},
    {"id": "focus_keyboard", "name_ko": "키보드 타자", "name_en": "Keyboard Typing",
     "source_platform": "Synthesized (Blackout Sound)",
     "source_url": "", "source_page": "",
     "author": "Blackout Sound (noise+tone bursts 5/sec, pitch jitter)",
     "license": "CC0 (procedural synthesis)"},
    {"id": "focus_fountain", "name_ko": "물 흐르는 소리", "name_en": "Water Fall",
     "source_platform": "Wikimedia Commons",
     "source_url": "https://upload.wikimedia.org/wikipedia/commons/5/5d/Water_fall.ogg",
     "source_page": "https://commons.wikimedia.org/wiki/File:Water_fall.ogg",
     "author": "Benzband", "license": "CC BY-SA 3.0"},
    {"id": "focus_cafe_rain", "name_ko": "비 오는 카페", "name_en": "Café in Rain",
     "source_platform": "Blackout Sound (remix)",
     "source_url": "",
     "source_page": "https://commons.wikimedia.org/wiki/File:Restaurant_ambience.ogg + https://commons.wikimedia.org/wiki/File:Sound_of_rain.ogg",
     "author": "stephan (cafe) + Effib (rain) + Blackout Sound remix",
     "license": "CC BY-SA 3.0 (inherited from rain layer)"},
    {"id": "life_subway", "name_ko": "지하철 객차", "name_en": "Subway Train",
     "source_platform": "Wikimedia Commons",
     "source_url": "https://upload.wikimedia.org/wikipedia/commons/d/d6/Glasgow_Subway_2nd_generation_train.ogg",
     "source_page": "https://commons.wikimedia.org/wiki/File:Glasgow_Subway_2nd_generation_train.ogg",
     "author": "Sm105", "license": "CC BY-SA 4.0"},
    {"id": "life_spaceship", "name_ko": "우주선 엔진", "name_en": "Spaceship Hum",
     "source_platform": "Synthesized (Blackout Sound)",
     "source_url": "", "source_page": "",
     "author": "Blackout Sound (80/160/240Hz drone + slow AM)",
     "license": "CC0 (procedural synthesis)"},
]


def update_credits() -> None:
    p = Path("assets/licenses/credits.json")
    data = json.loads(p.read_text(encoding="utf-8"))
    existing = {t["id"]: i for i, t in enumerate(data["tracks"])}
    today = str(date.today())
    for entry in CREDITS:
        entry["downloaded_at"] = today
        if entry["id"] in existing:
            data["tracks"][existing[entry["id"]]] = entry
        else:
            data["tracks"].append(entry)
    data["generated_at"] = today
    p.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"credits.json: {len(data['tracks'])} tracks")


def main() -> None:
    out = Path("assets/sounds")
    out.mkdir(parents=True, exist_ok=True)

    synth_singing_bowl(out / "sleep_singing_bowl.ogg")
    print("OK sleep_singing_bowl")
    synth_heavy_rain(out / "sleep_heavy_rain.ogg")
    print("OK sleep_heavy_rain")
    try:
        fetch_and_master(
            "https://upload.wikimedia.org/wikipedia/commons/1/1c/Water_drops_dripping.ogg",
            out / "sleep_eaves_drip.ogg",
        )
        print("OK sleep_eaves_drip")
    except Exception as e:
        print(f"FAIL eaves_drip: {e}", file=sys.stderr)
    synth_keyboard(out / "focus_keyboard.ogg")
    print("OK focus_keyboard")
    try:
        fetch_and_master(
            "https://upload.wikimedia.org/wikipedia/commons/5/5d/Water_fall.ogg",
            out / "focus_fountain.ogg",
        )
        print("OK focus_fountain")
    except Exception as e:
        print(f"FAIL fountain: {e}", file=sys.stderr)
    remix_cafe_rain(out / "focus_cafe_rain.ogg")
    print("OK focus_cafe_rain (remixed)")
    try:
        fetch_and_master(
            "https://upload.wikimedia.org/wikipedia/commons/d/d6/Glasgow_Subway_2nd_generation_train.ogg",
            out / "life_subway.ogg",
        )
        print("OK life_subway")
    except Exception as e:
        print(f"FAIL subway: {e}", file=sys.stderr)
    synth_spaceship(out / "life_spaceship.ogg")
    print("OK life_spaceship")

    update_credits()


if __name__ == "__main__":
    main()

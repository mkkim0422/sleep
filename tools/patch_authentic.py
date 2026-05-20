"""합성 가짜 트랙을 실제 녹음으로 교체. 실 녹음 없는 항목은 정직하게 제거.

교체:
  - sleep_singing_bowl ← Small_tibetan_singing_bowl.ogg (CC BY-SA 4.0)
  - sleep_heavy_rain   ← Heavy_rain_in_Glenshaw,_PA.ogg (CC BY-SA 3.0)
  - sleep_eaves_drip   ← Regen_op_een_pannendak (CC BY-SA 3.0, 기와 빗소리 10:52)
  - focus_keyboard     ← WWS_Typewriter.ogg (CC BY 4.0) — 타자기로 재라벨

제거(실 녹음 없음 + 합성 가짜 거부):
  - sleep_temple (목탁): Wikimedia/archive.org 모두 직접 녹음 미발견 → 삭제
  - life_spaceship (우주선): 가상 사운드, 실 녹음 불가 → 삭제

유지(의도된 합성):
  - sleep_mcsq_deep, focus_mcsq_beta: binaural 뇌파 동조 — 본질상 합성 필수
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
XFADE_SEC = 2.0
TARGET_P95 = 0.35
PEAK_CEILING = 0.95

REPLACEMENTS = [
    {"id": "sleep_singing_bowl",
     "name_ko": "명상 종", "name_en": "Singing Bowl",
     "url": "https://upload.wikimedia.org/wikipedia/commons/1/17/Small_tibetan_singing_bowl.ogg",
     "page": "https://commons.wikimedia.org/wiki/File:Small_tibetan_singing_bowl.ogg",
     "author": "Cassa342", "license": "CC BY-SA 4.0"},
    {"id": "sleep_heavy_rain",
     "name_ko": "폭우", "name_en": "Heavy Rain",
     "url": "https://upload.wikimedia.org/wikipedia/commons/c/cb/Heavy_rain_in_Glenshaw%2C_PA.ogg",
     "page": "https://commons.wikimedia.org/wiki/File:Heavy_rain_in_Glenshaw,_PA.ogg",
     "author": "Sage Ross", "license": "CC BY-SA 3.0"},
    {"id": "sleep_eaves_drip",
     "name_ko": "기와 빗소리", "name_en": "Rain on Tiles",
     "url": "https://upload.wikimedia.org/wikipedia/commons/3/3b/Regen_op_een_pannendak_-_SoundCloud_-_Beeld_en_Geluid.ogg",
     "page": "https://commons.wikimedia.org/wiki/File:Regen_op_een_pannendak_-_SoundCloud_-_Beeld_en_Geluid.ogg",
     "author": "Beeld en Geluid (Netherlands Institute)", "license": "CC BY-SA 3.0"},
    {"id": "focus_keyboard",
     "name_ko": "타자기 소리", "name_en": "Typewriter",
     "url": "https://upload.wikimedia.org/wikipedia/commons/2/25/WWS_Typewriter.ogg",
     "page": "https://commons.wikimedia.org/wiki/File:WWS_Typewriter.ogg",
     "author": "Work With Sounds / Konrad Gutkowski", "license": "CC BY 4.0"},
]

REMOVE_IDS = ["sleep_temple", "life_spaceship"]


def download(url: str, dest: Path) -> int:
    req = Request(url, headers={"User-Agent": "BlackoutSound/1.0"})
    for attempt in range(4):
        try:
            with urlopen(req, timeout=120) as r:
                data = r.read()
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
            return len(data)
        except HTTPError as e:
            if e.code in (429, 503):
                time.sleep(8 + attempt * 6)
                continue
            raise
    raise RuntimeError(f"retries exhausted: {url}")


def _crossfade_norm(y: np.ndarray) -> np.ndarray:
    n = y.shape[0]
    L = int(XFADE_SEC * SR)
    if n < 3 * L:
        L = max(1, n // 4)
    t = np.linspace(0.0, np.pi / 2.0, L)
    sin_c, cos_c = np.sin(t) ** 2, np.cos(t) ** 2
    if y.ndim == 1:
        blended = y[:L] * sin_c + y[n - L:] * cos_c
        out = np.concatenate([blended, y[L:n - L]])
    else:
        blended = y[:L] * sin_c[:, None] + y[n - L:] * cos_c[:, None]
        out = np.concatenate([blended, y[L:n - L]], axis=0)
    p95 = float(np.percentile(np.abs(out), 95.0))
    if p95 > 1e-9:
        out *= (TARGET_P95 / p95)
    return PEAK_CEILING * np.tanh(out / PEAK_CEILING)


def master(path: Path) -> None:
    with tempfile.TemporaryDirectory() as td:
        td_p = Path(td)
        wav_in, wav_out = td_p / "in.wav", td_p / "out.wav"
        subprocess.run(
            [FFMPEG, "-y", "-i", str(path), "-ar", str(SR),
             "-c:a", "pcm_s16le", str(wav_in)],
            check=True, capture_output=True,
        )
        y, _ = sf.read(str(wav_in), always_2d=False)
        out = _crossfade_norm(y.astype(np.float64))
        sf.write(str(wav_out), out.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav_out),
             "-c:a", "libvorbis", "-q:a", "5", str(path)],
            check=True, capture_output=True,
        )


def update_credits() -> None:
    p = Path("assets/licenses/credits.json")
    d = json.loads(p.read_text(encoding="utf-8"))
    today = str(date.today())
    # 1) 제거
    d["tracks"] = [t for t in d["tracks"] if t["id"] not in REMOVE_IDS]
    # 2) 교체
    by_id = {t["id"]: i for i, t in enumerate(d["tracks"])}
    for spec in REPLACEMENTS:
        entry = {
            "id": spec["id"],
            "name_ko": spec["name_ko"], "name_en": spec["name_en"],
            "source_platform": "Wikimedia Commons",
            "source_url": spec["url"], "source_page": spec["page"],
            "author": spec["author"], "license": spec["license"],
            "downloaded_at": today,
        }
        if spec["id"] in by_id:
            d["tracks"][by_id[spec["id"]]] = entry
        else:
            d["tracks"].append(entry)
    d["generated_at"] = today
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"credits.json: {len(d['tracks'])} tracks")


def main() -> None:
    out = Path("assets/sounds")
    out.mkdir(parents=True, exist_ok=True)

    for spec in REPLACEMENTS:
        dest = out / f"{spec['id']}.ogg"
        try:
            n = download(spec["url"], dest)
            print(f"DOWN {dest.name} {n} B  [{spec['license']}]")
            time.sleep(4)
            master(dest)
            print(f"  mastered")
        except Exception as e:
            print(f"FAIL {spec['id']}: {e}", file=sys.stderr)

    for tid in REMOVE_IDS:
        f = out / f"{tid}.ogg"
        if f.exists():
            f.unlink()
            print(f"REMOVED {f.name}")

    update_credits()


if __name__ == "__main__":
    main()

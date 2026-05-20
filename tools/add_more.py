"""10개 신규 트랙 다운로드 + 무이음 루프 마스터링 + credits.json 추가.
사용한 검증 메타데이터(URL/라이선스/저자/소요시간)는 WebFetch로 사람·기계가
사전 확인한 값. 추측 없음."""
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
THROTTLE_SEC = 5.0

# (id, name_ko, name_en, source_url, source_page, author, license)
NEW = [
    ("sleep_wind", "솔숲 바람", "Pine Forest Wind",
     "https://upload.wikimedia.org/wikipedia/commons/f/f3/Wind_in_Swedish_pine_forest_at_25_mps.ogg",
     "https://commons.wikimedia.org/wiki/File:Wind_in_Swedish_pine_forest_at_25_mps.ogg",
     "W.carter", "CC BY-SA 4.0"),
    ("sleep_light_rain", "가벼운 비", "Light Rain",
     "https://upload.wikimedia.org/wikipedia/commons/8/8a/Sound_of_rain.ogg",
     "https://commons.wikimedia.org/wiki/File:Sound_of_rain.ogg",
     "Effib", "CC BY-SA 3.0"),
    ("sleep_whale", "고래 노래", "Whale Song",
     "https://upload.wikimedia.org/wikipedia/commons/1/13/Humpbackwhale2.ogg",
     "https://commons.wikimedia.org/wiki/File:Humpbackwhale2.ogg",
     "Spyrogumas", "CC0 1.0"),
    ("sleep_train", "야간 기차", "Night Train",
     "https://upload.wikimedia.org/wikipedia/commons/0/08/Trains_through_a_railwa.ogg",
     "https://commons.wikimedia.org/wiki/File:Trains_through_a_railwa.ogg",
     "ezwa", "Public Domain"),
    ("focus_clock", "시계 똑딱", "Clock Ticking",
     "https://upload.wikimedia.org/wikipedia/commons/f/ff/Grandfather_Clock_Ticking.ogg",
     "https://commons.wikimedia.org/wiki/File:Grandfather_Clock_Ticking.ogg",
     "Jud McCranie (Bubba73)", "CC BY-SA 4.0"),
    ("focus_stream", "시냇물", "Stream",
     "https://upload.wikimedia.org/wikipedia/commons/a/a4/Welling_rivulet_in_the_woods.ogg",
     "https://commons.wikimedia.org/wiki/File:Welling_rivulet_in_the_woods.ogg",
     "Stephan", "Public Domain"),
    ("focus_birds", "새벽 숲 새소리", "Dawn Chorus",
     "https://upload.wikimedia.org/wikipedia/commons/e/e7/Birdsong_morning_01.ogg",
     "https://commons.wikimedia.org/wiki/File:Birdsong_morning_01.ogg",
     "Martin Thurnherr (Matutinho)", "CC BY-SA 4.0"),
    ("life_cat", "고양이 골골", "Cat Purring",
     "https://upload.wikimedia.org/wikipedia/commons/3/38/Cat_Purring.ogg",
     "https://commons.wikimedia.org/wiki/File:Cat_Purring.ogg",
     "Sgerbic", "CC BY-SA 3.0"),
    ("life_shower", "샤워 물소리", "Shower",
     "https://upload.wikimedia.org/wikipedia/commons/a/a8/Shower_Sound_Ambience.ogg",
     "https://commons.wikimedia.org/wiki/File:Shower_Sound_Ambience.ogg",
     "Wilfredor", "CC0 1.0"),
    ("life_country_night", "시골 밤", "Countryside Night",
     "https://upload.wikimedia.org/wikipedia/commons/f/fb/Country_night_noise.ogg",
     "https://commons.wikimedia.org/wiki/File:Country_night_noise.ogg",
     "hc", "Public Domain"),
]


def download(url: str, dest: Path) -> int:
    req = Request(url, headers={"User-Agent": "BlackoutSound/1.0 (CC asset)"})
    for attempt in range(4):
        try:
            with urlopen(req, timeout=60) as r:
                data = r.read()
            dest.write_bytes(data)
            return len(data)
        except HTTPError as e:
            if e.code in (429, 503):
                wait = 8 + attempt * 6
                print(f"  rate-limited ({e.code}), wait {wait}s")
                time.sleep(wait)
                continue
            raise
    raise RuntimeError(f"all retries failed: {url}")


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
        n = y.shape[0]
        L = int(XFADE_SEC * SR)
        if n < 3 * L:
            L = max(1, n // 4)
        t = np.linspace(0.0, np.pi / 2.0, L, dtype=np.float64)
        sin_c = np.sin(t) ** 2
        cos_c = np.cos(t) ** 2
        head = y[:L].astype(np.float64)
        tail = y[n - L:].astype(np.float64)
        mid = y[L:n - L].astype(np.float64)
        if y.ndim == 1:
            blended = head * sin_c + tail * cos_c
            new_y = np.concatenate([blended, mid])
        else:
            blended = head * sin_c[:, None] + tail * cos_c[:, None]
            new_y = np.concatenate([blended, mid], axis=0)
        p95 = float(np.percentile(np.abs(new_y), 95.0))
        if p95 > 1e-9:
            new_y *= (TARGET_P95 / p95)
        new_y = PEAK_CEILING * np.tanh(new_y / PEAK_CEILING)
        sf.write(str(wav_out), new_y.astype(np.float32), SR, subtype="PCM_16")
        subprocess.run(
            [FFMPEG, "-y", "-i", str(wav_out),
             "-c:a", "libvorbis", "-q:a", "5", str(path)],
            check=True, capture_output=True,
        )


def update_credits(new_entries: list[dict]) -> None:
    cred_path = Path("assets/licenses/credits.json")
    data = json.loads(cred_path.read_text(encoding="utf-8"))
    existing = {t["id"] for t in data["tracks"]}
    added = 0
    for e in new_entries:
        if e["id"] in existing:
            continue
        data["tracks"].append(e)
        added += 1
    data["generated_at"] = str(date.today())
    cred_path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8",
    )
    print(f"credits.json: +{added} (총 {len(data['tracks'])})")


def main() -> None:
    out_dir = Path("assets/sounds")
    out_dir.mkdir(parents=True, exist_ok=True)
    new_credit_entries = []
    for tid, ko, en, url, page, author, lic in NEW:
        dest = out_dir / f"{tid}.ogg"
        if dest.exists() and dest.stat().st_size > 1024:
            print(f"SKIP {tid}.ogg already present")
        else:
            try:
                n = download(url, dest)
                print(f"DOWN {tid}.ogg {n} B  [{lic}]")
                time.sleep(THROTTLE_SEC)
            except Exception as e:
                print(f"FAIL {tid}: {e}", file=sys.stderr)
                sys.exit(1)
        try:
            master(dest)
            print(f"  mastered")
        except subprocess.CalledProcessError as e:
            print(f"  master FAIL: {e.stderr.decode('utf-8','replace')[-200:]}")
            continue
        new_credit_entries.append({
            "id": tid, "name_ko": ko, "name_en": en,
            "source_platform": "Wikimedia Commons",
            "source_url": url, "source_page": page,
            "author": author, "license": lic,
            "downloaded_at": str(date.today()),
        })
    update_credits(new_credit_entries)


if __name__ == "__main__":
    main()

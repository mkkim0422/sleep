"""8개 Wikimedia Commons 사운드 직접 다운로드 (API 키·ffmpeg 불요).
URL/메타데이터는 WebFetch로 사람·기계가 검증한 값만 사용 — 추측 없음."""
from __future__ import annotations

import json
import sys
import time
from datetime import date
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

# (id, url, license, author, source_page, name_ko, name_en)
TRACKS = [
    ("sleep_rain_tent",
     "https://upload.wikimedia.org/wikipedia/commons/4/41/Rain_against_the_window.ogg",
     "Public Domain", "cori (uploaded by Fæ)",
     "https://commons.wikimedia.org/wiki/File:Rain_against_the_window.ogg",
     "텐트 위 빗소리", "Rain on Tent"),
    ("sleep_waves",
     "https://upload.wikimedia.org/wikipedia/commons/f/f1/Oceanwavescrushing.ogg",
     "CC BY 3.0", "Luftrum",
     "https://commons.wikimedia.org/wiki/File:Oceanwavescrushing.ogg",
     "잔잔한 파도 소리", "Calm Waves"),
    ("sleep_fire",
     "https://upload.wikimedia.org/wikipedia/commons/b/b1/Campfire_sound_ambience.ogg",
     "CC BY 3.0", "Glaneur de sons",
     "https://commons.wikimedia.org/wiki/File:Campfire_sound_ambience.ogg",
     "화롯불 장작", "Campfire"),
    ("focus_cafe_rain",
     "https://upload.wikimedia.org/wikipedia/commons/b/b5/Restaurant_ambience.ogg",
     "Public Domain", "stephan",
     "https://commons.wikimedia.org/wiki/File:Restaurant_ambience.ogg",
     "비 오는 날 카페", "Café in Rain"),
    ("focus_library",
     "https://upload.wikimedia.org/wikipedia/commons/1/10/Ambient_classroom_mono.ogg",
     "Public Domain", "rcrossley",
     "https://commons.wikimedia.org/wiki/File:Ambient_classroom_mono.ogg",
     "아날로그 도서관", "Quiet Library"),
    ("focus_thunder",
     "https://upload.wikimedia.org/wikipedia/commons/4/42/Rain_and_thunder.ogg",
     "Public Domain", "User:Caesar",
     "https://commons.wikimedia.org/wiki/File:Rain_and_thunder.ogg",
     "멀리서 천둥", "Distant Thunder"),
    ("life_hairdryer",
     "https://upload.wikimedia.org/wikipedia/commons/9/98/White-noise-sound-20sec-mono-44100Hz.ogg",
     "Public Domain", "Jorge Stolfi",
     "https://commons.wikimedia.org/wiki/File:White-noise-sound-20sec-mono-44100Hz.ogg",
     "드라이기 (백색소음)", "Hair Dryer (white noise)"),
    ("life_heartbeat",
     "https://upload.wikimedia.org/wikipedia/commons/7/75/Heartbeat.ogg",
     "CC BY 3.0", "HerbertBoland",
     "https://commons.wikimedia.org/wiki/File:Heartbeat.ogg",
     "심장박동", "Heartbeat"),
]


def download(url: str, dest: Path) -> int:
    req = Request(url, headers={"User-Agent": "BlackoutSound/1.0 (CC asset fetch)"})
    for attempt in range(4):
        try:
            with urlopen(req, timeout=60) as r:
                data = r.read()
            dest.parent.mkdir(parents=True, exist_ok=True)
            dest.write_bytes(data)
            return len(data)
        except HTTPError as e:
            if e.code in (429, 503):
                wait = 6 + attempt * 4
                print(f"  rate-limited ({e.code}), wait {wait}s ...")
                time.sleep(wait)
                continue
            raise
    raise RuntimeError(f"all retries failed for {url}")


def main() -> None:
    out_dir = Path("assets/sounds")
    out_dir.mkdir(parents=True, exist_ok=True)
    credits = {
        "version": 1,
        "generated_at": str(date.today()),
        "tracks": [],
    }
    for tid, url, lic, author, page, ko, en in TRACKS:
        dest = out_dir / f"{tid}.ogg"
        try:
            if dest.exists() and dest.stat().st_size > 1024:
                n = dest.stat().st_size
                print(f"SKIP {tid}.ogg already exists ({n} B)")
            else:
                n = download(url, dest)
                print(f"OK   {tid}.ogg {n} B  [{lic}]")
                time.sleep(2.0)  # 다음 요청 전 throttle (Wikimedia 친화)
            credits["tracks"].append({
                "id": tid, "name_ko": ko, "name_en": en,
                "source_platform": "Wikimedia Commons",
                "source_url": url, "source_page": page,
                "author": author, "license": lic,
                "downloaded_at": str(date.today()),
            })
        except Exception as e:
            print(f"FAIL {tid}: {e}", file=sys.stderr)
            sys.exit(1)
    Path("assets/licenses").mkdir(parents=True, exist_ok=True)
    Path("assets/licenses/credits.json").write_text(
        json.dumps(credits, ensure_ascii=False, indent=2), encoding="utf-8",
    )
    print(f"\nWrote assets/licenses/credits.json ({len(credits['tracks'])} tracks)")


if __name__ == "__main__":
    main()

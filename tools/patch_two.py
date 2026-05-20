"""고양이 골골 + 시골 밤 트랙 교체.
- life_cat: 잡음 많은 Cat_Purring → 클린 Whiskers' purr edit
- life_country_night → life_frogs: 으스스한 Country night → 자연스러운 Frogs note02
"""
from __future__ import annotations

import json
import subprocess
import tempfile
import time
from datetime import date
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

REPLACEMENTS = [
    {
        "id": "life_cat",
        "url": "https://upload.wikimedia.org/wikipedia/commons/7/72/Whiskers%27_purr_edit.ogg",
        "page": "https://commons.wikimedia.org/wiki/File:Whiskers%27_purr_edit.ogg",
        "license": "Public Domain",
        "author": "Adam Cuerden (edited by User X!)",
        "name_ko": "고양이 골골",
        "name_en": "Cat Purring",
    },
    {
        "id": "life_frogs",
        "url": "https://upload.wikimedia.org/wikipedia/commons/0/08/Frogs_note02.ogg",
        "page": "https://commons.wikimedia.org/wiki/File:Frogs_note02.ogg",
        "license": "CC BY-SA 3.0",
        "author": "Koba-chan",
        "name_ko": "여름밤 개구리",
        "name_en": "Frog Chorus",
    },
]

OLD_ID_TO_REMOVE = "life_country_night"


def download(url: str, dest: Path) -> int:
    req = Request(url, headers={"User-Agent": "BlackoutSound/1.0 (CC asset)"})
    with urlopen(req, timeout=60) as r:
        data = r.read()
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(data)
    return len(data)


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


def main() -> None:
    sounds_dir = Path("assets/sounds")
    sounds_dir.mkdir(parents=True, exist_ok=True)

    for spec in REPLACEMENTS:
        dest = sounds_dir / f"{spec['id']}.ogg"
        n = download(spec["url"], dest)
        print(f"DOWN {dest.name} {n} B  [{spec['license']}]")
        time.sleep(4)
        master(dest)
        print(f"  mastered")

    old = sounds_dir / f"{OLD_ID_TO_REMOVE}.ogg"
    if old.exists():
        old.unlink()
        print(f"REMOVED {old.name}")

    cred_path = Path("assets/licenses/credits.json")
    data = json.loads(cred_path.read_text(encoding="utf-8"))
    today = str(date.today())
    new_tracks = []
    for t in data["tracks"]:
        if t["id"] == OLD_ID_TO_REMOVE:
            continue
        if t["id"] == "life_cat":
            cat = REPLACEMENTS[0]
            new_tracks.append({
                "id": "life_cat",
                "name_ko": cat["name_ko"], "name_en": cat["name_en"],
                "source_platform": "Wikimedia Commons",
                "source_url": cat["url"], "source_page": cat["page"],
                "author": cat["author"], "license": cat["license"],
                "downloaded_at": today,
            })
        else:
            new_tracks.append(t)
    frogs = REPLACEMENTS[1]
    new_tracks.append({
        "id": "life_frogs",
        "name_ko": frogs["name_ko"], "name_en": frogs["name_en"],
        "source_platform": "Wikimedia Commons",
        "source_url": frogs["url"], "source_page": frogs["page"],
        "author": frogs["author"], "license": frogs["license"],
        "downloaded_at": today,
    })
    data["tracks"] = new_tracks
    data["generated_at"] = today
    cred_path.write_text(
        json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8",
    )
    print(f"credits.json updated: {len(new_tracks)} tracks")


if __name__ == "__main__":
    main()

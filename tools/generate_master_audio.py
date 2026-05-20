#!/usr/bin/env python3
"""
Blackout Sound — 마스터 오디오 생성기.

sources.json(사용자가 검증·기입한 URL/메타데이터)을 입력으로 받아
각 트랙을 다운로드→마스터링→M4A 인코딩하여 assets/sounds/ 에 출력하고,
assets/licenses/credits.json 을 생성한다.

핵심 원칙 (환각 방지):
  - source_url 은 sources.json 에서만 읽는다. 추측·하드코딩 금지.
  - sources.json 의 모든 트랙을 명세 그대로 처리; 누락 필드는 명시 에러.
  - 생성·인코딩만 책임. 빌드/테스트 자동 실행 없음.

마스터링 체인 (트랙별):
  1) 다운로드 (source_url)
  2) 디코드 (44100 Hz, 채널 보존)
  3) 무음 가장자리 트림
  4) 40Hz HPF (apply_hpf=False 트랙은 스킵)
  5) -20 LUFS 라우드니스 정규화 (pyloudnorm)
  6) 2초 루프 크로스페이드 — librosa onset 검출로 transient 회피 슬라이스
  7) M4A (AAC-LC 128kbps) 인코딩 via ffmpeg

의존성 (사전 설치 필요):
    pip install requests librosa soundfile numpy pyloudnorm scipy
    ffmpeg PATH 등록

사용법:
    python tools/generate_master_audio.py [--sources tools/sources.json]
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import tempfile
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Optional

import numpy as np
import requests
import librosa
import soundfile as sf
import pyloudnorm as pyln
from scipy.signal import butter, sosfiltfilt

SR = 44100
LOUDNESS_TARGET = -20.0           # LUFS
HPF_CUTOFF_HZ = 40.0
HPF_ORDER = 4
CROSSFADE_SEC = 2.0
ONSET_GUARD_SEC = 0.5             # 크로스페이드 양 끝의 transient 금지구간
MAX_SLICE_SHIFT_SEC = 4.0         # transient 회피 슬라이스 최대 이동
AAC_BITRATE = "128k"

ASSETS_SOUNDS = Path("assets/sounds")
CREDITS_PATH = Path("assets/licenses/credits.json")

REQUIRED_FIELDS = (
    "id", "filename", "source_url", "license", "author",
    "source_page", "apply_hpf",
)


@dataclass
class TrackSpec:
    id: str
    filename: str
    source_url: str
    license: str
    author: str
    source_page: str
    apply_hpf: bool


def _die(msg: str) -> None:
    print(f"[ERROR] {msg}", file=sys.stderr)
    sys.exit(1)


def _check_ffmpeg() -> None:
    if shutil.which("ffmpeg") is None:
        _die("ffmpeg 가 PATH 에 없습니다. 설치 후 재시도하세요.")


def load_sources(path: Path) -> list[TrackSpec]:
    if not path.exists():
        _die(f"sources.json 없음: {path}")
    raw = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(raw, dict) or "tracks" not in raw:
        _die("sources.json 스키마 오류: 최상위에 'tracks' 키 필요")
    out: list[TrackSpec] = []
    for i, t in enumerate(raw["tracks"]):
        missing = [k for k in REQUIRED_FIELDS if k not in t]
        if missing:
            _die(f"tracks[{i}] 누락 필드: {missing}")
        if not t["source_url"]:
            _die(f"tracks[{i}] (id={t.get('id')}) source_url 비어 있음 — 사용자 기입 필요")
        out.append(TrackSpec(**{k: t[k] for k in REQUIRED_FIELDS}))
    return out


def download(url: str, dest: Path) -> None:
    print(f"  download: {url}")
    with requests.get(url, stream=True, timeout=60) as r:
        r.raise_for_status()
        with dest.open("wb") as f:
            for chunk in r.iter_content(chunk_size=64 * 1024):
                f.write(chunk)


def decode_to_array(path: Path) -> tuple[np.ndarray, int]:
    """librosa 로 디코드. mono=False 로 채널 보존. 반환: (samples,) 또는 (ch, samples)."""
    y, sr = librosa.load(str(path), sr=SR, mono=False)
    return y, sr


def trim_edges(y: np.ndarray) -> np.ndarray:
    if y.ndim == 1:
        trimmed, _ = librosa.effects.trim(y, top_db=40)
        return trimmed
    # stereo: mono 합으로 마스크 산출 후 양 채널 동일 적용
    mono = y.mean(axis=0)
    _, idx = librosa.effects.trim(mono, top_db=40)
    a, b = int(idx[0]), int(idx[1])
    return y[:, a:b]


def hpf_40(y: np.ndarray, sr: int) -> np.ndarray:
    sos = butter(HPF_ORDER, HPF_CUTOFF_HZ, btype="highpass", fs=sr, output="sos")
    if y.ndim == 1:
        return sosfiltfilt(sos, y).astype(np.float32)
    return np.stack(
        [sosfiltfilt(sos, y[c]).astype(np.float32) for c in range(y.shape[0])]
    )


def normalize_loudness(y: np.ndarray, sr: int, target: float) -> np.ndarray:
    """pyloudnorm 으로 정규화. 무음/너무 짧으면 피크 정규화로 fallback."""
    try:
        meter = pyln.Meter(sr)
        ar = y if y.ndim == 1 else y.T  # pyln: (samples, channels)
        loud = meter.integrated_loudness(ar)
        if not np.isfinite(loud):
            raise ValueError("loudness non-finite")
        out = pyln.normalize.loudness(ar, loud, target)
        return out if y.ndim == 1 else out.T
    except Exception as e:
        print(f"  [warn] LUFS 정규화 실패({e}) → 피크 정규화 fallback")
        peak = float(np.max(np.abs(y))) or 1.0
        return (y * (0.5 / peak)).astype(np.float32)


def _find_transient_safe_slice(y_mono: np.ndarray, sr: int,
                               nominal_len: int) -> int:
    """전체 길이에서 끝(=루프 시점)을 transient 가 없는 곳으로 조정.

    반환: 사용할 끝 인덱스(end). y[:end] 가 크로스페이드 대상.
    """
    n = len(y_mono)
    xf = int(CROSSFADE_SEC * sr)
    guard = int(ONSET_GUARD_SEC * sr)
    if n < 2 * xf + 1:
        return n
    onsets = librosa.onset.onset_detect(
        y=y_mono, sr=sr, units="samples", backtrack=False,
    )
    onset_set = set(int(o) for o in onsets)

    def has_onset_near(start: int, length: int) -> bool:
        end = start + length
        for o in onset_set:
            if start - guard <= o <= end + guard:
                return True
        return False

    end = min(n, nominal_len)
    max_shift = int(MAX_SLICE_SHIFT_SEC * sr)
    step = sr // 4  # 250ms
    shift = 0
    while shift <= max_shift:
        e = end - shift
        if e < 2 * xf:
            break
        # 끝(루프 직전) 2초 + 시작(루프 직후) 2초 모두 transient-free 인지
        tail_ok = not has_onset_near(e - xf, xf)
        head_ok = not has_onset_near(0, xf)
        if tail_ok and head_ok:
            return e
        shift += step
    return end  # 완전히 못 피했으면 nominal_len 유지(차선)


def crossfade_loop(y: np.ndarray, sr: int) -> np.ndarray:
    """끝-시작 등파워 크로스페이드(2s). transient 회피 슬라이스 자동 적용."""
    xf = int(CROSSFADE_SEC * sr)
    mono = y if y.ndim == 1 else y.mean(axis=0)
    end = _find_transient_safe_slice(mono, sr, len(mono))
    yc = y[..., :end].copy() if y.ndim > 1 else y[:end].copy()
    fade = np.linspace(0.0, np.pi / 2.0, xf, dtype=np.float32)
    win_in = np.sin(fade) ** 2
    win_out = np.cos(fade) ** 2
    if yc.ndim == 1:
        yc[-xf:] = yc[-xf:] * win_out + yc[:xf] * win_in
    else:
        for c in range(yc.shape[0]):
            yc[c, -xf:] = yc[c, -xf:] * win_out + yc[c, :xf] * win_in
    return yc.astype(np.float32)


def encode_m4a(y: np.ndarray, sr: int, out: Path) -> None:
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_path = Path(tmp.name)
    try:
        if y.ndim == 1:
            sf.write(tmp_path, y, sr, subtype="PCM_16")
        else:
            sf.write(tmp_path, y.T, sr, subtype="PCM_16")
        out.parent.mkdir(parents=True, exist_ok=True)
        subprocess.run(
            ["ffmpeg", "-y", "-i", str(tmp_path),
             "-c:a", "aac", "-b:a", AAC_BITRATE,
             "-movflags", "+faststart", str(out)],
            check=True, capture_output=True,
        )
    finally:
        tmp_path.unlink(missing_ok=True)


def process_track(spec: TrackSpec) -> None:
    out_path = ASSETS_SOUNDS / spec.filename
    print(f"\n[{spec.id}] → {out_path}")
    with tempfile.TemporaryDirectory() as td:
        src = Path(td) / "src"
        download(spec.source_url, src)
        y, sr = decode_to_array(src)
    y = trim_edges(y)
    if spec.apply_hpf:
        y = hpf_40(y, sr)
    else:
        print("  HPF 스킵 (apply_hpf=false)")
    y = normalize_loudness(y, sr, LOUDNESS_TARGET)
    y = crossfade_loop(y, sr)
    encode_m4a(y, sr, out_path)
    size = out_path.stat().st_size
    print(f"  OK ({size} B, {y.shape}, {sr} Hz)")


def write_credits(specs: list[TrackSpec]) -> None:
    CREDITS_PATH.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "generated_at": datetime.now(timezone.utc).isoformat(),
        "tracks": [
            {
                "id": s.id,
                "license": s.license,
                "author": s.author,
                "source_url": s.source_url,
                "source_page": s.source_page,
            }
            for s in specs
        ],
    }
    CREDITS_PATH.write_text(
        json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8",
    )
    print(f"\ncredits 생성: {CREDITS_PATH} ({len(specs)} tracks)")


def parse_args() -> argparse.Namespace:
    p = argparse.ArgumentParser(description=__doc__,
                                formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--sources", type=Path,
                   default=Path("tools/sources.json"),
                   help="sources.json 경로 (default: tools/sources.json)")
    return p.parse_args()


def main() -> None:
    args = parse_args()
    _check_ffmpeg()
    specs = load_sources(args.sources)
    print(f"sources: {len(specs)} tracks → assets/sounds/, credits → {CREDITS_PATH}")
    ASSETS_SOUNDS.mkdir(parents=True, exist_ok=True)
    for s in specs:
        process_track(s)
    write_credits(specs)
    print(f"\n완료: {len(specs)} 트랙. 사람이 직접 들어보고 검증 후 커밋하세요.")


if __name__ == "__main__":
    main()

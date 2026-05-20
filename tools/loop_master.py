"""각 .ogg 트랙을 **무이음 루프**(2초 등파워 크로스페이드) + **RMS 라우드니스 매칭**
으로 마스터링.

도구 체인 (모두 pip wheel 기반, 시스템 설치 불요):
  - imageio-ffmpeg : 디코드/인코딩(다양한 Ogg 코덱 — Vorbis/Opus/FLAC-in-Ogg 처리)
  - soundfile      : 중간 WAV 입출력
  - numpy          : DSP

알고리즘(head-blend 크로스페이드):
  new[:L]  = A[:L]*sin² + A[N-L:]*cos²    # 시작 L = (원본 head ↔ 원본 tail) 블렌드
  new[L:]  = A[L:N-L]
  → 출력 길이 = N - L. 루프 시 끝(A[N-L-1]) → 시작(=A[N-L]) 연속.

라우드니스: 트랙별 RMS를 -20 dBFS 근처로 정규화(피크 0.95 상한, 클리핑 방지).
출력: 원본 동일 경로 .ogg (libvorbis q=5, ~160kbps 안팎).
"""
from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import imageio_ffmpeg
import numpy as np
import soundfile as sf

FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
SAMPLE_RATE = 44100  # 통일 (다양한 sr 입력 → 44.1k 출력)
XFADE_SEC = 2.0
TARGET_P95 = 0.35      # 95퍼센타일 진폭 목표(트랙간 perceptual 라우드니스 매칭)
PEAK_CEILING = 0.95    # tanh soft-clip 천장


def _db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def _decode_to_wav(src: Path, dst: Path) -> None:
    """다양한 Ogg 코덱을 받아 16-bit PCM WAV 44.1kHz로 디코드."""
    subprocess.run(
        [FFMPEG, "-y", "-i", str(src),
         "-ar", str(SAMPLE_RATE), "-c:a", "pcm_s16le", str(dst)],
        check=True, capture_output=True,
    )


def _encode_to_ogg(src: Path, dst: Path) -> None:
    """WAV → Ogg Vorbis (q=5, 약 160kbps, 원본 채널 유지)."""
    subprocess.run(
        [FFMPEG, "-y", "-i", str(src),
         "-c:a", "libvorbis", "-q:a", "5", str(dst)],
        check=True, capture_output=True,
    )


def _crossfade_and_normalize(y: np.ndarray) -> tuple[np.ndarray, dict]:
    """등파워 head-blend 2초 + 95퍼센타일 정규화 + tanh soft-clip.

    소프트 클립은 본체(p95 부근)를 거의 보존하면서 피크만 부드럽게 압축 →
    크랙 같은 고-크레스트 트랙도 다른 트랙과 비슷한 perceptual 라우드니스로.
    """
    n = y.shape[0]
    L = int(XFADE_SEC * SAMPLE_RATE)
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

    # 95퍼센타일 정규화(채널 통합 |y|)
    p95 = float(np.percentile(np.abs(new_y), 95.0))
    gain = TARGET_P95 / p95 if p95 > 1e-9 else 1.0
    new_y = new_y * gain
    # tanh soft-clip: 작은 값은 거의 그대로, 큰 값은 부드럽게 ceiling으로
    new_y = PEAK_CEILING * np.tanh(new_y / PEAK_CEILING)

    final_peak = float(np.max(np.abs(new_y)))
    final_rms = float(np.sqrt(np.mean(new_y ** 2)))
    final_p95 = float(np.percentile(np.abs(new_y), 95.0))
    return new_y.astype(np.float32), {
        "samples": int(new_y.shape[0]),
        "xfade_samples": L,
        "channels": 1 if new_y.ndim == 1 else new_y.shape[1],
        "peak": final_peak,
        "rms": final_rms,
        "p95": final_p95,
        "rms_dbfs": 20.0 * np.log10(final_rms) if final_rms > 0 else -120.0,
        "p95_dbfs": 20.0 * np.log10(final_p95) if final_p95 > 0 else -120.0,
    }


def process(path: Path) -> dict:
    with tempfile.TemporaryDirectory() as td:
        td_path = Path(td)
        wav_in = td_path / "in.wav"
        wav_out = td_path / "out.wav"
        _decode_to_wav(path, wav_in)
        y, sr = sf.read(str(wav_in), always_2d=False)
        if sr != SAMPLE_RATE:
            raise RuntimeError(f"unexpected sr={sr} after decode")
        new_y, info = _crossfade_and_normalize(y)
        sf.write(str(wav_out), new_y, sr, subtype="PCM_16")
        _encode_to_ogg(wav_out, path)
    return info


def main() -> None:
    paths = sorted(Path("assets/sounds").glob("*.ogg"))
    for p in paths:
        before_size = p.stat().st_size
        try:
            info = process(p)
            after_size = p.stat().st_size
            secs = info["samples"] / SAMPLE_RATE
            print(
                f"{p.name:30s}  ch={info['channels']}  {secs:5.2f}s  "
                f"p95={info['p95_dbfs']:+.1f}dB  rms={info['rms_dbfs']:+.1f}dB  "
                f"peak={info['peak']:.3f}  size {before_size}→{after_size}"
            )
        except subprocess.CalledProcessError as e:
            print(f"{p.name}: ffmpeg FAIL ({e.returncode})")
            print(e.stderr.decode("utf-8", errors="replace")[-400:])
        except Exception as e:
            print(f"{p.name}: FAIL {type(e).__name__}: {e}")


if __name__ == "__main__":
    main()

import 'dart:developer' as developer;

import 'audio_service.dart';

/// 가상 로그 기반 Mock 구현체.
///
/// 실제 오디오 출력 없이 트랙 상태를 메모리로 추적하고 모든 동작을
/// 타임스탬프 로그로 남긴다. 단위 테스트 및 UI 개발용.
class MockAudioService implements AudioService {
  static const String _tag = 'MockAudioService';

  /// soundId → 현재 볼륨. 키 존재 = 트랙 활성(재생/일시정지).
  final Map<String, double> _tracks = {};

  /// 일시정지된 트랙 id.
  final Set<String> _paused = {};

  bool _initialized = false;

  void _log(String message) =>
      developer.log(message, name: _tag, time: DateTime.now());

  void _ensureInit() {
    if (!_initialized) {
      throw StateError('AudioService.init() 호출 전 접근');
    }
  }

  @override
  Set<String> get activeTrackIds =>
      _tracks.keys.where((id) => !_paused.contains(id)).toSet();

  @override
  Future<void> init() async {
    _initialized = true;
    _log('init() — 가상 오디오 세션 준비 완료');
  }

  @override
  Future<void> preloadAll(Iterable<String> ids) async {
    _ensureInit();
    _log('preloadAll(${ids.length}건) — Mock no-op');
  }

  @override
  Future<void> play(String soundId) async {
    _ensureInit();
    _tracks.putIfAbsent(soundId, () => 0.5);
    _paused.remove(soundId);
    _log('▶ play($soundId) — 무한 루프 시작 '
        '(vol ${_tracks[soundId]}, active ${activeTrackIds.length})');
  }

  @override
  Future<void> pause(String soundId) async {
    _ensureInit();
    if (!_tracks.containsKey(soundId)) {
      _log('⚠ pause($soundId) — 미존재 트랙, 무시');
      return;
    }
    _paused.add(soundId);
    _log('⏸ pause($soundId) — 일시정지');
  }

  @override
  Future<void> stop(String soundId) async {
    _ensureInit();
    _tracks.remove(soundId);
    _paused.remove(soundId);
    _log('⏹ stop($soundId) — 정지/해제 (active ${activeTrackIds.length})');
  }

  @override
  Future<void> setVolume(String soundId, double volume) async {
    _ensureInit();
    final v = volume.clamp(0.0, 1.0).toDouble();
    if (!_tracks.containsKey(soundId)) {
      _log('⚠ setVolume($soundId) — 미존재 트랙, 무시');
      return;
    }
    _tracks[soundId] = v;
    _log('🔊 setVolume($soundId, $v)');
  }

  @override
  Future<void> stopAll({
    Duration fadeOut = const Duration(milliseconds: 200),
  }) async {
    _ensureInit();
    final count = _tracks.length;
    _tracks.clear();
    _paused.clear();
    _log('⏹ stopAll(fade ${fadeOut.inMilliseconds}ms) — $count개 트랙 정지');
  }

  @override
  Future<void> pauseAll() async {
    _ensureInit();
    _paused.addAll(_tracks.keys);
    _log('⏸ pauseAll() — ${_tracks.length}개 일시정지');
  }

  @override
  Future<void> resumeAll() async {
    _ensureInit();
    final n = _paused.length;
    _paused.clear();
    _log('▶ resumeAll() — $n개 재개');
  }

  @override
  Future<void> dispose() async {
    _tracks.clear();
    _paused.clear();
    _initialized = false;
    _log('dispose() — 세션 종료');
  }
}

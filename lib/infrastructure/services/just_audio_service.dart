import 'dart:async';

import 'package:just_audio/just_audio.dart';

import '../../domain/models/sound_catalog.dart';
import 'audio_service.dart';
import 'volume_fader.dart';

/// just_audio 기반 멀티트랙 무한 루프 엔진.
///
/// 메모리 전략: 사운드별 [AudioPlayer]를 **lazy** 생성한다.
/// - 최초 [play] 시 생성 + 자산 로드 (9개를 선점하지 않음)
/// - [pause]는 인스턴스 유지 (즉시 재개 위해 RAM과 UX를 교환)
/// - [stop]/[stopAll]은 dispose하여 디코더·버퍼 즉시 해제
/// 동시 14트랙 RAM 실측은 Phase2 Step6 실기기에서 확인 필요.
class JustAudioService implements AudioService {
  static const Duration _toggleFade = Duration(milliseconds: 200);

  /// soundId → 자산 경로 해석기. 기본값은 [SoundCatalog] 단일 진실원을
  /// 사용한다. 테스트 등에서 주입 교체 가능.
  final String Function(String soundId) assetPathResolver;

  final Map<String, AudioPlayer> _players = {};
  final Map<String, VolumeFader> _faders = {};
  final Map<String, double> _targetVolume = {};
  final Set<String> _active = {};
  final Set<String> _suspended = {}; // pauseAll로 멈춘 트랙
  bool _initialized = false;

  JustAudioService({String Function(String)? assetPathResolver})
      : assetPathResolver = assetPathResolver ?? SoundCatalog.pathFor;

  void _ensureInit() {
    if (!_initialized) {
      throw StateError('AudioService.init() 호출 전 접근');
    }
  }

  @override
  Set<String> get activeTrackIds => Set.unmodifiable(_active);

  @override
  Future<void> init() async {
    _initialized = true;
  }

  @override
  Future<void> preloadAll(Iterable<String> ids) async {
    _ensureInit();
    for (final id in ids) {
      try {
        await _ensurePlayer(id);
      } catch (_) {
        // 자산 누락 등은 토글 시점에 처리(부트는 막지 않음).
      }
    }
  }

  Future<AudioPlayer> _ensurePlayer(String soundId) async {
    final existing = _players[soundId];
    if (existing != null) return existing;
    final player = AudioPlayer();
    await player.setAsset(assetPathResolver(soundId));
    await player.setLoopMode(LoopMode.one);
    await player.setVolume(0.0);
    _players[soundId] = player;
    _faders[soundId] = VolumeFader((v) => player.setVolume(v));
    _targetVolume.putIfAbsent(soundId, () => 0.5);
    return player;
  }

  @override
  Future<void> play(String soundId) async {
    _ensureInit();
    final player = await _ensurePlayer(soundId);
    final wasActive = _active.contains(soundId);
    _active.add(soundId);
    if (!player.playing) unawaited(player.play());
    final target = _targetVolume[soundId] ?? 0.5;
    if (wasActive) {
      await player.setVolume(target);
    } else {
      await _faders[soundId]!
          .fade(from: 0.0, to: target, duration: _toggleFade);
    }
  }

  @override
  Future<void> pause(String soundId) async {
    _ensureInit();
    final player = _players[soundId];
    if (player == null) return;
    final current = _targetVolume[soundId] ?? 0.5;
    await _faders[soundId]!
        .fade(from: current, to: 0.0, duration: _toggleFade);
    await player.pause();
    _active.remove(soundId);
  }

  @override
  Future<void> stop(String soundId) async {
    _ensureInit();
    final player = _players.remove(soundId);
    _active.remove(soundId);
    final fader = _faders.remove(soundId);
    if (player == null) {
      fader?.cancel();
      return;
    }
    final current = _targetVolume[soundId] ?? 0.5;
    await fader?.fade(from: current, to: 0.0, duration: _toggleFade);
    await player.stop();
    await player.dispose();
  }

  @override
  Future<void> setVolume(String soundId, double volume) async {
    _ensureInit();
    final v = volume.clamp(0.0, 1.0).toDouble();
    _targetVolume[soundId] = v;
    final player = _players[soundId];
    final fader = _faders[soundId];
    if (player == null || !_active.contains(soundId)) return;
    if (fader != null && fader.isFading) return;
    await player.setVolume(v);
  }

  @override
  Future<void> stopAll({
    Duration fadeOut = const Duration(milliseconds: 200),
  }) async {
    _ensureInit();
    final ids = List<String>.from(_players.keys);
    await Future.wait(ids.map((id) async {
      final player = _players[id];
      final current = _targetVolume[id] ?? 0.5;
      await _faders[id]?.fade(from: current, to: 0.0, duration: fadeOut);
      await player?.stop();
      await player?.dispose();
    }));
    _players.clear();
    _faders.clear();
    _active.clear();
    _suspended.clear();
  }

  @override
  Future<void> pauseAll() async {
    _ensureInit();
    for (final id in List<String>.from(_active)) {
      final player = _players[id];
      if (player == null) continue;
      final current = _targetVolume[id] ?? 0.5;
      await _faders[id]?.fade(from: current, to: 0.0, duration: _toggleFade);
      await player.pause();
      _active.remove(id);
      _suspended.add(id);
    }
  }

  @override
  Future<void> resumeAll() async {
    _ensureInit();
    for (final id in List<String>.from(_suspended)) {
      final player = _players[id];
      _suspended.remove(id);
      if (player == null) continue;
      _active.add(id);
      if (!player.playing) unawaited(player.play());
      final target = _targetVolume[id] ?? 0.5;
      await _faders[id]?.fade(from: 0.0, to: target, duration: _toggleFade);
    }
  }

  @override
  Future<void> dispose() async {
    for (final f in _faders.values) {
      f.cancel();
    }
    for (final p in _players.values) {
      await p.dispose();
    }
    _players.clear();
    _faders.clear();
    _active.clear();
    _suspended.clear();
    _targetVolume.clear();
    _initialized = false;
  }
}

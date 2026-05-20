import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

import '../../domain/models/mixer_state.dart';
import '../../domain/models/sound_catalog.dart';
import '../../domain/models/sound_item.dart';
import '../../infrastructure/services/audio_service.dart';
import '../../infrastructure/services/playback_notifier.dart';
import '../../infrastructure/services/storage_service.dart';

/// 믹서 선택/볼륨 ViewModel ([ChangeNotifier]만 사용).
///
/// **재생 정책 계약(확정)**
/// - (A) 명시적 사용자 토글 = 의도 있음 → 토글 ON 즉시 재생(미리듣기),
///   OFF 즉시 정지. 슬라이더는 재생 중 트랙에 실시간 반영.
/// - (B) 앱 재시작 자동 = 의도 없음 → [loadInitial]은 UI 상태만 복원,
///   **자동재생 절대 금지**.
/// BLACKOUT 진입 시점엔 이미 재생 중이므로 추가 재생 트리거 없음.
///
/// 저장 트리거: 토글=즉시, 슬라이더=300ms 디바운스(드래그 I/O 폭주 방지).
class MixerViewModel extends ChangeNotifier {
  final StorageService _storage;
  final AudioService _audio;
  static const Duration _debounce = Duration(milliseconds: 300);

  final List<SoundItem> _items =
      List<SoundItem>.of(SoundCatalog.all, growable: false);
  Timer? _saveTimer;
  PlaybackNotifier? _notifier;

  /// 백그라운드 알림 브리지 연결(합성 루트에서 1회).
  void attachNotifier(PlaybackNotifier n) => _notifier = n;

  MixerViewModel({
    required StorageService storage,
    required AudioService audio,
  })  : _storage = storage,
        _audio = audio;

  List<SoundItem> get items => List.unmodifiable(_items);

  List<SoundItem> byCategory(SoundCategory c) =>
      _items.where((s) => s.category == c).toList(growable: false);

  /// BLACKOUT 진입 가능 여부(켜진 트랙 1개 이상).
  bool get hasEnabledSounds => _items.any((s) => s.isPlaying);

  Map<String, double> enabledVolumes() => {
        for (final s in _items)
          if (s.isPlaying) s.id: s.volume,
      };

  /// 시작 시 1회. 저장 믹서 상태 → UI 상태만 복원(재생 X).
  Future<void> loadInitial() async {
    final st = await _storage.loadMixerState();
    for (var i = 0; i < _items.length; i++) {
      final saved = st.trackVolumes[_items[i].id];
      if (saved != null) {
        _items[i] = _items[i].copyWith(isPlaying: true, volume: saved);
      }
    }
    notifyListeners();
  }

  int _indexOf(String id) => _items.indexWhere((s) => s.id == id);

  /// 토글: ON→즉시 재생(미리듣기), OFF→즉시 정지. 즉시 저장.
  void toggleSound(String id) {
    final i = _indexOf(id);
    if (i < 0) return;
    final nowOn = !_items[i].isPlaying;
    _items[i] = _items[i].copyWith(isPlaying: nowOn);
    if (nowOn) {
      _audio.setVolume(id, _items[i].volume); // 목표 볼륨 선반영
      _audio.play(id);
    } else {
      _audio.pause(id);
    }
    _saveTimer?.cancel();
    _persist();
    notifyListeners();
    _notifier?.mixChanged(enabledVolumes().length); // 알림 동기화
  }

  /// 볼륨: 즉시 UI 반영 + 재생 중이면 실시간 반영 + 300ms 디바운스 저장.
  void setVolume(String id, double v) {
    final i = _indexOf(id);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(volume: v);
    if (_items[i].isPlaying) _audio.setVolume(id, v);
    notifyListeners();
    _saveTimer?.cancel();
    _saveTimer = Timer(_debounce, _persist);
  }

  Future<void> _persist() async {
    final state = MixerState(enabledVolumes());
    await _storage.saveMixerState(state);
    developer.log('saveMixerState ${state.trackVolumes.length}건',
        name: 'MixerViewModel');
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    super.dispose();
  }
}

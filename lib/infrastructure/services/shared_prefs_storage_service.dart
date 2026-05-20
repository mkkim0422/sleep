import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';
import '../../domain/models/mixer_state.dart';
import 'storage_service.dart';

/// shared_preferences 기반 실제 영속 저장소.
///
/// 키는 스키마 진화를 대비해 버전 접미사(`_v1`)를 둔다. 손상된 저장값은
/// 모델의 안전 복구 로직(기본값/빈 상태)에 위임해 앱 크래시를 방지한다.
class SharedPrefsStorageService implements StorageService {
  static const String _kSettings = 'app_settings_v1';
  static const String _kMixer = 'mixer_state_v1';

  SharedPreferences? _prefs;

  SharedPreferences get _p {
    final p = _prefs;
    if (p == null) {
      throw StateError('StorageService.init() 호출 전 접근');
    }
    return p;
  }

  @override
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<AppSettings> loadSettings() async {
    final raw = _p.getString(_kSettings);
    if (raw == null) return AppSettings.defaults;
    try {
      final m = jsonDecode(raw);
      if (m is Map<String, dynamic>) return AppSettings.fromJson(m);
    } catch (_) {
      // 손상 → 기본값으로 안전 복구
    }
    return AppSettings.defaults;
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    await _p.setString(_kSettings, jsonEncode(settings.toJson()));
  }

  @override
  Future<MixerState> loadMixerState() async {
    final raw = _p.getString(_kMixer);
    return raw == null ? MixerState.empty() : MixerState.decode(raw);
  }

  @override
  Future<void> saveMixerState(MixerState state) async {
    await _p.setString(_kMixer, state.encode());
  }

  @override
  Future<void> clear() async {
    await _p.remove(_kSettings);
    await _p.remove(_kMixer);
  }
}

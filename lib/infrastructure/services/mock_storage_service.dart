import 'dart:developer' as developer;

import '../../domain/models/app_settings.dart';
import '../../domain/models/mixer_state.dart';
import 'storage_service.dart';

/// 인메모리 Mock 구현체.
///
/// 실제 디스크 I/O 대신 메모리에 보관하고 모든 동작을 로그로 남긴다.
/// 단위 테스트 및 UI 개발용.
class MockStorageService implements StorageService {
  static const String _tag = 'MockStorageService';

  AppSettings? _settings;
  MixerState _mixer = MixerState.empty();
  bool _initialized = false;

  void _log(String message) => developer.log(message, name: _tag);

  void _ensureInit() {
    if (!_initialized) {
      throw StateError('StorageService.init() 호출 전 접근');
    }
  }

  @override
  Future<void> init() async {
    _initialized = true;
    _log('init() — 인메모리 저장소 준비 완료');
  }

  @override
  Future<AppSettings> loadSettings() async {
    _ensureInit();
    final result = _settings ?? AppSettings.defaults;
    _log('loadSettings() → $result'
        '${_settings == null ? ' (기본값)' : ''}');
    return result;
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    _ensureInit();
    _settings = settings;
    _log('saveSettings($settings) — 저장 완료');
  }

  @override
  Future<MixerState> loadMixerState() async {
    _ensureInit();
    _log('loadMixerState() → $_mixer');
    return _mixer;
  }

  @override
  Future<void> saveMixerState(MixerState state) async {
    _ensureInit();
    _mixer = state;
    _log('saveMixerState($state) — 저장 완료');
  }

  @override
  Future<void> clear() async {
    _ensureInit();
    _settings = null;
    _mixer = MixerState.empty();
    _log('clear() — 전체 삭제');
  }
}

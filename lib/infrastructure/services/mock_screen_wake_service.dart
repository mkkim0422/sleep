import 'dart:developer' as developer;

import 'screen_wake_service.dart';

/// 가상 로그 Mock(테스트/UI 개발용).
class MockScreenWakeService implements ScreenWakeService {
  static const String _tag = 'MockScreenWakeService';

  bool _enabled = false;

  void _log(String m) => developer.log(m, name: _tag);

  @override
  Future<void> enable() async {
    _enabled = true;
    _log('enable() — 화면 잠금 방지 ON');
  }

  @override
  Future<void> disable() async {
    _enabled = false;
    _log('disable() — 화면 잠금 방지 OFF');
  }

  @override
  Future<bool> get isEnabled async => _enabled;
}

import 'package:wakelock_plus/wakelock_plus.dart';

import 'screen_wake_service.dart';

/// wakelock_plus 기반 실제 구현.
class WakelockScreenService implements ScreenWakeService {
  @override
  Future<void> enable() => WakelockPlus.enable();

  @override
  Future<void> disable() => WakelockPlus.disable();

  @override
  Future<bool> get isEnabled => WakelockPlus.enabled;
}

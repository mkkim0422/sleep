/// 화면 슬립 방지(wakelock) 추상화.
///
/// 블랙아웃 중에는 화면을 켜둔 채 OLED 트루블랙을 그려 배터리를 아끼고
/// (화면 off가 아님 — 오디오·렌더 유지), 슬립 타이머 종료 시 해제해
/// 기기가 자연 절전되게 한다. UI/VM은 이 interface에만 의존(DIP).
abstract interface class ScreenWakeService {
  /// 화면 자동 잠금을 막는다(블랙아웃 진입 시).
  Future<void> enable();

  /// 화면 자동 잠금을 복원한다(슬립 종료/블랙아웃 해제 시).
  Future<void> disable();

  /// 현재 wakelock 활성 여부.
  Future<bool> get isEnabled;
}

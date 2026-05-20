/// 믹스 활성 트랙 수 변화를 백그라운드 미디어 알림에 반영하는 최소
/// 추상화. presentation이 audio_service 패키지 타입에 직접 의존하지
/// 않도록 분리(레이어 경계 보호).
abstract interface class PlaybackNotifier {
  /// [activeCount] > 0 → 알림 표시(재생 중), 0 → 알림 해제.
  Future<void> mixChanged(int activeCount);
}

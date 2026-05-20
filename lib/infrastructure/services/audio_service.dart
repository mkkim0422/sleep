/// 멀티트랙 무한 루프 오디오 재생 추상화.
///
/// 여러 사운드를 **동시에 독립 루프**로 믹싱한다. 트랙은 [soundId]로
/// 식별하며 각 트랙은 자체 볼륨을 가진다. UI/ViewModel은 이 interface에만
/// 의존한다(DIP).
///
/// 구현체(SRP·200줄 규칙에 따라 파일 분리):
/// - `just_audio_service.dart` — 실제 just_audio 엔진
/// - `mock_audio_service.dart` — 가상 로그 Mock(테스트/UI 개발용)
abstract interface class AudioService {
  /// 오디오 세션 초기화. 다른 호출 이전에 1회 await 되어야 한다.
  Future<void> init();

  /// 주어진 [ids]의 플레이어를 미리 생성하고 자산을 로드한다(눌렀을 때
  /// 지연 없음). 자산 누락 등은 토글 시점에 처리하며 부트는 막지 않는다.
  Future<void> preloadAll(Iterable<String> ids);

  /// 트랙을 무한 루프로 재생/재개한다. 미로드 시 lazy 로드하며
  /// 200ms 페이드인으로 클릭음을 방지한다.
  Future<void> play(String soundId);

  /// 특정 트랙을 200ms 페이드아웃 후 일시정지한다(인스턴스 유지).
  Future<void> pause(String soundId);

  /// 특정 트랙을 페이드아웃 후 정지하고 인스턴스를 dispose한다(메모리 해제).
  Future<void> stop(String soundId);

  /// 특정 트랙 목표 볼륨을 설정한다(0.0 ~ 1.0). 페이드 진행 중이면
  /// 목표값만 갱신한다.
  Future<void> setVolume(String soundId, double volume);

  /// 재생 중인 모든 트랙을 [fadeOut] 동안 페이드아웃 후 정지한다.
  /// 슬립 타이머는 5초를 지정한다(Phase2 Step3).
  Future<void> stopAll({Duration fadeOut});

  /// 활성 트랙 전체를 일시정지(인스턴스 유지). 미디어 알림 일시정지용.
  Future<void> pauseAll();

  /// [pauseAll]로 멈춘 트랙 전체를 원래 볼륨으로 재개한다.
  Future<void> resumeAll();

  /// 현재 재생 중인 트랙 id 집합(읽기 전용 스냅샷).
  Set<String> get activeTrackIds;

  /// 세션 종료 및 전체 리소스 해제.
  Future<void> dispose();
}

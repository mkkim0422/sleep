import '../../domain/models/app_settings.dart';
import '../../domain/models/mixer_state.dart';

/// 디바이스 영속 저장소 추상화.
///
/// UI/ViewModel은 이 interface에만 의존한다(DIP).
/// 구현체(SRP·200줄 규칙에 따라 파일 분리):
/// - `shared_prefs_storage_service.dart` — 실제 SharedPreferences
/// - `mock_storage_service.dart` — 인메모리 Mock(테스트/UI 개발용)
///
/// 주의: 로드된 [MixerState]는 **UI 복원 전용**이다. 저장소는 자동
/// 재생을 트리거하지 않으며, 재생은 사용자 BLACKOUT 동작에서만 일어난다.
abstract interface class StorageService {
  /// 저장소 초기화. 다른 호출 이전에 1회 await 되어야 한다.
  Future<void> init();

  /// 저장된 앱 설정을 로드한다. 없으면 [AppSettings.defaults].
  Future<AppSettings> loadSettings();

  /// 앱 설정(블랙아웃 카운트다운·슬립 타이머)을 영속화한다.
  Future<void> saveSettings(AppSettings settings);

  /// 마지막 믹서 상태(켜진 사운드 + 볼륨)를 로드한다. 없으면 빈 상태.
  Future<MixerState> loadMixerState();

  /// 마지막 믹서 상태를 영속화한다.
  Future<void> saveMixerState(MixerState state);

  /// 모든 영속 데이터를 삭제한다(설정 초기화용).
  Future<void> clear();
}

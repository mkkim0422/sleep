import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../infrastructure/services/audio_service.dart';
import '../../infrastructure/services/screen_wake_service.dart';

typedef SleepMinutesProvider = int Function();
typedef ActiveVolumesProvider = Map<String, double> Function();

/// 블랙아웃 세션 + 슬립 타이머 페이드아웃 오케스트레이션.
///
/// 상태관리는 [ChangeNotifier]만 사용(외부 라이브러리 금지). 결정 사양에
/// 따라 **VM이 setVolume으로 페이드를 직접 오케스트레이션**한다(취소·복귀
/// 가능). 오디오 I/O·화면 제어는 서비스 interface에 위임한다.
///
/// ## 슬립 타이머 "블랙아웃 종속" 계약 (확정)
/// - 블랙아웃 해제(수동 더블탭이든 페이드 완료 후든) → 대기 중 [Timer] cancel
/// - `app_settings.sleepMinutes` 설정값은 **절대 불변**(사용자 명시 변경 외)
/// - 다음 [enterBlackout] 호출 시 새 [Timer] 시작
/// - `sleepMinutes == 0` 이면 [Timer] 인스턴스 자체를 생성하지 않음
class BlackoutViewModel extends ChangeNotifier {
  final AudioService _audio;
  final ScreenWakeService _screen;
  final SleepMinutesProvider _sleepMinutes;
  final ActiveVolumesProvider _activeVolumes;

  /// 슬립 만료 시 페이드아웃 길이(사양: 5초).
  final Duration sleepFadeDuration;

  /// 더블탭 복귀 페이드인 길이(사양: 200ms).
  final Duration resumeDuration;

  final Duration _tick;

  BlackoutViewModel({
    required AudioService audio,
    required ScreenWakeService screen,
    required SleepMinutesProvider sleepMinutes,
    required ActiveVolumesProvider activeVolumes,
    this.sleepFadeDuration = const Duration(seconds: 5),
    this.resumeDuration = const Duration(milliseconds: 200),
    Duration tick = const Duration(milliseconds: 100),
  })  : _audio = audio,
        _screen = screen,
        _sleepMinutes = sleepMinutes,
        _activeVolumes = activeVolumes,
        _tick = tick;

  bool _blackoutActive = false;
  bool _sleptOut = false;
  Timer? _sleepTimer;
  Timer? _ramp;
  Map<String, double> _snapshot = const {};
  double _multiplier = 1.0;

  /// 검은 오버레이 표시 여부(true면 화면이 켜지면 안 된다).
  bool get blackoutActive => _blackoutActive;

  /// 슬립 만료로 페이드아웃 완료(사운드 전부 OFF)된 상태.
  bool get sleptOut => _sleptOut;

  /// 페이드 진행도 0.0(시작·원음량) → 1.0(완료·무음). UI/디버그용.
  final ValueNotifier<double> sleepProgress = ValueNotifier<double>(0.0);

  bool get _isFading => _ramp?.isActive ?? false;

  /// 블랙아웃 카운트다운 종료 직후 호출. wakelock 확보 후 슬립 타이머
  /// 시작(0=off면 미시작 → 무한 재생).
  Future<void> enterBlackout() async {
    _blackoutActive = true;
    _sleptOut = false;
    sleepProgress.value = 0.0;
    await _screen.enable();
    _sleepTimer?.cancel();
    final mins = _sleepMinutes();
    if (mins > 0) {
      _sleepTimer = Timer(Duration(minutes: mins), beginFadeOut);
    }
    notifyListeners();
  }

  /// 슬립 타이머 만료 진입점(테스트에서 직접 호출 가능).
  @visibleForTesting
  void beginFadeOut() {
    _snapshot = Map<String, double>.from(_activeVolumes());
    if (_snapshot.isEmpty) {
      _finishSleep();
      return;
    }
    _multiplier = 1.0;
    final steps = (sleepFadeDuration.inMilliseconds / _tick.inMilliseconds)
        .ceil()
        .clamp(1, 100000);
    var i = 0;
    _ramp?.cancel();
    _ramp = Timer.periodic(_tick, (t) {
      i++;
      _multiplier = (1.0 - i / steps).clamp(0.0, 1.0);
      _applyScaled();
      sleepProgress.value = (i / steps).clamp(0.0, 1.0);
      if (i >= steps) {
        t.cancel();
        _ramp = null;
        _finishSleep();
      }
    });
  }

  void _applyScaled() {
    _snapshot.forEach((id, vol) => _audio.setVolume(id, vol * _multiplier));
  }

  Future<void> _finishSleep() async {
    await _audio.stopAll(fadeOut: Duration.zero);
    await _screen.disable();
    _sleptOut = true;
    sleepProgress.value = 1.0;
    // 오버레이 유지(_blackoutActive=true), 앱 종료 금지(SystemNavigator.pop X).
    notifyListeners();
  }

  /// 더블탭(블랙아웃 해제 제스처).
  Future<void> onDoubleTap() async {
    if (_isFading) {
      await _resumeFromFade();
    } else {
      // 페이드 완료 후 / 일반(타이머 대기중) 공통: 블랙아웃 종속 원칙에
      // 따라 대기 타이머만 취소한다. 설정값(sleepMinutes)은 불변.
      _sleepTimer?.cancel();
      _sleepTimer = null;
    }
    _blackoutActive = false;
    await _screen.disable();
    notifyListeners();
  }

  Future<void> _resumeFromFade() async {
    _ramp?.cancel();
    final start = _multiplier;
    final steps = (resumeDuration.inMilliseconds / _tick.inMilliseconds)
        .ceil()
        .clamp(1, 100000);
    var i = 0;
    final done = Completer<void>();
    _ramp = Timer.periodic(_tick, (t) {
      i++;
      _multiplier = (start + (1.0 - start) * (i / steps)).clamp(0.0, 1.0);
      _applyScaled();
      sleepProgress.value = (1.0 - _multiplier).clamp(0.0, 1.0);
      if (i >= steps) {
        t.cancel();
        _ramp = null;
        _multiplier = 1.0;
        _applyScaled();
        sleepProgress.value = 0.0;
        if (!done.isCompleted) done.complete();
      }
    });
    await done.future;
    // 타이머 재무장 안 함(설정 유지 → 다음 enterBlackout서 재시작).
    _sleepTimer?.cancel();
    _sleepTimer = null;
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _ramp?.cancel();
    sleepProgress.dispose();
    super.dispose();
  }
}

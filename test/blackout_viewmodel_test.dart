import 'package:blackout_sound/infrastructure/services/mock_audio_service.dart';
import 'package:blackout_sound/infrastructure/services/mock_screen_wake_service.dart';
import 'package:blackout_sound/presentation/viewmodels/blackout_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

/// Step3 검증 항목을 디바이스 없이 단위 검증. 짧은 duration 주입으로
/// 타이머·페이드·취소·dispose 누수 없음을 결정적으로 테스트한다.
void main() {
  late MockAudioService audio;
  late MockScreenWakeService screen;
  var sleepMinutes = 30;

  Future<void> pump([int ms = 60]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  BlackoutViewModel build() => BlackoutViewModel(
        audio: audio,
        screen: screen,
        sleepMinutes: () => sleepMinutes,
        activeVolumes: () => {'a': 0.5, 'b': 0.7},
        sleepFadeDuration: const Duration(milliseconds: 30),
        resumeDuration: const Duration(milliseconds: 10),
        tick: const Duration(milliseconds: 3),
      );

  setUp(() async {
    audio = MockAudioService();
    screen = MockScreenWakeService();
    sleepMinutes = 30;
    await audio.init();
    await audio.play('a');
    await audio.play('b');
  });

  test('타이머 0(off): 페이드 미발생, 무한 재생 유지', () async {
    sleepMinutes = 0;
    final vm = build();
    await vm.enterBlackout();
    await pump();
    expect(vm.sleptOut, isFalse);
    expect(audio.activeTrackIds, containsAll(<String>['a', 'b']));
    vm.dispose();
  });

  test('만료 → 페이드아웃 → 사운드 OFF, 오버레이 유지', () async {
    final vm = build();
    await vm.enterBlackout();
    vm.beginFadeOut();
    await pump(80);
    expect(vm.sleptOut, isTrue);
    expect(audio.activeTrackIds, isEmpty);
    expect(await screen.isEnabled, isFalse);
    expect(vm.blackoutActive, isTrue);
    expect(vm.sleepProgress.value, 1.0);
    vm.dispose();
  });

  test('페이드 중 더블탭 → 복귀, 사운드 유지, 블랙아웃 해제', () async {
    final vm = build();
    await vm.enterBlackout();
    vm.beginFadeOut();
    await pump(9);
    await vm.onDoubleTap();
    await pump(20);
    expect(vm.blackoutActive, isFalse);
    expect(vm.sleptOut, isFalse);
    expect(audio.activeTrackIds, containsAll(<String>['a', 'b']));
    vm.dispose();
  });

  test('페이드 완료 후 더블탭 → 해제, 사운드 OFF, sleepMinutes 보존', () async {
    final vm = build();
    await vm.enterBlackout();
    vm.beginFadeOut();
    await pump(80); // 완전 완료
    expect(vm.sleptOut, isTrue);
    await vm.onDoubleTap();
    expect(vm.blackoutActive, isFalse);
    expect(audio.activeTrackIds, isEmpty);
    expect(sleepMinutes, 30); // 설정값 불변(보존)
    // 다음 진입 시 새 타이머 정상 시작
    await audio.play('a');
    await vm.enterBlackout();
    expect(vm.blackoutActive, isTrue);
    vm.dispose();
  });

  test('dispose: 타이머 누수 없음(예외 없이 정리)', () async {
    final vm = build();
    await vm.enterBlackout();
    vm.beginFadeOut();
    expect(vm.dispose, returnsNormally);
  });
}

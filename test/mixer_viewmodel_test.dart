import 'package:blackout_sound/infrastructure/services/mock_ad_service.dart';
import 'package:blackout_sound/infrastructure/services/mock_audio_service.dart';
import 'package:blackout_sound/infrastructure/services/mock_screen_wake_service.dart';
import 'package:blackout_sound/infrastructure/services/mock_storage_service.dart';
import 'package:blackout_sound/presentation/viewmodels/blackout_viewmodel.dart';
import 'package:blackout_sound/presentation/viewmodels/mixer_viewmodel.dart';
import 'package:blackout_sound/presentation/viewmodels/settings_viewmodel.dart';
import 'package:blackout_sound/ui/screens/main_screen.dart';
import 'package:blackout_sound/ui/widgets/blackout_button.dart';
import 'package:blackout_sound/ui/widgets/blackout_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 결정 1(즉시 미리듣기) 검증 + BLACKOUT 0트랙 차단.
void main() {
  late MockAudioService audio;
  late MockStorageService storage;

  setUp(() async {
    audio = MockAudioService();
    storage = MockStorageService();
    await audio.init();
    await storage.init();
  });

  String firstId(MixerViewModel m) => m.items.first.id;

  test('toggle ON → audio.play 호출(미리듣기)', () async {
    final m = MixerViewModel(storage: storage, audio: audio);
    final id = firstId(m);
    m.toggleSound(id);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(audio.activeTrackIds, contains(id));
    expect(m.hasEnabledSounds, isTrue);
  });

  test('toggle OFF → audio.pause 호출(즉시 정지)', () async {
    final m = MixerViewModel(storage: storage, audio: audio);
    final id = firstId(m);
    m.toggleSound(id); // ON
    await Future<void>.delayed(const Duration(milliseconds: 10));
    m.toggleSound(id); // OFF
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(audio.activeTrackIds, isNot(contains(id)));
    expect(m.hasEnabledSounds, isFalse);
  });

  testWidgets('MainScreen 렌더 + 초기 상태(0트랙) 검증', (tester) async {
    final mixer = MixerViewModel(storage: storage, audio: audio);
    final settings = SettingsViewModel(storage: storage);
    final blackout = BlackoutViewModel(
      audio: audio,
      screen: MockScreenWakeService(),
      sleepMinutes: () => 0,
      activeVolumes: mixer.enabledVolumes,
    );
    await settings.load();

    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(MaterialApp(
      home: MainScreen(
        mixer: mixer,
        settings: settings,
        blackout: blackout,
        ads: MockAdService(),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 50));

    // 메인 컴포넌트 렌더 확인
    expect(find.byType(BlackoutButton), findsOneWidget);
    expect(find.byType(BlackoutOverlay), findsNothing);
    expect(find.text('BLACKOUT'), findsOneWidget);
    // 0트랙 상태 검증(BLACKOUT 진입 차단 전제)
    expect(mixer.hasEnabledSounds, isFalse);

    mixer.dispose();
    settings.dispose();
    blackout.dispose();
  });
}

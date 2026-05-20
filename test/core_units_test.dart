import 'package:blackout_sound/config/app_config.dart';
import 'package:blackout_sound/domain/models/app_settings.dart';
import 'package:blackout_sound/domain/models/mixer_state.dart';
import 'package:blackout_sound/infrastructure/services/volume_fader.dart';
import 'package:flutter_test/flutter_test.dart';

/// 디바이스/플러그인 무관 순수 로직 검증(오프라인 가능 최대 커버리지).
void main() {
  group('AppConfig fallback', () {
    test('테스트 환경=디버그 → 구글 테스트 ID 반환', () {
      expect(AppConfig.isDebug, isTrue);
      expect(AppConfig.isProduction, isFalse);
      // 비-iOS(VM) → Android 분기, 미주입/디버그 → 테스트 ID
      expect(AppConfig.bannerAdUnitId,
          'ca-app-pub-3940256099942544/6300978111');
      expect(AppConfig.interstitialAdUnitId,
          'ca-app-pub-3940256099942544/1033173712');
      expect(AppConfig.appId, 'ca-app-pub-3940256099942544~3347511713');
    });
  });

  group('AppSettings 직렬화·안전 복구', () {
    test('기본값', () {
      expect(AppSettings.defaults.blackoutSeconds, 10);
      expect(AppSettings.defaults.sleepMinutes, 30);
    });
    test('손상/범위이탈 → 클램프·기본값', () {
      final s = AppSettings.fromJson(
          {'blackoutSeconds': 9999, 'sleepMinutes': 'bad'});
      expect(s.blackoutSeconds, 600); // 0..600 클램프
      expect(s.sleepMinutes, 30); // 파싱 실패 → 기본
    });
    test('round-trip', () {
      const a = AppSettings(blackoutSeconds: 30, sleepMinutes: 60);
      expect(AppSettings.fromJson(a.toJson()), a);
    });
  });

  group('MixerState encode/decode', () {
    test('round-trip + 동등성', () {
      const m = MixerState({'a': 0.4, 'b': 0.9});
      expect(MixerState.decode(m.encode()), m);
    });
    test('손상 문자열 → 빈 상태', () {
      expect(MixerState.decode('}{not json').isEmpty, isTrue);
    });
    test('범위이탈 볼륨 클램프', () {
      final m = MixerState.fromJson({
        'trackVolumes': {'x': 5.0, 'y': -1.0}
      });
      expect(m.trackVolumes['x'], 1.0);
      expect(m.trackVolumes['y'], 0.0);
    });
  });

  group('VolumeFader', () {
    test('from→to 선형 도달', () async {
      final vals = <double>[];
      final f = VolumeFader(vals.add);
      await f.fade(
        from: 0.0,
        to: 1.0,
        duration: const Duration(milliseconds: 30),
        steps: 6,
      );
      expect(vals.first, 0.0);
      expect(vals.last, 1.0);
      expect(f.isFading, isFalse);
    });

    test('cancel → 즉시 정지, Future 정상 완료(행 없음)', () async {
      final f = VolumeFader((_) {});
      final fut = f.fade(
        from: 1.0,
        to: 0.0,
        duration: const Duration(milliseconds: 100),
        steps: 20,
      );
      f.cancel();
      await fut; // 멈추면 안 됨
      expect(f.isFading, isFalse);
    });
  });
}

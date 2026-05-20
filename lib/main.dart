import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:audio_service/audio_service.dart' as bg;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'domain/models/sound_catalog.dart';
import 'infrastructure/services/admob_ad_service.dart';
import 'infrastructure/services/blackout_audio_handler.dart';
import 'infrastructure/services/just_audio_service.dart';
import 'infrastructure/services/shared_prefs_storage_service.dart';
import 'infrastructure/services/wakelock_screen_service.dart';
import 'l10n/strings.dart';
import 'presentation/viewmodels/blackout_viewmodel.dart';
import 'presentation/viewmodels/mixer_viewmodel.dart';
import 'presentation/viewmodels/settings_viewmodel.dart';
import 'ui/screens/main_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BlackoutApp());
}

/// 합성 루트(외부 DI 패키지 금지 — 단순 생성자 주입).
class BlackoutApp extends StatefulWidget {
  const BlackoutApp({super.key});

  @override
  State<BlackoutApp> createState() => _BlackoutAppState();
}

class _BlackoutAppState extends State<BlackoutApp> {
  final _storage = SharedPrefsStorageService();
  final _audio = JustAudioService();
  final _screen = WakelockScreenService();
  final _ad = AdmobAdService();

  late final SettingsViewModel _settings =
      SettingsViewModel(storage: _storage);
  late final MixerViewModel _mixer =
      MixerViewModel(storage: _storage, audio: _audio);
  late final BlackoutViewModel _blackout = BlackoutViewModel(
    audio: _audio,
    screen: _screen,
    sleepMinutes: () => _settings.sleepMinutes,
    activeVolumes: _mixer.enabledVolumes,
  );

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  /// B1: 첫 실행 ATT 요청 → 거부/미지원 분기로 NPA 결정.
  Future<bool> _resolveAtt() async {
    try {
      final s = await AppTrackingTransparency.requestTrackingAuthorization();
      return s != TrackingStatus.authorized &&
          s != TrackingStatus.notSupported;
    } catch (_) {
      return true; // 불명 시 보수적으로 비추적(NPA)
    }
  }

  Future<void> _boot() async {
    Strings.lang =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ko'
            ? 'ko'
            : 'en';
    // 플러그인 초기화 실패가 스플래시 무한 대기로 이어지지 않도록
    // 방어. 어떤 단계가 실패해도 UI는 진입(해당 기능만 비활성).
    try {
      await _storage.init();
      await _audio.init();
      // 9개 트랙 플레이어 미리 생성·자산 로드(토글 시 지연 0).
      await _audio.preloadAll(SoundCatalog.all.map((s) => s.id));
      // audio_service: 전경 서비스 + 단일 묶음 알림 브리지
      final handler = await bg.AudioService.init(
        builder: () => BlackoutAudioHandler(_audio),
        config: const bg.AudioServiceConfig(
          androidNotificationChannelId: 'com.sphinfo.blackout_sound.audio',
          androidNotificationChannelName: 'Blackout Sound',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
      _mixer.attachNotifier(handler);
      await _settings.load();
      await _mixer.loadInitial(); // UI 상태만 복원 — 자동재생 X
      final npa = await _resolveAtt();
      await _ad.initialize(nonPersonalized: npa);
      await _ad.loadInterstitial(); // A1: 미리 백그라운드 로드
    } catch (e, st) {
      debugPrint('boot 경고(무시하고 UI 진입): $e\n$st');
    } finally {
      if (mounted) setState(() => _ready = true);
    }
  }

  @override
  void dispose() {
    _blackout.dispose();
    _mixer.dispose();
    _settings.dispose();
    _audio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Blackout Sound',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('ko'), Locale('en')],
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0A0A0A),
        colorScheme: const ColorScheme.dark(surface: Color(0xFF0A0A0A)),
      ),
      home: _ready
          ? MainScreen(
              mixer: _mixer,
              settings: _settings,
              blackout: _blackout,
              ads: _ad,
            )
          : const _Splash(),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
}

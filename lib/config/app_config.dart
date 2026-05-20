import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// 환경 분기 + AdMob ID 관리(단일 진실원).
///
/// 실 ID는 `--dart-define`으로 주입하고, **릴리즈 + 주입값 존재** 시에만
/// 실 ID를 쓴다. 그 외(디버그/미주입)는 구글 공식 테스트 ID로 자동
/// fallback → 정책 위반(테스트 외 클릭) 및 빌드 사고 방지.
class AppConfig {
  AppConfig._();

  static bool get isProduction => kReleaseMode;
  static bool get isDebug => !kReleaseMode;

  // --dart-define 주입 키 (const 리터럴 필수).
  static const String _bannerA =
      String.fromEnvironment('ADMOB_BANNER_ID_ANDROID');
  static const String _bannerI =
      String.fromEnvironment('ADMOB_BANNER_ID_IOS');
  static const String _interA =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ID_ANDROID');
  static const String _interI =
      String.fromEnvironment('ADMOB_INTERSTITIAL_ID_IOS');
  static const String _appA =
      String.fromEnvironment('ADMOB_APP_ID_ANDROID');
  static const String _appI =
      String.fromEnvironment('ADMOB_APP_ID_IOS');

  // 구글 공식 테스트 ID.
  static const String _tBannerA = 'ca-app-pub-3940256099942544/6300978111';
  static const String _tBannerI = 'ca-app-pub-3940256099942544/2934735716';
  static const String _tInterA = 'ca-app-pub-3940256099942544/1033173712';
  static const String _tInterI = 'ca-app-pub-3940256099942544/4411468910';
  static const String _tAppA = 'ca-app-pub-3940256099942544~3347511713';
  static const String _tAppI = 'ca-app-pub-3940256099942544~1458002511';

  static bool get _isIOS => !kIsWeb && Platform.isIOS;

  static String _pick(
    String envValue,
    String testValue,
  ) =>
      (isProduction && envValue.isNotEmpty) ? envValue : testValue;

  /// 배너 광고 단위 ID(플랫폼 분기).
  static String get bannerAdUnitId => _isIOS
      ? _pick(_bannerI, _tBannerI)
      : _pick(_bannerA, _tBannerA);

  /// 전면 광고 단위 ID(플랫폼 분기).
  static String get interstitialAdUnitId => _isIOS
      ? _pick(_interI, _tInterI)
      : _pick(_interA, _tInterA);

  /// AdMob 앱 ID(Manifest/Info.plist 주입용 — Step5 참조).
  static String get appId =>
      _isIOS ? _pick(_appI, _tAppI) : _pick(_appA, _tAppA);
}

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../config/app_config.dart';
import 'ad_service.dart';
import 'admob_banner.dart';

/// google_mobile_ads 실구현. 모든 경로는 실패·미준비·네트워크 부재에도
/// 앱을 막지 않는다(try/catch + 안전 반환).
class AdmobAdService implements AdService {
  bool _npa = false;
  InterstitialAd? _interstitial;
  bool _ready = false;

  AdRequest get _req => AdRequest(nonPersonalizedAds: _npa);

  @override
  Future<void> initialize({bool nonPersonalized = false}) async {
    _npa = nonPersonalized;
    try {
      await MobileAds.instance.initialize();
    } catch (_) {
      // 초기화 실패해도 앱은 정상 동작
    }
  }

  @override
  Widget bannerAd() =>
      AdmobBanner(adUnitId: AppConfig.bannerAdUnitId, request: _req);

  @override
  Future<void> loadInterstitial() async {
    if (_ready) return;
    try {
      await InterstitialAd.load(
        adUnitId: AppConfig.interstitialAdUnitId,
        request: _req,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            _interstitial = ad;
            _ready = true;
          },
          onAdFailedToLoad: (_) {
            _interstitial = null;
            _ready = false;
          },
        ),
      );
    } catch (_) {
      _ready = false;
    }
  }

  @override
  bool get isInterstitialReady => _ready && _interstitial != null;

  /// A1: 준비됐으면 표시하고 **사용자가 닫을 때** Future 완료.
  /// 미준비면 즉시 false → 호출측은 카운트다운으로 진행.
  @override
  Future<bool> showInterstitialIfReady() async {
    final ad = _interstitial;
    if (!_ready || ad == null) return false;
    final done = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _interstitial = null;
        _ready = false;
        if (!done.isCompleted) done.complete(true);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _interstitial = null;
        _ready = false;
        if (!done.isCompleted) done.complete(false);
      },
    );
    try {
      await ad.show();
    } catch (_) {
      if (!done.isCompleted) done.complete(false);
    }
    return done.future;
  }

  @override
  Future<void> dismissInterstitial() async {
    // A1 채택: SDK가 강제 닫기를 지원하지 않음. 사용자 닫기 후 진행하므로
    // 별도 동작 불필요(no-op). 정책상 자동 닫기 미사용.
  }
}

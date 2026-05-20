import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';

import 'ad_service.dart';

/// no-op Mock(테스트/광고 비활성 실행용). 광고를 그리지 않으며 모든
/// 메서드는 안전 동작 + 로그. 앱은 광고 없이도 정상 동작한다.
class MockAdService implements AdService {
  static const String _tag = 'MockAdService';

  void _log(String m) => developer.log(m, name: _tag);

  @override
  Future<void> initialize({bool nonPersonalized = false}) async {
    _log('initialize(npa=$nonPersonalized) — no-op');
  }

  @override
  Widget bannerAd() => const SizedBox.shrink(); // 높이 0 collapse

  @override
  Future<void> loadInterstitial() async => _log('loadInterstitial — no-op');

  @override
  Future<bool> showInterstitialIfReady() async {
    _log('showInterstitialIfReady → false(미준비)');
    return false;
  }

  @override
  Future<void> dismissInterstitial() async =>
      _log('dismissInterstitial — no-op');

  @override
  bool get isInterstitialReady => false;
}

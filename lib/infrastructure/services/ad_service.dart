import 'package:flutter/widgets.dart';

/// 광고 서비스 추상화(레이어 규칙: UI/VM은 이 interface에만 의존).
///
/// **모든 메서드는 로드 실패·미준비·네트워크 부재에도 앱 동작을 막지
/// 않는다**(안전 fallback). 구현체: `admob_ad_service.dart`(실),
/// `mock_ad_service.dart`(no-op·테스트).
abstract interface class AdService {
  /// SDK 초기화. [nonPersonalized]=true면 비추적 광고(NPA)로 요청한다
  /// (ATT 거부/미동의 시).
  Future<void> initialize({bool nonPersonalized = false});

  /// 배너 위젯. 미로드 시 높이 0으로 collapse(빈 공간 점유 X).
  Widget bannerAd();

  /// 전면 광고 백그라운드 로드(표시는 [showInterstitialIfReady]).
  Future<void> loadInterstitial();

  /// 준비됐으면 전면 광고 표시. 표시 성공 여부 반환(미준비=false).
  Future<bool> showInterstitialIfReady();

  /// 표시 중인 전면 광고 닫기 시도(가능한 경우).
  Future<void> dismissInterstitial();

  /// 전면 광고 표시 준비 완료 여부.
  bool get isInterstitialReady;
}

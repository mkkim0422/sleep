import '../domain/models/sound_item.dart';

/// 정적 다국어 문자열(ko/en). 정식 ARB 다국어는 추후 단계
/// (지금은 over-engineering 회피). 외부 패키지 없음.
class Strings {
  Strings._();

  /// 현재 언어. 시작 시 플랫폼 로케일로 main에서 1회 설정.
  static String lang = 'ko';

  static const Map<String, Map<String, String>> _t = {
    'appTitle': {'ko': '블랙아웃 사운드', 'en': 'Blackout Sound'},
    'blackout': {'ko': 'BLACKOUT 실행', 'en': 'Start BLACKOUT'},
    'settings': {'ko': '설정', 'en': 'Settings'},
    'catSleep': {'ko': '수면', 'en': 'Sleep'},
    'catFocus': {'ko': '집중', 'en': 'Focus'},
    'catLife': {'ko': '육아·생활', 'en': 'Life'},
    'countdown': {'ko': '블랙아웃 카운트다운', 'en': 'Blackout countdown'},
    'sleepTimer': {'ko': '슬립 타이머', 'en': 'Sleep timer'},
    'off': {'ko': '끄기', 'en': 'Off'},
    'licenses': {'ko': '라이선스 및 출처', 'en': 'Licenses & Credits'},
    'licensesSoon': {'ko': '다음 단계에서 제공', 'en': 'Coming next step'},
    'sec': {'ko': '초', 'en': 's'},
    'min': {'ko': '분', 'en': 'min'},
    'volume': {'ko': '볼륨', 'en': 'Volume'},
    'nowPlaying': {
      'ko': '블랙아웃 사운드 재생 중',
      'en': 'Blackout Sound playing',
    },
    'selectOne': {
      'ko': '재생할 사운드를 1개 이상 선택하세요',
      'en': 'Select at least one sound',
    },
  };

  static String t(String key) => _t[key]?[lang] ?? _t[key]?['en'] ?? key;

  static String category(SoundCategory c) {
    switch (c) {
      case SoundCategory.sleep:
        return t('catSleep');
      case SoundCategory.focus:
        return t('catFocus');
      case SoundCategory.life:
        return t('catLife');
    }
  }
}

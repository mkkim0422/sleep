import 'sound_item.dart';

/// MVP 8종 사운드 정적 카탈로그(단일 진실원).
///
/// 실 자산: `assets/sounds/<id>.ogg` (Wikimedia Commons CC0/PD/CC-BY).
/// 라이선스·출처: `assets/licenses/credits.json`.
/// 카테고리: sleep(수면)·focus(집중)·life(육아·생활).
class SoundCatalog {
  SoundCatalog._();

  static SoundItem _s(
    String id,
    SoundCategory cat,
    String ko,
    String en,
    String emoji,
    double vol,
  ) =>
      SoundItem(
        id: id,
        category: cat,
        names: {'ko': ko, 'en': en},
        emoji: emoji,
        filePath: 'assets/sounds/$id.ogg',
        defaultVolume: vol,
      );

  static final List<SoundItem> all = [
    // Sleep
    _s('sleep_rain_tent', SoundCategory.sleep,
        '텐트 위 빗소리', 'Rain on Tent', '⛺', 0.70),
    _s('sleep_waves', SoundCategory.sleep,
        '잔잔한 파도 소리', 'Calm Waves', '🌊', 0.70),
    _s('sleep_fire', SoundCategory.sleep,
        '화롯불 장작', 'Campfire', '🔥', 0.60),
    _s('sleep_wind', SoundCategory.sleep,
        '솔숲 바람', 'Pine Forest Wind', '🌲', 0.50),
    _s('sleep_light_rain', SoundCategory.sleep,
        '가벼운 비', 'Light Rain', '☔', 0.60),
    _s('sleep_whale', SoundCategory.sleep,
        '고래 노래', 'Whale Song', '🐳', 0.50),
    _s('sleep_train', SoundCategory.sleep,
        '야간 기차', 'Night Train', '🚂', 0.55),
    _s('sleep_mcsq_deep', SoundCategory.sleep,
        '꿀잠모드', 'Deep Sleep (Binaural)', '💤', 0.40),
    _s('sleep_temple', SoundCategory.sleep,
        '절 목탁', 'Temple Mokugyo', '🛕', 0.55),
    _s('sleep_singing_bowl', SoundCategory.sleep,
        '싱잉볼 명상', 'Singing Bowl', '🔔', 0.45),
    _s('sleep_heavy_rain', SoundCategory.sleep,
        '폭우', 'Heavy Rain', '🌧️', 0.55),
    _s('sleep_eaves_drip', SoundCategory.sleep,
        '처마 빗물', 'Water Drops', '💧', 0.50),
    // Focus
    _s('focus_cafe_rain', SoundCategory.focus,
        '비 오는 날 카페', 'Café in Rain', '☕', 0.60),
    _s('focus_library', SoundCategory.focus,
        '아날로그 도서관', 'Quiet Library', '📚', 0.60),
    _s('focus_thunder', SoundCategory.focus,
        '멀리서 천둥', 'Distant Thunder', '⛈️', 0.50),
    _s('focus_clock', SoundCategory.focus,
        '시계 똑딱', 'Clock Ticking', '⏰', 0.40),
    _s('focus_stream', SoundCategory.focus,
        '시냇물', 'Stream', '💧', 0.60),
    _s('focus_birds', SoundCategory.focus,
        '새벽 숲 새소리', 'Dawn Chorus', '🐦', 0.50),
    _s('focus_mcsq_beta', SoundCategory.focus,
        '집중력향상', 'Focus Boost (Binaural)', '🧠', 0.40),
    _s('focus_keyboard', SoundCategory.focus,
        '키보드 타자', 'Keyboard Typing', '⌨️', 0.45),
    _s('focus_fountain', SoundCategory.focus,
        '물 흐르는 소리', 'Waterfall', '💦', 0.55),
    // Life
    _s('life_hairdryer', SoundCategory.life,
        '백색소음', 'White Noise', '💨', 0.40),
    _s('life_heartbeat', SoundCategory.life,
        '심장박동', 'Heartbeat', '💗', 0.50),
    _s('life_cat', SoundCategory.life,
        '고양이 골골', 'Cat Purring', '🐱', 0.50),
    _s('life_shower', SoundCategory.life,
        '샤워 물소리', 'Shower', '🚿', 0.50),
    _s('life_frogs', SoundCategory.life,
        '여름밤 개구리', 'Frog Chorus', '🐸', 0.55),
    _s('life_subway', SoundCategory.life,
        '지하철 객차', 'Subway Train', '🚇', 0.50),
    _s('life_spaceship', SoundCategory.life,
        '우주선 엔진', 'Spaceship Hum', '🛸', 0.45),
  ];

  /// id로 단건 조회(없으면 null).
  static SoundItem? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// 카테고리별 필터.
  static List<SoundItem> byCategory(SoundCategory c) =>
      all.where((s) => s.category == c).toList(growable: false);

  /// 오디오 엔진용 자산 경로 해석(미존재 id는 규칙 기반 fallback).
  static String pathFor(String id) =>
      byId(id)?.filePath ?? 'assets/sounds/$id.ogg';
}

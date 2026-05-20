/// 사운드 분류 — 제품 택소노미(수면/집중/생활).
/// Phase1의 nature/rain/... 임시값을 Phase2 실제 spec(sleep/focus/life)으로 교체.
enum SoundCategory { sleep, focus, life }

/// 재생 가능한 단일 사운드 트랙을 표현하는 불변 도메인 모델.
///
/// **순수 Dart**(Flutter import 없음) — 영속화·테스트 가능. Phase1의
/// `IconData icon`은 이모지 String으로, `String name`은 다국어 Map으로
/// 교체해 도메인 순수성을 회복했다(Phase1 V4 해소).
///
/// 멀티트랙 믹싱 전제이므로 [volume]/[isPlaying]은 트랙별 독립이다.
class SoundItem {
  /// 트랙/자산 식별자. 오디오 서비스 키이자 자산 파일명 어간.
  final String id;

  /// 제품 분류.
  final SoundCategory category;

  /// 다국어 표시명. 최소 'ko'/'en' 보유, 키 추가만으로 언어 확장 가능.
  final Map<String, String> names;

  /// UI 표시 이모지(예: '🌧️').
  final String emoji;

  /// 자산 경로(단일 진실원). 예: 'assets/sounds/sleep_tent_rain.m4a'.
  final String filePath;

  /// 사운드 특성에 맞춘 권장 기본 볼륨(0.0~1.0).
  final double defaultVolume;

  /// 현재 트랙 볼륨(0.0~1.0). 미지정 시 [defaultVolume].
  final double volume;

  /// 현재 재생 중 여부.
  final bool isPlaying;

  SoundItem({
    required this.id,
    required this.category,
    required this.names,
    required this.emoji,
    required this.filePath,
    this.defaultVolume = 0.5,
    double? volume,
    this.isPlaying = false,
  }) : volume = ((volume ?? defaultVolume).clamp(0.0, 1.0)).toDouble();

  /// [lang] 우선, 없으면 'en' → 첫 값 순으로 표시명 반환.
  String displayName([String lang = 'ko']) =>
      names[lang] ?? names['en'] ?? names.values.first;

  /// 불변 갱신. 런타임 상태(volume/isPlaying) 변경에 주로 사용.
  SoundItem copyWith({double? volume, bool? isPlaying}) {
    return SoundItem(
      id: id,
      category: category,
      names: names,
      emoji: emoji,
      filePath: filePath,
      defaultVolume: defaultVolume,
      volume: volume ?? this.volume,
      isPlaying: isPlaying ?? this.isPlaying,
    );
  }

  /// 동등성은 식별자 + 런타임 상태로 판정한다. 정적 카탈로그 메타
  /// (names/emoji/filePath)는 [id]에 종속되므로 Map 심층 비교를 회피한다.
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SoundItem &&
        other.id == id &&
        other.category == category &&
        other.volume == volume &&
        other.isPlaying == isPlaying;
  }

  @override
  int get hashCode => Object.hash(id, category, volume, isPlaying);

  @override
  String toString() =>
      'SoundItem(id: $id, category: ${category.name}, '
      'volume: $volume, isPlaying: $isPlaying)';
}

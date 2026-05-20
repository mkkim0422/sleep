/// 사용자 앱 설정을 표현하는 불변 도메인 모델.
///
/// 디바이스 저장소에 영속화되므로 **순수 Dart**로 유지하고
/// (Flutter import 금지) JSON 직렬화를 제공한다.
class AppSettings {
  /// 무입력 후 화면을 암전시키기까지의 대기 시간(초).
  /// 0이면 즉시 암전. 허용 범위 0 ~ 600.
  final int blackoutSeconds;

  /// 자동 정지(슬립) 타이머(분). 0이면 슬립 타이머 비활성.
  /// 허용 범위 0 ~ 1440.
  final int sleepMinutes;

  const AppSettings({
    this.blackoutSeconds = 10,
    this.sleepMinutes = 30,
  });

  /// 신규 사용자 / 저장값 부재 시 사용하는 기본 설정.
  static const AppSettings defaults = AppSettings();

  /// 불변 갱신. 변경할 필드만 지정한다.
  AppSettings copyWith({
    int? blackoutSeconds,
    int? sleepMinutes,
  }) {
    return AppSettings(
      blackoutSeconds: blackoutSeconds ?? this.blackoutSeconds,
      sleepMinutes: sleepMinutes ?? this.sleepMinutes,
    );
  }

  /// 저장소 직렬화용 맵.
  Map<String, dynamic> toJson() => {
        'blackoutSeconds': blackoutSeconds,
        'sleepMinutes': sleepMinutes,
      };

  /// 저장소 역직렬화. 손상/누락 값은 기본값으로 안전 복구한다.
  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      blackoutSeconds: _asInt(
        json['blackoutSeconds'],
        defaults.blackoutSeconds,
        min: 0,
        max: 600,
      ),
      sleepMinutes: _asInt(
        json['sleepMinutes'],
        defaults.sleepMinutes,
        min: 0,
        max: 1440,
      ),
    );
  }

  static int _asInt(
    Object? value,
    int fallback, {
    required int min,
    required int max,
  }) {
    final parsed = value is int
        ? value
        : value is num
            ? value.toInt()
            : int.tryParse('$value');
    if (parsed == null) return fallback;
    return parsed.clamp(min, max);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AppSettings &&
        other.blackoutSeconds == blackoutSeconds &&
        other.sleepMinutes == sleepMinutes;
  }

  @override
  int get hashCode => Object.hash(blackoutSeconds, sleepMinutes);

  @override
  String toString() =>
      'AppSettings(blackoutSeconds: $blackoutSeconds, '
      'sleepMinutes: $sleepMinutes)';
}

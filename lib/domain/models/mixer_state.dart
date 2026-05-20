import 'dart:convert';

/// 마지막 믹서 상태(영속화용, **순수 Dart**).
///
/// [trackVolumes]에 키가 존재 = 그 트랙이 켜져 있었음, 값 = 해당 볼륨.
/// 복원은 **UI 상태 전용**이며 자동 재생을 의미하지 않는다(재생은 사용자가
/// BLACKOUT을 눌렀을 때만 — 정책은 ViewModel에서 강제).
class MixerState {
  final Map<String, double> trackVolumes;

  const MixerState(this.trackVolumes);

  factory MixerState.empty() => const MixerState({});

  bool get isEmpty => trackVolumes.isEmpty;

  /// 켜져 있던 사운드 id 목록(복원 시 UI 토글 ON 표시용).
  Iterable<String> get activeIds => trackVolumes.keys;

  Map<String, dynamic> toJson() =>
      {'trackVolumes': Map<String, double>.from(trackVolumes)};

  /// 손상·범위이탈 값은 안전 복구한다(앱 크래시 방지).
  factory MixerState.fromJson(Map<String, dynamic> json) {
    final raw = json['trackVolumes'];
    final out = <String, double>{};
    if (raw is Map) {
      raw.forEach((k, v) {
        final d = v is num ? v.toDouble() : double.tryParse('$v');
        if (d != null) out['$k'] = d.clamp(0.0, 1.0).toDouble();
      });
    }
    return MixerState(out);
  }

  String encode() => jsonEncode(toJson());

  factory MixerState.decode(String s) {
    try {
      final m = jsonDecode(s);
      if (m is Map<String, dynamic>) return MixerState.fromJson(m);
    } catch (_) {
      // 손상된 저장값 → 빈 상태로 안전 복구
    }
    return MixerState.empty();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! MixerState) return false;
    if (other.trackVolumes.length != trackVolumes.length) return false;
    for (final e in trackVolumes.entries) {
      if (other.trackVolumes[e.key] != e.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAllUnordered(
      trackVolumes.entries.map((e) => Object.hash(e.key, e.value)));

  @override
  String toString() => 'MixerState(${trackVolumes.length} tracks)';
}

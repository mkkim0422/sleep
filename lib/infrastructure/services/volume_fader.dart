import 'dart:async';

/// 단일 트랙 볼륨을 [from]→[to]로 [duration] 동안 선형 보간하며
/// [apply] 콜백으로 적용하는 페이더. SRP: 페이드 산술만 책임진다.
///
/// 같은 인스턴스에서 새 [fade] 호출 시 진행 중 페이드는 자동 취소된다.
class VolumeFader {
  /// 보간된 볼륨(0.0~1.0)을 실제 플레이어에 적용하는 콜백.
  final void Function(double volume) apply;

  Timer? _timer;
  Completer<void>? _completer;

  VolumeFader(this.apply);

  /// 페이드가 진행 중인지 여부.
  bool get isFading => _timer?.isActive ?? false;

  /// [from]에서 [to]까지 [steps]단계로 선형 페이드. 반환 Future는
  /// 완료 또는 [cancel] 시 정상 완료된다.
  Future<void> fade({
    required double from,
    required double to,
    required Duration duration,
    int steps = 20,
  }) {
    cancel();
    final completer = Completer<void>();
    _completer = completer;

    if (duration <= Duration.zero || steps <= 0) {
      apply(to.clamp(0.0, 1.0));
      completer.complete();
      _completer = null;
      return completer.future;
    }

    final stepMs = (duration.inMilliseconds / steps).ceil();
    final delta = (to - from) / steps;
    var i = 0;
    apply(from.clamp(0.0, 1.0));

    _timer = Timer.periodic(Duration(milliseconds: stepMs), (t) {
      i++;
      final v = (i >= steps) ? to : from + delta * i;
      apply(v.clamp(0.0, 1.0));
      if (i >= steps) {
        t.cancel();
        if (!completer.isCompleted) completer.complete();
        _completer = null;
      }
    });
    return completer.future;
  }

  /// 진행 중 페이드를 즉시 중단한다(목표값 미적용). 반환 중이던
  /// Future는 정상 완료 처리되어 await 측이 멈추지 않는다.
  void cancel() {
    _timer?.cancel();
    _timer = null;
    final c = _completer;
    if (c != null && !c.isCompleted) c.complete();
    _completer = null;
  }
}

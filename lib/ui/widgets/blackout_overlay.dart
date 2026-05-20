import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../presentation/viewmodels/blackout_viewmodel.dart';

/// 전체 화면 블랙아웃 오버레이.
///
/// 단계: 카운트다운(중앙 큰 숫자) → 완전 검정(#000000, **광고 없음**).
/// 더블탭만 해제(다른 제스처 무시). VM의 blackoutActive=false 감지 시 pop.
class BlackoutOverlay extends StatefulWidget {
  final BlackoutViewModel blackout;
  final int countdownSeconds;

  const BlackoutOverlay({
    super.key,
    required this.blackout,
    required this.countdownSeconds,
  });

  @override
  State<BlackoutOverlay> createState() => _BlackoutOverlayState();
}

class _BlackoutOverlayState extends State<BlackoutOverlay> {
  late int _count = widget.countdownSeconds;
  Timer? _cd;
  bool _black = false;

  @override
  void initState() {
    super.initState();
    widget.blackout.addListener(_onVm);
    _startCountdown();
  }

  void _startCountdown() {
    if (_count <= 0) {
      _enterBlack();
      return;
    }
    _cd = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_count <= 1) {
        t.cancel();
        _enterBlack();
      } else {
        setState(() => _count--);
      }
    });
  }

  Future<void> _enterBlack() async {
    // 사운드는 메인 화면 토글 시 이미 재생 중(미리듣기 계약).
    if (mounted) setState(() => _black = true);
    await widget.blackout.enterBlackout();
  }

  void _onVm() {
    if (!widget.blackout.blackoutActive && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _cd?.cancel();
    widget.blackout.removeListener(_onVm);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: widget.blackout.onDoubleTap,
      child: ColoredBox(
        color: const Color(0xFF000000),
        child: SizedBox.expand(
          child: _black
              ? _debugProgress()
              : Center(
                  child: Text(
                    '$_count',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 72,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  /// 페이드 진행 표시는 **디버그 모드만**(릴리즈는 완전 검정).
  Widget _debugProgress() {
    if (!kDebugMode) return const SizedBox.expand();
    return ValueListenableBuilder<double>(
      valueListenable: widget.blackout.sleepProgress,
      builder: (_, v, _) => Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'fade ${(v * 100).toStringAsFixed(0)}%',
            style: const TextStyle(color: Color(0x33FFFFFF)),
          ),
        ),
      ),
    );
  }
}

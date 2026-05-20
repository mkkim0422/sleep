import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../presentation/viewmodels/blackout_viewmodel.dart';
import '../theme/blackout_theme.dart';

/// 카운트다운 → 완전 검정 오버레이. 호흡 스케일 + 그라디언트 텍스트.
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

class _BlackoutOverlayState extends State<BlackoutOverlay>
    with SingleTickerProviderStateMixin {
  late int _count = widget.countdownSeconds;
  Timer? _cd;
  bool _black = false;
  late final AnimationController _breath = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
    widget.blackout.addListener(_onVm);
    _startCountdown();
  }

  void _startCountdown() {
    if (_count <= 0) {
      _enterBlack();
      return;
    }
    _cd = Timer.periodic(const Duration(seconds: 1), (t) {
      HapticFeedback.lightImpact();
      if (_count <= 1) {
        t.cancel();
        _enterBlack();
      } else {
        setState(() => _count--);
      }
    });
  }

  Future<void> _enterBlack() async {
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
    _breath.dispose();
    widget.blackout.removeListener(_onVm);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: widget.blackout.onDoubleTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOut,
        color: _black ? const Color(0xFF000000) : null,
        child: SizedBox.expand(
          child: _black ? _debugProgress() : _countdownView(),
        ),
      ),
    );
  }

  Widget _countdownView() {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: BlackoutTheme.backgroundGradient,
      ),
      child: SafeArea(
        child: Center(
          child: AnimatedBuilder(
            animation: _breath,
            builder: (_, _) {
              final scale = 1.0 + 0.05 * _breath.value;
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '잠시 후 블랙아웃',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 15,
                      letterSpacing: 3,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Transform.scale(
                    scale: scale,
                    child: ShaderMask(
                      shaderCallback: (rect) => BlackoutTheme
                          .blackoutButtonGradient
                          .createShader(rect),
                      child: Text(
                        '$_count',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 140,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -4,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    '눈을 감고 호흡에 집중하세요',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '깰 때는 더블탭',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.25),
                      fontSize: 11,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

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
            style: const TextStyle(color: Color(0x22FFFFFF)),
          ),
        ),
      ),
    );
  }
}

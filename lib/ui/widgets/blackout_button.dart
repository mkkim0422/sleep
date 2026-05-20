import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/blackout_theme.dart';

/// 히어로 BLACKOUT 버튼 — 그라디언트 + 호흡 글로우 + 스케일 햅틱.
class BlackoutButton extends StatefulWidget {
  final VoidCallback onPressed;
  final String label;
  final IconData? icon;
  const BlackoutButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon = Icons.dark_mode_outlined,
  });

  @override
  State<BlackoutButton> createState() => _BlackoutButtonState();
}

class _BlackoutButtonState extends State<BlackoutButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  )..repeat(reverse: true);
  bool _pressed = false;

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        HapticFeedback.mediumImpact();
        widget.onPressed();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (_, _) {
            final glow = 0.30 + 0.30 * _pulse.value;
            return Container(
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: BlackoutTheme.blackoutButtonGradient,
                boxShadow: [
                  BoxShadow(
                    color: BlackoutTheme.primary.withValues(alpha: glow),
                    blurRadius: 32,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: Colors.white, size: 22),
                      const SizedBox(width: 10),
                    ],
                    Text(
                      widget.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

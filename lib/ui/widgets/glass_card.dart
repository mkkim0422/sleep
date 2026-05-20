import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/blackout_theme.dart';

/// 글라스모피즘 카드 — BackdropFilter 블러 + semi-transparent + 옵션 글로우.
/// 2026 트렌드: 규율 있는 글라스(overlay·media control에 surgical 사용).
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color? glowColor;
  final double blur;

  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.glowColor,
    this.blur = 18,
  });

  @override
  Widget build(BuildContext context) {
    final glow = glowColor;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: glow == null
            ? null
            : [
                BoxShadow(
                  color: glow.withValues(alpha: 0.35),
                  blurRadius: 28,
                  spreadRadius: 1,
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: BlackoutTheme.surfaceGlass,
              borderRadius: borderRadius,
              border: Border.all(color: BlackoutTheme.borderGlass, width: 0.7),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

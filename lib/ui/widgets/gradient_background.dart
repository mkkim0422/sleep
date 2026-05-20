import 'package:flutter/material.dart';

import '../theme/blackout_theme.dart';

/// 풀스크린 다크 그라디언트 배경.
class GradientBackground extends StatelessWidget {
  final Widget child;
  const GradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: BlackoutTheme.backgroundGradient,
      ),
      child: child,
    );
  }
}

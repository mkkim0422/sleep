import 'package:flutter/material.dart';

import '../theme/blackout_theme.dart';

/// 활성 사운드 표시용 호흡 펄스. AnimationController는 initState에서 항상
/// 생성하고 active 토글에 따라 start/stop만 한다(late final + 미사용 시
/// dispose 단계에서 안전하지 않은 ancestor lookup 회피).
class ActivePulse extends StatefulWidget {
  final bool active;
  final Color color;
  final double size;
  const ActivePulse({
    super.key,
    required this.active,
    this.color = BlackoutTheme.secondary,
    this.size = 8,
  });

  @override
  State<ActivePulse> createState() => _ActivePulseState();
}

class _ActivePulseState extends State<ActivePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    if (widget.active) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(ActivePulse old) {
    super.didUpdateWidget(old);
    if (widget.active && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final t = _c.value;
        final s = widget.size * (1.0 + 0.4 * t);
        return Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: 0.5 + 0.4 * (1 - t)),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.6 * (1 - t)),
                blurRadius: 8 + 4 * t,
              ),
            ],
          ),
        );
      },
    );
  }
}

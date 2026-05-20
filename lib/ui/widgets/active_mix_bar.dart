import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/blackout_theme.dart';

/// 현재 재생 중인 사운드 N개를 보여주는 상단 인디케이터.
/// 0개면 자체적으로 숨김. 정지 버튼으로 모두 끄기.
class ActiveMixBar extends StatelessWidget {
  final List<String> activeEmojis;
  final VoidCallback onStopAll;

  const ActiveMixBar({
    super.key,
    required this.activeEmojis,
    required this.onStopAll,
  });

  @override
  Widget build(BuildContext context) {
    final n = activeEmojis.length;
    if (n == 0) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: BlackoutTheme.primary.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: BlackoutTheme.primary.withValues(alpha: 0.45),
          width: 0.8,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: BlackoutTheme.secondary,
              boxShadow: [
                BoxShadow(color: BlackoutTheme.secondary, blurRadius: 6),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '재생 중 $n',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              activeEmojis.take(6).join(' '),
              style: const TextStyle(fontSize: 16),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            tooltip: '모두 끄기',
            icon: const Icon(Icons.stop_circle_outlined, size: 22),
            color: Colors.white.withValues(alpha: 0.85),
            onPressed: () {
              HapticFeedback.lightImpact();
              onStopAll();
            },
          ),
        ],
      ),
    );
  }
}

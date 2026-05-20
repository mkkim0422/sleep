import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/blackout_theme.dart';

/// 모던 세그먼티드 셀렉터 — 선택 시 그라디언트 칩 + 햅틱.
class CategorySegmented<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final ValueChanged<T> onSelect;
  final String Function(T) label;
  final String Function(T) emoji;

  const CategorySegmented({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelect,
    required this.label,
    required this.emoji,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: BlackoutTheme.surfaceGlass,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: BlackoutTheme.borderGlass, width: 0.6),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (v != selected) {
                    HapticFeedback.selectionClick();
                    onSelect(v);
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    gradient: v == selected
                        ? BlackoutTheme.primaryGradient
                        : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(emoji(v), style: const TextStyle(fontSize: 17)),
                      const SizedBox(width: 6),
                      Text(
                        label(v),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: v == selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: v == selected
                              ? Colors.white
                              : BlackoutTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

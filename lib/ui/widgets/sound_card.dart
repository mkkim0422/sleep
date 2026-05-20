import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/sound_item.dart';
import '../../l10n/strings.dart';
import '../theme/blackout_theme.dart';
import 'active_pulse.dart';
import 'glass_card.dart';

/// 글라스모피즘 사운드 카드 — 활성 시 글로우, 펄스, 볼륨 슬라이더 노출.
class SoundCard extends StatelessWidget {
  final SoundItem item;
  final ValueChanged<bool> onToggle;
  final ValueChanged<double> onVolume;

  const SoundCard({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onVolume,
  });

  @override
  Widget build(BuildContext context) {
    final active = item.isPlaying;
    final name = item.displayName(Strings.lang);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          onToggle(!active);
        },
        child: GlassCard(
          glowColor: active ? BlackoutTheme.primary : null,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _EmojiBox(emoji: item.emoji, active: active),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ActivePulse(active: active),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          active ? '재생 중' : '눌러서 켜기',
                          style: TextStyle(
                            color: active
                                ? BlackoutTheme.secondary
                                : BlackoutTheme.textTertiary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    label: name,
                    toggled: active,
                    child: Switch(value: active, onChanged: onToggle),
                  ),
                ],
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: active
                    ? Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 8),
                            overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 18),
                          ),
                          child: Slider(
                            value: item.volume.clamp(0.0, 1.0),
                            onChanged: onVolume,
                          ),
                        ),
                      )
                    : const SizedBox(width: double.infinity, height: 0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmojiBox extends StatelessWidget {
  final String emoji;
  final bool active;
  const _EmojiBox({required this.emoji, required this.active});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        gradient: active ? BlackoutTheme.primaryGradient : null,
        color: active ? null : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active
              ? Colors.transparent
              : BlackoutTheme.borderGlass,
          width: 0.6,
        ),
      ),
      alignment: Alignment.center,
      child: Text(emoji, style: const TextStyle(fontSize: 28)),
    );
  }
}

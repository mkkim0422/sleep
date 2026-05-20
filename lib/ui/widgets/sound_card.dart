import 'package:flutter/material.dart';

import '../../domain/models/sound_item.dart';
import '../../l10n/strings.dart';

/// 사운드 카드: 이모지 + 표시명 + 토글 + 볼륨 슬라이더.
/// 토글 OFF면 슬라이더 비활성. 로직 없음(콜백 위임 — SRP).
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
    final enabled = item.isPlaying;
    final name = item.displayName(Strings.lang);
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(item.emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                Semantics(
                  label: name,
                  toggled: enabled,
                  child: Switch(value: enabled, onChanged: onToggle),
                ),
              ],
            ),
            Semantics(
              label: '${Strings.t('volume')} $name',
              child: Slider(
                value: item.volume.clamp(0.0, 1.0),
                onChanged: enabled ? onVolume : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

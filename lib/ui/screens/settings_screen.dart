import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../infrastructure/services/ad_service.dart';
import '../../l10n/strings.dart';
import '../../presentation/viewmodels/settings_viewmodel.dart';
import '../theme/blackout_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/gradient_background.dart';

/// 글라스 섹션 + 그라디언트 pill 셀렉터로 재구성된 설정 화면.
class SettingsScreen extends StatelessWidget {
  final SettingsViewModel settings;
  final AdService ads;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.ads,
  });

  static const List<int> _countdown = [10, 30, 60];
  static const List<int> _sleep = [0, 30, 60, 120];

  String _cd(int s) => s < 60 ? '$s${Strings.t('sec')}' : '${s ~/ 60}${Strings.t('min')}';
  String _sl(int m) => m == 0 ? Strings.t('off') : '$m${Strings.t('min')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(Strings.t('settings')),
      ),
      body: GradientBackground(
        child: ListenableBuilder(
          listenable: settings,
          builder: (_, _) {
            return ListView(
              padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 72, 16, 24),
              children: [
                _SectionCard(
                  title: Strings.t('countdown'),
                  icon: Icons.hourglass_top_outlined,
                  child: _PillSelector<int>(
                    values: _countdown,
                    selected: settings.blackoutSeconds,
                    label: _cd,
                    onSelect: (v) {
                      HapticFeedback.selectionClick();
                      settings.setBlackoutSeconds(v);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: Strings.t('sleepTimer'),
                  icon: Icons.bedtime_outlined,
                  child: _PillSelector<int>(
                    values: _sleep,
                    selected: settings.sleepMinutes,
                    label: _sl,
                    onSelect: (v) {
                      HapticFeedback.selectionClick();
                      settings.setSleepMinutes(v);
                    },
                  ),
                ),
                const SizedBox(height: 16),
                _SectionCard(
                  title: Strings.t('licenses'),
                  icon: Icons.description_outlined,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    child: Text(
                      Strings.t('licensesSoon'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ads.bannerAd(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: BlackoutTheme.secondary),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _PillSelector<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelect;
  const _PillSelector({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final v in values)
          GestureDetector(
            onTap: () => onSelect(v),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                gradient: v == selected
                    ? BlackoutTheme.primaryGradient
                    : null,
                color: v == selected
                    ? null
                    : Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: v == selected
                      ? Colors.transparent
                      : BlackoutTheme.borderGlass,
                  width: 0.6,
                ),
              ),
              child: Text(
                label(v),
                style: TextStyle(
                  color: v == selected
                      ? Colors.white
                      : BlackoutTheme.textSecondary,
                  fontSize: 14,
                  fontWeight: v == selected
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

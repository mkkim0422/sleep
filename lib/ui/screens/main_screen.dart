import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/sound_item.dart';
import '../../infrastructure/services/ad_service.dart';
import '../../l10n/strings.dart';
import '../../presentation/viewmodels/blackout_viewmodel.dart';
import '../../presentation/viewmodels/mixer_viewmodel.dart';
import '../../presentation/viewmodels/settings_viewmodel.dart';
import '../theme/blackout_theme.dart';
import '../widgets/active_mix_bar.dart';
import '../widgets/blackout_button.dart';
import '../widgets/blackout_overlay.dart';
import '../widgets/category_segmented.dart';
import '../widgets/gradient_background.dart';
import '../widgets/sound_card.dart';
import 'settings_screen.dart';

class MainScreen extends StatefulWidget {
  final MixerViewModel mixer;
  final SettingsViewModel settings;
  final BlackoutViewModel blackout;
  final AdService ads;

  const MainScreen({
    super.key,
    required this.mixer,
    required this.settings,
    required this.blackout,
    required this.ads,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  SoundCategory _cat = SoundCategory.sleep;

  void _openSettings() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          SettingsScreen(settings: widget.settings, ads: widget.ads),
    ));
  }

  Future<void> _startBlackout() async {
    if (!widget.mixer.hasEnabledSounds) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        margin: const EdgeInsets.all(16),
        content: Text(Strings.t('selectOne')),
      ));
      return;
    }
    final nav = Navigator.of(context);
    await widget.ads.showInterstitialIfReady();
    if (!mounted) return;
    await nav.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BlackoutOverlay(
        blackout: widget.blackout,
        countdownSeconds: widget.settings.blackoutSeconds,
      ),
    ));
    widget.ads.loadInterstitial();
  }

  void _stopAll() {
    HapticFeedback.lightImpact();
    for (final s in widget.mixer.items.where((s) => s.isPlaying).toList()) {
      widget.mixer.toggleSound(s.id);
    }
  }

  String _catEmoji(SoundCategory c) => switch (c) {
        SoundCategory.sleep => '🌙',
        SoundCategory.focus => '🎯',
        SoundCategory.life => '✨',
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _Header(onSettings: _openSettings),
              ListenableBuilder(
                listenable: widget.mixer,
                builder: (_, _) {
                  final active = widget.mixer.items
                      .where((s) => s.isPlaying)
                      .map((s) => s.emoji)
                      .toList();
                  return ActiveMixBar(
                    activeEmojis: active,
                    onStopAll: _stopAll,
                  );
                },
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: CategorySegmented<SoundCategory>(
                  values: SoundCategory.values,
                  selected: _cat,
                  onSelect: (c) => setState(() => _cat = c),
                  label: Strings.category,
                  emoji: _catEmoji,
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: widget.mixer,
                  builder: (_, _) {
                    final list = widget.mixer.byCategory(_cat);
                    return ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      itemCount: list.length,
                      itemBuilder: (_, i) => SoundCard(
                        item: list[i],
                        onToggle: (_) =>
                            widget.mixer.toggleSound(list[i].id),
                        onVolume: (v) =>
                            widget.mixer.setVolume(list[i].id, v),
                      ),
                    );
                  },
                ),
              ),
              widget.ads.bannerAd(),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: BlackoutButton(
                    onPressed: _startBlackout,
                    label: 'BLACKOUT',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final VoidCallback onSettings;
  const _Header({required this.onSettings});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
      child: Row(
        children: [
          Text(
            'Blackout',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: Colors.white,
              shadows: [
                Shadow(
                  color: BlackoutTheme.primary.withValues(alpha: 0.45),
                  blurRadius: 14,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'Sound',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w300,
              color: Colors.white.withValues(alpha: 0.7),
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onSettings,
            tooltip: '설정',
            icon: const Icon(Icons.tune_rounded),
            color: Colors.white.withValues(alpha: 0.85),
          ),
        ],
      ),
    );
  }
}

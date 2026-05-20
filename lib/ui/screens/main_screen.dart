import 'package:flutter/material.dart';

import '../../domain/models/sound_item.dart';
import '../../infrastructure/services/ad_service.dart';
import '../../l10n/strings.dart';
import '../../presentation/viewmodels/blackout_viewmodel.dart';
import '../../presentation/viewmodels/mixer_viewmodel.dart';
import '../../presentation/viewmodels/settings_viewmodel.dart';
import '../widgets/blackout_overlay.dart';
import '../widgets/sound_card.dart';
import 'settings_screen.dart';

/// 메인 화면: 카테고리 탭 + 사운드 카드 리스트 + BLACKOUT 버튼.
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
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SettingsScreen(
        settings: widget.settings,
        ads: widget.ads,
      ),
    ));
  }

  Future<void> _startBlackout() async {
    if (!widget.mixer.hasEnabledSounds) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Strings.t('selectOne'))),
      );
      return;
    }
    final nav = Navigator.of(context);
    // A1: 준비된 전면광고를 먼저 표시하고 사용자가 닫은 뒤 카운트다운.
    // 미준비/실패면 즉시 false → 그대로 진행(앱 안 막힘).
    await widget.ads.showInterstitialIfReady();
    if (!mounted) return;
    await nav.push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => BlackoutOverlay(
        blackout: widget.blackout,
        countdownSeconds: widget.settings.blackoutSeconds,
      ),
    ));
    widget.ads.loadInterstitial(); // 다음 회차용 재프리로드
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(Strings.t('appTitle')),
        actions: [
          IconButton(
            tooltip: Strings.t('settings'),
            icon: const Icon(Icons.settings),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: Column(
        children: [
          _CategoryBar(
            selected: _cat,
            onSelect: (c) => setState(() => _cat = c),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: widget.mixer,
              builder: (_, _) {
                final list = widget.mixer.byCategory(_cat);
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) => SoundCard(
                    item: list[i],
                    onToggle: (_) => widget.mixer.toggleSound(list[i].id),
                    onVolume: (v) => widget.mixer.setVolume(list[i].id, v),
                  ),
                );
              },
            ),
          ),
          widget.ads.bannerAd(), // 미로드 시 높이 0 collapse
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                height: 84,
                width: double.infinity,
                child: Semantics(
                  button: true,
                  label: Strings.t('blackout'),
                  child: FilledButton(
                    onPressed: _startBlackout,
                    child: Text(
                      Strings.t('blackout'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final SoundCategory selected;
  final ValueChanged<SoundCategory> onSelect;

  const _CategoryBar({required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Wrap(
        spacing: 8,
        children: SoundCategory.values
            .map((c) => ChoiceChip(
                  label: Text(Strings.category(c)),
                  selected: selected == c,
                  onSelected: (_) => onSelect(c),
                ))
            .toList(),
      ),
    );
  }
}

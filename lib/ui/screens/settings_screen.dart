import 'package:flutter/material.dart';

import '../../infrastructure/services/ad_service.dart';
import '../../l10n/strings.dart';
import '../../presentation/viewmodels/settings_viewmodel.dart';

/// 설정 화면. 단일 선택은 RadioListTile 대신 선택형 ListTile로 구현
/// (Flutter 3.41 Radio API 변동·lint 안전성 — 기능 동일, ⚠️ 보고 참조).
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

  String _cd(int s) =>
      s < 60 ? '$s${Strings.t('sec')}' : '${s ~/ 60}${Strings.t('min')}';
  String _sl(int m) =>
      m == 0 ? Strings.t('off') : '$m${Strings.t('min')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(Strings.t('settings'))),
      body: ListenableBuilder(
        listenable: settings,
        builder: (_, _) {
          return ListView(
            children: [
              _Header(Strings.t('countdown')),
              for (final s in _countdown)
                ListTile(
                  title: Text(_cd(s)),
                  trailing: settings.blackoutSeconds == s
                      ? const Icon(Icons.check, color: Colors.tealAccent)
                      : null,
                  onTap: () => settings.setBlackoutSeconds(s),
                ),
              const Divider(),
              _Header(Strings.t('sleepTimer')),
              for (final m in _sleep)
                ListTile(
                  title: Text(_sl(m)),
                  trailing: settings.sleepMinutes == m
                      ? const Icon(Icons.check, color: Colors.tealAccent)
                      : null,
                  onTap: () => settings.setSleepMinutes(m),
                ),
              const Divider(),
              ads.bannerAd(), // 라이선스 메뉴 위, 미로드 시 collapse
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: Text(Strings.t('licenses')),
                subtitle: Text(Strings.t('licensesSoon')),
                enabled: false,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  const _Header(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: Text(text,
            style: const TextStyle(fontWeight: FontWeight.bold)),
      );
}

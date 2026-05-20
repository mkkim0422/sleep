import 'package:flutter/foundation.dart';

import '../../domain/models/app_settings.dart';
import '../../infrastructure/services/storage_service.dart';

/// 앱 설정 ViewModel — 변경 **즉시 저장**(사양: 설정=즉시).
/// [ChangeNotifier]만 사용.
class SettingsViewModel extends ChangeNotifier {
  final StorageService _storage;
  AppSettings _settings = AppSettings.defaults;

  SettingsViewModel({required StorageService storage}) : _storage = storage;

  AppSettings get settings => _settings;
  int get blackoutSeconds => _settings.blackoutSeconds;
  int get sleepMinutes => _settings.sleepMinutes;

  Future<void> load() async {
    _settings = await _storage.loadSettings();
    notifyListeners();
  }

  Future<void> setBlackoutSeconds(int s) async {
    _settings = _settings.copyWith(blackoutSeconds: s);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }

  Future<void> setSleepMinutes(int m) async {
    _settings = _settings.copyWith(sleepMinutes: m);
    notifyListeners();
    await _storage.saveSettings(_settings);
  }
}
